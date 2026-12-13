from flask import Blueprint, current_app, jsonify
from sqlalchemy import text

from app.extensions import db

health_bp = Blueprint("health", __name__, url_prefix="/api/v1")


@health_bp.get("/health")
def health_check():
    db_ok = False
    db_error = None
    try:
        db.session.execute(text("SELECT 1"))
        db_ok = True
    except Exception as exc:  # pragma: no cover
        db_error = str(exc)

    ml_engine = current_app.extensions.get("ml_engine")
    ml_loaded = bool(ml_engine and ml_engine.is_loaded)
    ml_version = ml_engine.version if ml_engine else "unloaded"

    status_code = 200 if db_ok else 503
    payload = {
        "success": db_ok,
        "data": {
            "status": "ok" if db_ok else "degraded",
            "service": "veriqo-backend",
            "database": "connected" if db_ok else "unavailable",
            "ml_model_loaded": ml_loaded,
            "ml_model_version": ml_version,
            "api_version": "v1",
        },
    }
    if db_error:
        payload["error"] = {"code": "DB_UNAVAILABLE", "message": db_error}
    return jsonify(payload), status_code
