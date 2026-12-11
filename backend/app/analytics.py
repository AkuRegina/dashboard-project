from flask import Blueprint, g, jsonify
from sqlalchemy import case, column, func, select, table

from . import db
from .security import require_auth

analytics = Blueprint("analytics", __name__, url_prefix="/analytics")

# The database view has one row per deviation and resolves the lookup names.
details = table("deviation_details", *map(column, (
    "concern_type", "severity", "status", "created_at", "assigned_to", "deadline",
    "assigned_to_name",
)))


def visible_deviations(*columns):
    query = select(*columns).select_from(details)
    if g.user.role == "worker":
        query = query.where(details.c.assigned_to == g.user.user_id)
    return query


def grouped_counts(group):
    query = visible_deviations(group, func.count()).where(group.is_not(None))
    return db.session.execute(query.group_by(group).order_by(group))


def overdue_condition():
    return (details.c.status != "Closed") & (details.c.deadline < func.current_date())


def normalized_type():
    return case(
        (details.c.concern_type == "Quality Issue", "Quality"),
        else_=details.c.concern_type,
    )


@analytics.get("/overdue")
@require_auth()
def overdue():
    query = visible_deviations(func.count()).where(overdue_condition())
    return jsonify(overdue=db.session.scalar(query))


@analytics.get("/by-type-and-status")
@require_auth()
def by_type_and_status():
    concern_type = normalized_type()
    status = details.c.status
    status_order = case({"Open": 0, "In Progress": 1, "Closed": 2}, value=status, else_=3)
    query = visible_deviations(concern_type, status, func.count()).where(
        concern_type.is_not(None), status.is_not(None),
    ).group_by(concern_type, status).order_by(concern_type, status_order, status)
    return jsonify([
        {"type": name, "status": state, "count": count}
        for name, state, count in db.session.execute(query)
    ])


@analytics.get("/by-assignee")
@require_auth()
def by_assignee():
    assignee = details.c.assigned_to
    name = details.c.assigned_to_name
    query = visible_deviations(assignee, name, func.count()).group_by(
        assignee, name,
    ).order_by(assignee.asc().nulls_last())
    return jsonify([
        {"assigned_to": user_id,
         "assigned_to_name": display_name if user_id is not None else "Unassigned",
         "count": count}
        for user_id, display_name, count in db.session.execute(query)
    ])


@analytics.get("/summary")
@require_auth()
def summary():
    status = details.c.status
    query = visible_deviations(
        func.count().label("total_deviations"),
        func.count().filter(status == "Open").label("open"),
        func.count().filter(status == "In Progress").label("in_progress"),
        func.count().filter(status == "Closed").label("closed"),
        func.count().filter(overdue_condition()).label("overdue"),
    )
    return jsonify(dict(db.session.execute(query).mappings().one()))


@analytics.get("/by-type")
@require_auth()
def by_type():
    return jsonify([{"type": name, "count": count}
                    for name, count in grouped_counts(normalized_type())])


@analytics.get("/by-severity")
@require_auth()
def by_severity():
    return jsonify([{"severity": name, "count": count}
                    for name, count in grouped_counts(details.c.severity)])


@analytics.get("/by-status")
@require_auth()
def by_status():
    counts = dict(grouped_counts(details.c.status).all())
    return jsonify([{"status": status, "count": counts.get(status, 0)}
                    for status in ("Open", "In Progress", "Closed")])


@analytics.get("/over-time")
@require_auth()
def over_time():
    return jsonify([{"date": str(day), "count": count}
                    for day, count in grouped_counts(func.date(details.c.created_at))])
