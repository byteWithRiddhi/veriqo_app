from flask import Blueprint, jsonify, request
from flask_jwt_extended import get_jwt_identity, jwt_required

from app.services.assistant_service import GroundedRetrievalAssistant

assistant_bp = Blueprint("assistant", __name__, url_prefix="/api/v1/assistant")
_assistant = GroundedRetrievalAssistant()


@assistant_bp.post("")
@jwt_required(optional=True)
def ask_assistant():
    payload = request.get_json(silent=True) or {}
    query = payload.get("query") or ""
    category_hint = payload.get("category_hint")
    product_ids = payload.get("product_ids")

    ident = get_jwt_identity()
    user_id = int(ident) if ident is not None else None

    res = _assistant.answer(
        query=query,
        user_id=user_id,
        category_hint=category_hint,
        product_ids=product_ids,
    )
    return jsonify({"success": True, "data": res}), 200
