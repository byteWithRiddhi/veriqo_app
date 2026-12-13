from flask import Blueprint, jsonify, request

from app.services.product_service import (
    get_product_detail,
    get_products_paginated,
    list_categories,
)

product_bp = Blueprint("products", __name__, url_prefix="/api/v1")


def _parse_int(val, default=None):
    if val is None or val == "":
        return default
    try:
        return int(val)
    except ValueError:
        return default


def _parse_float(val, default=None):
    if val is None or val == "":
        return default
    try:
        return float(val)
    except ValueError:
        return default


@product_bp.get("/categories")
def get_categories():
    items = list_categories()
    return jsonify({"success": True, "data": {"items": items}}), 200


@product_bp.get("/products")
def list_products():
    items, meta, brands = get_products_paginated(
        category_slug=request.args.get("category"),
        brand=request.args.get("brand"),
        query_text=request.args.get("q"),
        max_price=_parse_int(request.args.get("max_price")),
        min_rating=_parse_float(request.args.get("min_rating")),
        sub_type=request.args.get("sub_type"),
        sort_by=request.args.get("sort", "featured"),
        page=_parse_int(request.args.get("page"), 1),
        per_page=_parse_int(request.args.get("per_page"), 20),
    )
    return jsonify({"success": True, "data": {"items": items, "brands": brands}, "meta": meta}), 200


@product_bp.get("/products/search")
def search_products():
    items, meta, brands = get_products_paginated(
        category_slug=request.args.get("category"),
        brand=request.args.get("brand"),
        query_text=request.args.get("q"),
        max_price=_parse_int(request.args.get("max_price")),
        min_rating=_parse_float(request.args.get("min_rating")),
        sub_type=request.args.get("sub_type"),
        sort_by=request.args.get("sort", "featured"),
        page=_parse_int(request.args.get("page"), 1),
        per_page=_parse_int(request.args.get("per_page"), 20),
    )
    return jsonify({"success": True, "data": {"items": items, "brands": brands}, "meta": meta}), 200


@product_bp.get("/products/<string:product_id>")
def product_detail(product_id: str):
    detail = get_product_detail(product_id)
    if detail is None:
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
    return jsonify({"success": True, "data": {"product": detail}}), 200
