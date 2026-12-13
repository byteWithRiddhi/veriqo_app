from flask import Blueprint, jsonify, request
from flask_jwt_extended import get_jwt_identity, jwt_required

from app.services.auth_service import (
    forgot_password_dev,
    get_user_profile,
    login_user,
    register_user,
    update_user_profile,
)

auth_bp = Blueprint("auth", __name__, url_prefix="/api/v1/auth")


def _json_body() -> dict:
    payload = request.get_json(silent=True)
    return payload if isinstance(payload, dict) else {}


@auth_bp.post("/register")
def register():
    body, status = register_user(_json_body())
    return jsonify(body), status


@auth_bp.post("/login")
def login():
    body, status = login_user(_json_body())
    return jsonify(body), status


@auth_bp.get("/me")
@jwt_required()
def me():
    user_id = int(get_jwt_identity())
    body, status = get_user_profile(user_id)
    return jsonify(body), status


@auth_bp.put("/profile")
@jwt_required()
def update_profile():
    user_id = int(get_jwt_identity())
    body, status = update_user_profile(user_id, _json_body())
    return jsonify(body), status


@auth_bp.post("/forgot-password-dev")
def forgot_password():
    body, status = forgot_password_dev(_json_body())
    return jsonify(body), status
