from typing import Any, Dict, List, Optional

from app.extensions import db
from app.models.comparison import ComparisonHistory
from app.models.product import Product
from app.services.recommendation_service import compute_preference_alignment


def compare_products(
    product_ids: List[str],
    user_id: Optional[int] = None,
    save_history: bool = False,
    allow_cross_category: bool = False,
    user_weights_by_category: Optional[Dict[str, Dict[str, float]]] = None,
) -> tuple[Dict[str, Any], int]:
    unique_ids = []
    for pid in product_ids:
        pid_clean = str(pid).strip()
        if pid_clean and pid_clean not in unique_ids:
            unique_ids.append(pid_clean)

    if len(unique_ids) < 2 or len(unique_ids) > 3:
        return {
            "success": False,
            "error": {
                "code": "INVALID_COMPARISON_COUNT",
                "message": "Select 2 or 3 distinct products to compare.",
            },
        }, 400

    products = [db.session.get(Product, pid) for pid in unique_ids]
    if any(p is None for p in products):
        return {
            "success": False,
            "error": {
                "code": "PRODUCT_NOT_FOUND",
                "message": "One or more selected products were not found.",
            },
        }, 404

    categories = {p.category.slug for p in products if p.category}
    if len(categories) > 1 and not allow_cross_category:
        return {
            "success": False,
            "error": {
                "code": "CATEGORY_MISMATCH",
                "message": "Comparison requires products from the same category unless cross-category comparison is explicitly requested.",
            },
        }, 400

    # Check skincare product-type compatibility warning when comparing e.g. sunscreen vs serum
    sub_types = {p.sub_type for p in products if p.sub_type}
    compatibility_note = None
    if len(sub_types) > 1:
        compatibility_note = (
            f"Note: Comparing different product types ({', '.join(sorted(sub_types))}); "
            "only shared aspects apply to all items."
        )

    primary_category = products[0].category
    all_spec_keys: List[str] = []
    for p in products:
        for k in (p.specifications or {}).keys():
            if k not in all_spec_keys:
                all_spec_keys.append(k)

    spec_matrix = []
    for key in all_spec_keys:
        spec_matrix.append(
            {
                "spec_key": key,
                "values": {
                    p.product_id: (p.specifications or {}).get(key, "Unavailable")
                    for p in products
                },
            }
        )

    # Category-aware aspect matrix
    aspect_keys_order: List[str] = []
    aspect_labels: Dict[str, str] = {}
    for p in products:
        summary = p.analysis.aspect_summary_json if p.analysis else []
        for a in summary:
            ak = a.get("aspectKey")
            if ak and ak not in aspect_keys_order:
                aspect_keys_order.append(ak)
                aspect_labels[ak] = a.get("aspectLabel", ak)

    aspect_matrix = []
    for ak in aspect_keys_order:
        row_scores: Dict[str, Any] = {}
        for p in products:
            summary = p.analysis.aspect_summary_json if p.analysis else []
            match = next((x for x in summary if x.get("aspectKey") == ak), None)
            if match:
                pos = int(match.get("positiveCount", 0))
                neu = int(match.get("neutralCount", 0))
                neg = int(match.get("negativeCount", 0))
                tot = pos + neu + neg
                row_scores[p.product_id] = {
                    "score_out_of_100": round(100.0 * (pos + 0.5 * neu) / tot, 1) if tot > 0 else None,
                    "mentions": tot,
                    "positive": pos,
                    "neutral": neu,
                    "negative": neg,
                }
            else:
                row_scores[p.product_id] = None
        aspect_matrix.append(
            {
                "aspect_key": ak,
                "aspect_label": aspect_labels.get(ak, ak),
                "products": row_scores,
            }
        )

    product_items = []
    for p in products:
        cat_slug = p.category.slug if p.category else ""
        weights = (user_weights_by_category or {}).get(cat_slug)
        alignment = compute_preference_alignment(p, raw_weights=weights)
        item_dict = p.to_dict(include_analysis=True)
        item_dict["preference_alignment"] = alignment
        product_items.append(item_dict)

    saved_record = None
    if save_history and user_id is not None and primary_category is not None:
        rec = ComparisonHistory(
            user_id=user_id,
            category_id=primary_category.category_id,
            products=unique_ids,
        )
        db.session.add(rec)
        db.session.commit()
        saved_record = rec.to_dict()

    return {
        "success": True,
        "data": {
            "category": primary_category.slug if primary_category else "",
            "compatibility_note": compatibility_note,
            "products": product_items,
            "specification_matrix": spec_matrix,
            "aspect_matrix": aspect_matrix,
            "saved_record": saved_record,
        },
    }, 200


def get_user_comparison_history(
    user_id: int,
    page: int = 1,
    per_page: int = 10,
) -> Dict[str, Any]:
    pag = (
        ComparisonHistory.query.filter_by(user_id=user_id)
        .order_by(ComparisonHistory.comparison_id.desc())
        .paginate(page=max(1, page), per_page=max(1, min(per_page, 30)), error_out=False)
    )
    return {
        "items": [r.to_dict() for r in pag.items],
        "meta": {
            "page": pag.page,
            "per_page": pag.per_page,
            "total_items": pag.total,
            "total_pages": pag.pages,
        },
    }
