from flask import Blueprint, jsonify, request
from flask_jwt_extended import get_jwt_identity, jwt_required

from app.services.preference_service import get_user_preferences
from app.services.recommendation_service import recommend_products

recommendation_bp = Blueprint(
    "recommendations", __name__, url_prefix="/api/v1/recommendations"
)


@recommendation_bp.post("")
@jwt_required(optional=True)
def post_recommendations():
    payload = request.get_json(silent=True) or {}
    category = payload.get("category")
    sub_type = payload.get("sub_type")
    max_price = payload.get("max_price")
    brands = payload.get("brands")
    required_specs = payload.get("required_specs")
    raw_weights = payload.get("weights")
    limit = int(payload.get("limit", 10) or 10)

    if raw_weights is None:
        ident = get_jwt_identity()
        if ident is not None and category:
            prefs = get_user_preferences(int(ident), category_slug=category)
            raw_weights = prefs.get(category, {}).get("raw_weights")

    res = recommend_products(
        category_slug=category,
        sub_type=sub_type,
        max_price=max_price,
        brands=brands,
        required_specs=required_specs,
        raw_weights=raw_weights,
        limit=limit,
    )
    return jsonify({"success": True, "data": res}), 200
