from flask import Blueprint, jsonify, request
from flask_jwt_extended import get_jwt_identity, jwt_required

from app.services.preference_service import (
    get_user_preferences,
    update_user_preferences,
)

preference_bp = Blueprint("preferences", __name__, url_prefix="/api/v1/preferences")


@preference_bp.get("")
@jwt_required()
def get_preferences():
    user_id = int(get_jwt_identity())
    cat = request.args.get("category")
    data = get_user_preferences(user_id, category_slug=cat)
    return jsonify({"success": True, "data": {"preferences": data}}), 200


@preference_bp.put("")
@jwt_required()
def put_preferences():
    user_id = int(get_jwt_identity())
    payload = request.get_json(silent=True) or {}
    category = payload.get("category") or ""
    weights = payload.get("weights")
    body, status = update_user_preferences(user_id, category, weights)
    return jsonify(body), status
