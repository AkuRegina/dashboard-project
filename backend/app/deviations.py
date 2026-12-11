from datetime import date, datetime
from io import BytesIO
from flask import (
    Blueprint,
    abort,
    current_app,
    g,
    jsonify,
    request,
    send_from_directory,
)

from sqlalchemy import String, cast, column, func, insert, or_, select, table, update

from pathlib import Path
from uuid import uuid4

from PIL import Image, UnidentifiedImageError
from werkzeug.utils import secure_filename

from . import db
from .models import User
from .security import json_body, require_auth

api = Blueprint("deviations", __name__, url_prefix="/api")
statuses = ("Open", "In Progress", "Closed")
details = table("deviation_details", *map(column, (
    "deviation_id", "ship", "concern_type_id", "concern_type", "severity_id",
    "severity", "description", "status", "deadline", "submitted_by",
    "submitted_by_name", "assigned_to", "assigned_to_name", "created_at",
)))
records = table("deviations", *map(column, ("deviation_id", "status", "assigned_to")))

images = table(
    "deviation_images",
    *map(column, (
        "image_id",
        "deviation_id",
        "uploaded_by",
        "original_filename",
        "stored_filename",
        "mime_type",
        "file_size",
        "created_at",
    )),
)

comments = table(
    "comments",
    *map(column, (
        "comment_id",
        "deviation_id",
        "user_id",
        "comment_text",
        "created_at",
    )),
)

comment_details = table(
    "comment_details",
    *map(column, (
        "comment_id",
        "deviation_id",
        "user_id",
        "user_name",
        "comment_text",
        "created_at",
    )),
)

def visible(query, source=details):
    if g.user.role == "worker":
        query = query.where(source.c.assigned_to == g.user.user_id)
    return query


def serialize(row):
    return {key: value.isoformat() if isinstance(value, (date, datetime)) else value
            for key, value in row.items()}


def positive_integer(value, field):
    try:
        number = int(value)
    except (TypeError, ValueError):
        abort(400, description=f"{field} must be a positive integer.")
    if number < 1:
        abort(400, description=f"{field} must be a positive integer.")
    return number


def get_detail(deviation_id):
    row = db.session.execute(visible(select(details)).where(
        details.c.deviation_id == deviation_id,
    )).mappings().first()
    if row is None:
        abort(404, description="Deviation not found.")
    return serialize(row)


@api.get("/deviations")
@require_auth()
def list_deviations():
    args = request.args
    allowed = {"search", "status", "concern_type_id", "severity_id", "ship",
               "assigned_to", "overdue", "page", "page_size"}
    if set(args) - allowed or any(len(args.getlist(key)) != 1 for key in args):
        abort(400, description="Unknown or repeated query parameter.")
    page = positive_integer(args.get("page", "1"), "page")
    page_size = positive_integer(args.get("page_size", "20"), "page_size")
    if page_size > 100:
        abort(400, description="page_size must be at most 100.")
    query = visible(select(details))
    if "status" in args:
        if args["status"] not in statuses:
            abort(400, description="Invalid status.")
        query = query.where(details.c.status == args["status"])
    for field in ("concern_type_id", "severity_id"):
        if field in args:
            query = query.where(details.c[field] == positive_integer(args[field], field))
    if "assigned_to" in args:
        assignee = args["assigned_to"]
        query = query.where(details.c.assigned_to.is_(None) if assignee == "unassigned"
                            else details.c.assigned_to == positive_integer(assignee, "assigned_to"))
    if "ship" in args:
        query = query.where(details.c.ship == args["ship"])
    if "overdue" in args:
        if args["overdue"] not in ("true", "false"):
            abort(400, description="overdue must be true or false.")
        overdue = (details.c.status != "Closed") & (details.c.deadline < func.current_date())
        condition = func.coalesce(overdue, False)
        query = query.where(condition if args["overdue"] == "true" else ~condition)
    if "search" in args:
        search = args["search"].strip()
        if len(search) > 200:
            abort(400, description="search must contain at most 200 characters.")
        query = query.where(or_(*(
            cast(field, String).icontains(search, autoescape=True)
            for field in (details.c.deviation_id, details.c.description, details.c.ship)
        )))
    total = db.session.scalar(select(func.count()).select_from(query.subquery()))
    rows = db.session.execute(query.order_by(details.c.deviation_id.desc()).limit(
        page_size,
    ).offset((page - 1) * page_size)).mappings()
    return jsonify(items=[serialize(row) for row in rows], total=total,
                   page=page, page_size=page_size)


@api.get("/deviations/<int:deviation_id>")
@require_auth()
def deviation_detail(deviation_id):
    return jsonify(get_detail(deviation_id))


@api.get("/deviations/<int:deviation_id>/comments")
@require_auth()
def get_deviation_comments(deviation_id):
    
    get_detail(deviation_id)

    query = select(comment_details).select_from(
        comment_details.join(
            details,
            comment_details.c.deviation_id == details.c.deviation_id,
        )
    )

    query = visible(query, details).where(
        comment_details.c.deviation_id == deviation_id
    )

    rows = db.session.execute(
        query.order_by(
            comment_details.c.created_at,
            comment_details.c.comment_id,
        )
    ).mappings()

    return jsonify(comments=[serialize(row) for row in rows])


@api.post("/deviations/<int:deviation_id>/comments")
@require_auth()
def add_deviation_comment(deviation_id):
    get_detail(deviation_id)

    body = json_body()
    comment_text = body.get("comment_text")

    if not isinstance(comment_text, str):
        abort(400, description="comment_text must be a string.")

    comment_text = comment_text.strip()

    if not comment_text:
        abort(400, description="Comment cannot be empty.")

    if len(comment_text) > 5000:
        abort(400, description="Comment must be at most 5000 characters.")

    result = db.session.execute(
        insert(comments).values(
            deviation_id=deviation_id,
            user_id=g.user.user_id,
            comment_text=comment_text,
        ).returning(comments.c.comment_id)
    )

    comment_id = db.session.execute(
        select(comments.c.comment_id)
        .where(
            comments.c.deviation_id == deviation_id,
            comments.c.user_id == g.user.user_id,
            comments.c.comment_text == comment_text,
        )
        .order_by(comments.c.comment_id.desc())
        .limit(1)
    ).scalar_one()

    db.session.commit()

    row = db.session.execute(
        select(comment_details).where(
            comment_details.c.comment_id == comment_id
        )
    ).mappings().one()

    return jsonify(comment=serialize(row)), 201


@api.patch("/deviations/<int:deviation_id>")
@require_auth()
def update_deviation(deviation_id):
    body = json_body()
    if not body or set(body) - {"status", "assigned_to"}:
        abort(400, description="Provide status and/or assigned_to.")
    if "status" in body and body["status"] not in statuses:
        abort(400, description="Invalid status.")
    if "assigned_to" in body:
        if g.user.role == "worker":
            abort(403, description="Only managers and administrators can assign deviations.")
        assignee = body["assigned_to"]
        if assignee is not None:
            if type(assignee) is not int or assignee < 1:
                abort(400, description="assigned_to must be a positive integer or null.")
            user = db.session.scalar(select(User).where(
                User.user_id == assignee, User.is_active.is_(True),
            ).with_for_update())
            if user is None:
                abort(400, description="Assignee must be an active user.")
    # Apply visibility in the UPDATE itself so reassignment cannot bypass worker access.
    result = db.session.execute(visible(update(records), records).where(
        records.c.deviation_id == deviation_id,
    ).values(**body))
    if result.rowcount == 0:
        db.session.rollback()
        abort(404, description="Deviation not found.")
    response = get_detail(deviation_id)
    db.session.commit()
    return jsonify(response)


@api.get("/users")
@require_auth("admin", "manager")
def assignment_users():
    users = db.session.scalars(select(User).where(User.is_active.is_(True)).order_by(
        User.l_name, User.f_name, User.user_id,
    ))
    return jsonify([{"user_id": user.user_id, "f_name": user.f_name, "l_name": user.l_name}
                    for user in users])


# Allowed image formats and maximum file size
ALLOWED_IMAGE_FORMATS = {
    "JPEG": (".jpg", "image/jpeg"),
    "PNG": (".png", "image/png"),
    "WEBP": (".webp", "image/webp"),
}
MAX_IMAGE_SIZE = 10 * 1024 * 1024


# Get all images belonging to a deviation
@api.get("/deviations/<int:deviation_id>/images")
@require_auth()
def get_deviation_images(deviation_id):
    get_detail(deviation_id)

    rows = db.session.execute(
        select(images).where(
            images.c.deviation_id == deviation_id
        ).order_by(
            images.c.created_at,
            images.c.image_id,
        )
    ).mappings()

    return jsonify(images=[serialize(row) for row in rows])


# Upload an image to a deviation
@api.post("/deviations/<int:deviation_id>/images")
@require_auth()
def upload_deviation_image(deviation_id):
    get_detail(deviation_id)

    uploaded_file = request.files.get("image")

    if uploaded_file is None:
        abort(400, description="No image file was provided.")

    if not uploaded_file.filename:
        abort(400, description="Please select an image.")

    original_filename = secure_filename(uploaded_file.filename)

    if not original_filename:
        abort(400, description="Invalid filename.")

    file_bytes = uploaded_file.read(MAX_IMAGE_SIZE + 1)

    if not file_bytes:
        abort(400, description="The image file is empty.")

    if len(file_bytes) > MAX_IMAGE_SIZE:
        abort(413, description="Image must be 10 MB or smaller.")

    # Verify the actual image content, not just its extension
    try:
        with Image.open(BytesIO(file_bytes)) as image:
            image_format = image.format

            if image_format not in ALLOWED_IMAGE_FORMATS:
                abort(
                    400,
                    description="Only JPG, PNG and WebP images are allowed.",
                )

            image.verify()

    except (UnidentifiedImageError, OSError, Image.DecompressionBombError):
        abort(400, description="The uploaded file is not a valid image.")

    extension, mime_type = ALLOWED_IMAGE_FORMATS[image_format]

    # Generate a unique filename for storage
    stored_filename = f"{uuid4().hex}{extension}"

    upload_folder = Path(current_app.config["UPLOAD_FOLDER"])
    upload_folder.mkdir(parents=True, exist_ok=True)

    file_path = upload_folder / stored_filename

    # Save the file and its metadata
    try:
        file_path.write_bytes(file_bytes)

        db.session.execute(
            insert(images).values(
                deviation_id=deviation_id,
                uploaded_by=g.user.user_id,
                original_filename=original_filename,
                stored_filename=stored_filename,
                mime_type=mime_type,
                file_size=len(file_bytes),
            )
        )

        db.session.commit()

        row = db.session.execute(
            select(images).where(
                images.c.stored_filename == stored_filename
            )
        ).mappings().one()

        return jsonify(image=serialize(row)), 201

    except Exception:
        db.session.rollback()

        if file_path.exists():
            file_path.unlink()

        raise


# Retrieve an image
@api.get("/images/<int:image_id>")
@require_auth()
def get_deviation_image(image_id):
    row = db.session.execute(
        select(images).where(
            images.c.image_id == image_id
        )
    ).mappings().first()

    if row is None:
        abort(404, description="Image not found.")

    # Check that the user can access the associated deviation
    get_detail(row["deviation_id"])

    response = send_from_directory(
        current_app.config["UPLOAD_FOLDER"],
        row["stored_filename"],
        mimetype=row["mime_type"],
        as_attachment=False,
        download_name=row["original_filename"],
        conditional=True,
    )

    response.headers["X-Content-Type-Options"] = "nosniff"
    return response
