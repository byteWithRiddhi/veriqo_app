from flask import jsonify
from flask_cors import CORS
from flask_jwt_extended import JWTManager
from flask_migrate import Migrate
from flask_sqlalchemy import SQLAlchemy

db = SQLAlchemy()
migrate = Migrate()
jwt = JWTManager()
cors = CORS()


def register_jwt_handlers(jwt_manager: JWTManager) -> None:
    @jwt_manager.expired_token_loader
    def expired_token_callback(_jwt_header, _jwt_payload):
        return (
            jsonify(
                {
                    "success": False,
                    "error": {
                        "code": "TOKEN_EXPIRED",
                        "message": "Your session has expired. Please sign in again.",
                    },
                }
            ),
            401,
        )

    @jwt_manager.invalid_token_loader
    def invalid_token_callback(error_msg: str):
        return (
            jsonify(
                {
                    "success": False,
                    "error": {
                        "code": "INVALID_TOKEN",
                        "message": "Invalid authentication token.",
                        "details": {"reason": error_msg},
                    },
                }
            ),
            401,
        )

    @jwt_manager.unauthorized_loader
    def missing_token_callback(error_msg: str):
        return (
            jsonify(
                {
                    "success": False,
                    "error": {
                        "code": "AUTH_REQUIRED",
                        "message": "Authentication is required to access this resource.",
                        "details": {"reason": error_msg},
                    },
                }
            ),
            401,
        )
