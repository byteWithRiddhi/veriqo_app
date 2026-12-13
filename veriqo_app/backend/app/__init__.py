import os
from dotenv import load_dotenv
from flask import Flask, jsonify

from app.config import CONFIG_MAP
from app.extensions import cors, db, jwt, migrate, register_jwt_handlers
from app.ml.inference import SentimentInferenceEngine
from app.routes import register_blueprints


def create_app(config_name: str | None = None) -> Flask:
    load_dotenv()
    env = config_name or os.getenv("FLASK_ENV", "development")
    config_cls = CONFIG_MAP.get(env, CONFIG_MAP["development"])

    app = Flask(__name__)
    app.config.from_object(config_cls)

    db.init_app(app)
    migrate.init_app(app, db)
    jwt.init_app(app)
    register_jwt_handlers(jwt)
    cors.init_app(
        app,
        resources={r"/api/*": {"origins": app.config.get("CORS_ORIGINS", "*")}},
    )

    # Import models so SQLAlchemy / Migrate registers metadata cleanly.
    from app import models  # noqa: F401

    # Load trained ML sentiment pipeline once on startup (never per API request).
    app.extensions["ml_engine"] = SentimentInferenceEngine()

    register_blueprints(app)
    _register_error_handlers(app)

    if env != "testing" and app.config["SQLALCHEMY_DATABASE_URI"].startswith("sqlite"):
        with app.app_context():
            db.create_all()

    return app


def _register_error_handlers(app: Flask) -> None:
    @app.errorhandler(404)
    def handle_404(_err):
        return (
            jsonify(
                {
                    "success": False,
                    "error": {
                        "code": "NOT_FOUND",
                        "message": "The requested endpoint was not found.",
                    },
                }
            ),
            404,
        )

    @app.errorhandler(405)
    def handle_405(_err):
        return (
            jsonify(
                {
                    "success": False,
                    "error": {
                        "code": "METHOD_NOT_ALLOWED",
                        "message": "HTTP method is not allowed for this endpoint.",
                    },
                }
            ),
            405,
        )

    @app.errorhandler(500)
    def handle_500(_err):
        return (
            jsonify(
                {
                    "success": False,
                    "error": {
                        "code": "INTERNAL_SERVER_ERROR",
                        "message": "An unexpected server error occurred.",
                    },
                }
            ),
            500,
        )
