from typing import Any, Dict

from app.extensions import db
from app.models.product import Product
from app.models.saved_product import SavedProduct


def list_saved_products(
    user_id: int,
    page: int = 1,
    per_page: int = 20,
) -> Dict[str, Any]:
    pag = (
        SavedProduct.query.filter_by(user_id=user_id)
        .order_by(SavedProduct.id.desc())
        .paginate(page=max(1, page), per_page=max(1, min(per_page, 50)), error_out=False)
    )
    items = []
    for sp in pag.items:
        if sp.product is not None:
            d = sp.product.to_dict(include_analysis=True)
            d["saved_at"] = sp.created_at.isoformat() if sp.created_at else None
            items.append(d)
    return {
        "items": items,
        "meta": {
            "page": pag.page,
            "per_page": pag.per_page,
            "total_items": pag.total,
            "total_pages": pag.pages,
        },
    }


def add_saved_product(user_id: int, product_id: str) -> tuple[Dict[str, Any], int]:
    pid = (product_id or "").strip()
    product = db.session.get(Product, pid)
    if product is None:
        return {
            "success": False,
            "error": {"code": "PRODUCT_NOT_FOUND", "message": f"Product '{pid}' not found."},
        }, 404

    existing = SavedProduct.query.filter_by(user_id=user_id, product_id=pid).first()
    if existing is not None:
        return {
            "success": True,
            "data": {"message": "Product is already saved.", "product_id": pid},
        }, 200

    row = SavedProduct(user_id=user_id, product_id=pid)
    db.session.add(row)
    db.session.commit()
    return {
        "success": True,
        "data": {"message": "Product saved successfully.", "product_id": pid},
    }, 201


def remove_saved_product(user_id: int, product_id: str) -> tuple[Dict[str, Any], int]:
    row = SavedProduct.query.filter_by(user_id=user_id, product_id=product_id).first()
    if row is None:
        return {
            "success": False,
            "error": {"code": "NOT_FOUND", "message": "Saved product entry not found."},
        }, 404
    db.session.delete(row)
    db.session.commit()
    return {
        "success": True,
        "data": {"message": "Product removed from saved list.", "product_id": product_id},
    }, 200
