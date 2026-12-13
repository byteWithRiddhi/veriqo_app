from typing import Any, Dict, Optional

from app.extensions import db
from app.models.aspect import Aspect
from app.models.category import Category
from app.models.preference import UserPreference
from app.services.recommendation_service import normalize_weights


def get_user_preferences(
    user_id: int,
    category_slug: Optional[str] = None,
) -> Dict[str, Any]:
    q = Category.query.order_by(Category.category_id.asc())
    if category_slug:
        q = q.filter(Category.slug == category_slug.strip().lower())
    categories = q.all()

    saved_rows = UserPreference.query.filter_by(user_id=user_id).all()
    saved_map = {(r.category_id, r.aspect_id): float(r.weight) for r in saved_rows}

    result: Dict[str, Any] = {}
    for cat in categories:
        core_aspects = sorted(
            [a for a in cat.aspects if not a.is_optional_subtype],
            key=lambda x: x.aspect_id,
        )
        raw_weights = {
            a.aspect_key: saved_map.get((cat.category_id, a.aspect_id), float(a.default_weight))
            for a in core_aspects
        }
        norm = normalize_weights([a.aspect_key for a in core_aspects], raw_weights=raw_weights)
        result[cat.slug] = {
            "category": cat.slug,
            "category_name": cat.category_name,
            "raw_weights": raw_weights,
            "normalized_weights": {k: round(v, 4) for k, v in norm.items()},
        }

    return result


def update_user_preferences(
    user_id: int,
    category_slug: str,
    weights: Dict[str, Any],
) -> tuple[Dict[str, Any], int]:
    cat = Category.query.filter_by(slug=category_slug.strip().lower()).first()
    if cat is None:
        return {
            "success": False,
            "error": {"code": "CATEGORY_NOT_FOUND", "message": f"Unknown category '{category_slug}'."},
        }, 404

    if not isinstance(weights, dict) or not weights:
        return {
            "success": False,
            "error": {"code": "VALIDATION_ERROR", "message": "Provide a non-empty weights object."},
        }, 422

    aspects_by_key = {a.aspect_key: a for a in cat.aspects}
    invalid_keys = [k for k in weights.keys() if k not in aspects_by_key]
    if invalid_keys:
        return {
            "success": False,
            "error": {
                "code": "INVALID_ASPECT_KEY",
                "message": f"Unknown aspect key(s) for {cat.slug}: {', '.join(invalid_keys)}",
            },
        }, 422

    for key, val in weights.items():
        try:
            num = float(val)
        except (TypeError, ValueError):
            return {
                "success": False,
                "error": {"code": "VALIDATION_ERROR", "message": f"Weight for '{key}' must be numeric."},
            }, 422
        if num < 0 or num > 100:
            return {
                "success": False,
                "error": {"code": "VALIDATION_ERROR", "message": f"Weight for '{key}' must be between 0 and 100."},
            }, 422

        asp = aspects_by_key[key]
        pref = UserPreference.query.filter_by(
            user_id=user_id,
            category_id=cat.category_id,
            aspect_id=asp.aspect_id,
        ).first()
        if pref is None:
            pref = UserPreference(
                user_id=user_id,
                category_id=cat.category_id,
                aspect_id=asp.aspect_id,
                weight=num,
            )
            db.session.add(pref)
        else:
            pref.weight = num

    db.session.commit()
    updated = get_user_preferences(user_id, category_slug=cat.slug)
    return {"success": True, "data": updated[cat.slug]}, 200
