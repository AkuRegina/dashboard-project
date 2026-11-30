from datetime import date, datetime

from flask import Blueprint, abort, g, jsonify, request
from sqlalchemy import String, cast, column, func, or_, select, table, update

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
