from flask import Blueprint, jsonify, request
from flask_jwt_extended import get_jwt_identity, jwt_required

from app.services.saved_service import (
    add_saved_product,
    list_saved_products,
    remove_saved_product,
)

saved_bp = Blueprint("saved", __name__, url_prefix="/api/v1/saved-products")


@saved_bp.get("")
@jwt_required()
def get_saved():
    user_id = int(get_jwt_identity())
    page = request.args.get("page", default=1, type=int)
    per_page = request.args.get("per_page", default=20, type=int)
    res = list_saved_products(user_id, page=page, per_page=per_page)
    return jsonify({"success": True, "data": res, "meta": res["meta"]}), 200


@saved_bp.post("")
@jwt_required()
def post_saved():
    user_id = int(get_jwt_identity())
    payload = request.get_json(silent=True) or {}
    body, status = add_saved_product(user_id, payload.get("product_id", ""))
    return jsonify(body), status


@saved_bp.delete("/<string:product_id>")
@jwt_required()
def delete_saved(product_id: str):
    user_id = int(get_jwt_identity())
    body, status = remove_saved_product(user_id, product_id)
    return jsonify(body), status
