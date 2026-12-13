import os
import re
from datetime import timedelta
from typing import Any, Dict, Tuple

from flask import current_app
from flask_jwt_extended import create_access_token

from app.extensions import db
from app.models.user import User

EMAIL_REGEX = re.compile(r"^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$")


def _clean_mobile(mobile: str) -> str:
    return re.sub(r"[\s\-()]", "", (mobile or "").strip())


def _is_valid_mobile(mobile: str) -> bool:
    cleaned = _clean_mobile(mobile)
    if cleaned.startswith("+"):
        cleaned = cleaned[1:]
    return cleaned.isdigit() and 10 <= len(cleaned) <= 15


def _validate_password_strength(password: str) -> str | None:
    if not password or len(password) < 8:
        return "Password must be at least 8 characters long."
    if not re.search(r"[A-Za-z]", password) or not re.search(r"\d", password):
        return "Password must include at least one letter and one number."
    return None


def _error(code: str, message: str, status: int, details: Dict[str, Any] | None = None) -> Tuple[Dict[str, Any], int]:
    payload: Dict[str, Any] = {
        "success": False,
        "error": {
            "code": code,
            "message": message,
        },
    }
    if details:
        payload["error"]["details"] = details
    return payload, status


def register_user(data: Dict[str, Any]) -> Tuple[Dict[str, Any], int]:
    name = (data.get("name") or "").strip()
    email = (data.get("email") or "").strip().lower()
    mobile = (data.get("mobile") or "").strip()
    address = (data.get("address") or "").strip() or None
    password = data.get("password") or ""

    errors: Dict[str, str] = {}
    if len(name) < 2:
        errors["name"] = "Full name must be at least 2 characters."
    if not EMAIL_REGEX.match(email):
        errors["email"] = "Please enter a valid email address."
    if not _is_valid_mobile(mobile):
        errors["mobile"] = "Please enter a valid 10 to 15 digit mobile number."
    pw_err = _validate_password_strength(password)
    if pw_err:
        errors["password"] = pw_err

    if errors:
        return _error("VALIDATION_ERROR", "Please fix the highlighted registration fields.", 422, errors)

    existing = User.query.filter_by(email=email).first()
    if existing is not None:
        return _error(
            "EMAIL_ALREADY_EXISTS",
            "An account with this email address already exists.",
            409,
            {"email": "Email is already registered."},
        )

    user = User(
        name=name,
        email=email,
        mobile=_clean_mobile(mobile),
        address=address,
    )
    user.set_password(password)
    db.session.add(user)
    db.session.commit()

    return {
        "success": True,
        "data": {
            "message": "Account created successfully.",
            "user": user.to_dict(),
        },
    }, 201


def login_user(data: Dict[str, Any]) -> Tuple[Dict[str, Any], int]:
    email = (data.get("email") or "").strip().lower()
    password = data.get("password") or ""
    remember_me = bool(data.get("remember_me", False))

    if not email or not password:
        return _error("VALIDATION_ERROR", "Email and password are required.", 422)

    user = User.query.filter_by(email=email).first()
    if user is None or not user.check_password(password):
        return _error("INVALID_CREDENTIALS", "Invalid email address or password.", 401)

    if remember_me:
        days = int(os.getenv("JWT_REMEMBER_EXPIRES_DAYS", "30"))
        expires_delta = timedelta(days=days)
    else:
        expires_delta = current_app.config["JWT_ACCESS_TOKEN_EXPIRES"]

    token = create_access_token(
        identity=str(user.user_id),
        expires_delta=expires_delta,
        additional_claims={"email": user.email},
    )

    return {
        "success": True,
        "data": {
            "access_token": token,
            "token_type": "Bearer",
            "expires_in": int(expires_delta.total_seconds()),
            "user": user.to_dict(),
        },
    }, 200


def get_user_profile(user_id: int) -> Tuple[Dict[str, Any], int]:
    user = db.session.get(User, user_id)
    if user is None:
        return _error("USER_NOT_FOUND", "User account not found.", 404)
    return {"success": True, "data": {"user": user.to_dict()}}, 200


def update_user_profile(user_id: int, data: Dict[str, Any]) -> Tuple[Dict[str, Any], int]:
    user = db.session.get(User, user_id)
    if user is None:
        return _error("USER_NOT_FOUND", "User account not found.", 404)

    errors: Dict[str, str] = {}
    if "name" in data:
        name = (data.get("name") or "").strip()
        if len(name) < 2:
            errors["name"] = "Full name must be at least 2 characters."
        else:
            user.name = name

    if "mobile" in data:
        mobile = (data.get("mobile") or "").strip()
        if not _is_valid_mobile(mobile):
            errors["mobile"] = "Please enter a valid 10 to 15 digit mobile number."
        else:
            user.mobile = _clean_mobile(mobile)

    if "address" in data:
        address = (data.get("address") or "").strip()
        user.address = address or None

    if errors:
        return _error("VALIDATION_ERROR", "Invalid profile fields.", 422, errors)

    db.session.commit()
    return {
        "success": True,
        "data": {
            "message": "Profile updated successfully.",
            "user": user.to_dict(),
        },
    }, 200


def forgot_password_dev(data: Dict[str, Any]) -> Tuple[Dict[str, Any], int]:
    """Honest development-only password reset flow.

    Email delivery (SMTP) is intentionally not configured in local academic setup.
    Never claims a real reset email was sent.
    """
    if not current_app.config.get("ALLOW_DEV_PASSWORD_RESET", False):
        return _error(
            "EMAIL_DELIVERY_NOT_CONFIGURED",
            "Password reset email delivery is not configured in this environment.",
            503,
        )

    email = (data.get("email") or "").strip().lower()
    new_password = data.get("new_password") or ""

    if not EMAIL_REGEX.match(email):
        return _error("VALIDATION_ERROR", "Please enter a valid email address.", 422)

    user = User.query.filter_by(email=email).first()
    if user is None:
        return _error(
            "USER_NOT_FOUND",
            "No registered account matches that email address.",
            404,
        )

    if not new_password:
        return {
            "success": True,
            "data": {
                "email_delivery_configured": False,
                "dev_mode_enabled": True,
                "account_found": True,
                "message": (
                    "Development mode: Email delivery (SMTP) is not configured, so no email was sent. "
                    "Submit a new password in this development reset form to update your local account."
                ),
            },
        }, 200

    pw_err = _validate_password_strength(new_password)
    if pw_err:
        return _error("VALIDATION_ERROR", pw_err, 422, {"new_password": pw_err})

    user.set_password(new_password)
    db.session.commit()

    return {
        "success": True,
        "data": {
            "email_delivery_configured": False,
            "dev_mode_enabled": True,
            "password_updated": True,
            "message": (
                "Password updated via local development reset flow (no email was sent)."
            ),
        },
    }, 200
