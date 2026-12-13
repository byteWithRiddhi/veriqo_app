from app.routes.analysis_routes import analysis_bp, review_bp
from app.routes.assistant_routes import assistant_bp
from app.routes.auth_routes import auth_bp
from app.routes.comparison_routes import comparison_bp
from app.routes.health_routes import health_bp
from app.routes.preference_routes import preference_bp
from app.routes.product_routes import product_bp
from app.routes.recommendation_routes import recommendation_bp
from app.routes.saved_routes import saved_bp


def register_blueprints(app) -> None:
    app.register_blueprint(health_bp)
    app.register_blueprint(auth_bp)
    app.register_blueprint(product_bp)
    app.register_blueprint(review_bp)
    app.register_blueprint(analysis_bp)
    app.register_blueprint(preference_bp)
    app.register_blueprint(saved_bp)
    app.register_blueprint(comparison_bp)
    app.register_blueprint(recommendation_bp)
    app.register_blueprint(assistant_bp)
