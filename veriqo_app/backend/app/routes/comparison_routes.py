from flask import Blueprint, jsonify, request
from flask_jwt_extended import get_jwt_identity, jwt_required

from app.services.comparison_service import (
    compare_products,
    get_user_comparison_history,
)
from app.services.preference_service import get_user_preferences

comparison_bp = Blueprint("comparisons", __name__, url_prefix="/api/v1/comparisons")


@comparison_bp.post("")
@jwt_required(optional=True)
def run_comparison():
    payload = request.get_json(silent=True) or {}
    product_ids = payload.get("product_ids") or []
    save_history = bool(payload.get("save_history", False))
    allow_cross = bool(payload.get("allow_cross_category", False))

    ident = get_jwt_identity()
    user_id = int(ident) if ident is not None else None
    weights_by_cat = None
    if user_id is not None:
        prefs = get_user_preferences(user_id)
        weights_by_cat = {k: v["raw_weights"] for k, v in prefs.items()}

    body, status = compare_products(
        product_ids=product_ids,
        user_id=user_id,
        save_history=save_history,
        allow_cross_category=allow_cross,
        user_weights_by_category=weights_by_cat,
    )
    return jsonify(body), status


@comparison_bp.get("/history")
@jwt_required()
def comparison_history():
    user_id = int(get_jwt_identity())
    page = request.args.get("page", default=1, type=int)
    per_page = request.args.get("per_page", default=10, type=int)
    res = get_user_comparison_history(user_id, page=page, per_page=per_page)
    return jsonify({"success": True, "data": res, "meta": res["meta"]}), 200
