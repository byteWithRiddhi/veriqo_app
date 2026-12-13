from flask import Blueprint, jsonify, request

from app.services.analysis_service import (
    get_product_analysis,
    get_product_reviews_paginated,
)

review_bp = Blueprint("reviews", __name__, url_prefix="/api/v1")
analysis_bp = Blueprint("analysis", __name__, url_prefix="/api/v1")


@review_bp.get("/products/<string:product_id>/reviews")
def product_reviews(product_id: str):
    page = request.args.get("page", default=1, type=int)
    per_page = request.args.get("per_page", default=10, type=int)
    res = get_product_reviews_paginated(
        product_id=product_id,
        aspect_key=request.args.get("aspect"),
        sentiment=request.args.get("sentiment"),
        page=page,
        per_page=per_page,
    )
    if res is None:
        return (
            jsonify(
                {
                    "success": False,
                    "error": {
                        "code": "PRODUCT_NOT_FOUND",
                        "message": f"Product '{product_id}' was not found.",
                    },
                }
            ),
            404,
        )
    return jsonify({"success": True, "data": res, "meta": res["meta"]}), 200


@analysis_bp.get("/analysis/products/<string:product_id>")
def product_analysis(product_id: str):
    res = get_product_analysis(product_id)
    if res is None:
        return (
            jsonify(
                {
                    "success": False,
                    "error": {
                        "code": "PRODUCT_NOT_FOUND",
                        "message": f"Product '{product_id}' was not found.",
                    },
                }
            ),
            404,
        )
    return jsonify({"success": True, "data": res}), 200
