from typing import Any, Dict, List, Optional, Tuple

from app.extensions import db
from app.models.aspect import Aspect, ProductAspect
from app.models.category import Category
from app.models.product import Product


def normalize_weights(
    aspect_keys: List[str],
    raw_weights: Optional[Dict[str, float]] = None,
    default_weights: Optional[Dict[str, float]] = None,
) -> Dict[str, float]:
    """Normalize positive aspect importance weights; handle all-zero weights safely."""
    if not aspect_keys:
        return {}

    source = raw_weights if raw_weights is not None else (default_weights or {})
    cleaned = {
        k: max(0.0, min(100.0, float(source.get(k, 0.0) or 0.0)))
        for k in aspect_keys
    }
    total = sum(cleaned.values())
    if total <= 0.0:
        uniform = 1.0 / len(aspect_keys)
        return {k: uniform for k in aspect_keys}
    return {k: cleaned[k] / total for k in aspect_keys}


def compute_preference_alignment(
    product: Product,
    raw_weights: Optional[Dict[str, float]] = None,
) -> Dict[str, Any]:
    """Compute an interpretable preference-alignment score using ONLY available
    aspect evidence. Missing aspects are explicitly listed and NEVER penalized
    as negative sentiment.
    """
    analysis = product.analysis
    summary_list = analysis.aspect_summary_json if analysis else []
    by_key = {item.get("aspectKey"): item for item in summary_list}

    enabled_rows = (
        db.session.query(Aspect)
        .join(ProductAspect, ProductAspect.aspect_id == Aspect.aspect_id)
        .filter(
            ProductAspect.product_id == product.product_id,
            ProductAspect.is_enabled.is_(True),
        )
        .order_by(Aspect.aspect_id.asc())
        .all()
    )
    if not enabled_rows:
        enabled_rows = (
            Aspect.query.filter_by(category_id=product.category_id)
            .order_by(Aspect.aspect_id.asc())
            .all()
        )

    aspect_keys = [a.aspect_key for a in enabled_rows]
    defaults = {a.aspect_key: float(a.default_weight) for a in enabled_rows}
    labels = {a.aspect_key: a.aspect_name for a in enabled_rows}

    coverage = float(analysis.review_coverage) if analysis else float(product.review_coverage)
    total_reviews = int(analysis.total_reviews) if analysis else 0
    has_sufficient_evidence = coverage >= 0.40 and len(summary_list) > 0

    if not has_sufficient_evidence:
        return {
            "has_sufficient_evidence": False,
            "preference_alignment_score": None,
            "score_label": "Preference-Alignment Score (Insufficient Evidence)",
            "review_count": total_reviews,
            "review_coverage": coverage,
            "missing_aspects": aspect_keys,
            "contributions": [],
            "strongest_aspects": [],
            "weakest_aspects": [],
            "explanation": (
                f"Insufficient evidence: {round(coverage * 100)}% review coverage "
                f"({total_reviews} reviews), below the 40% minimum evidence safeguard."
            ),
        }

    # Normalize ONLY across aspects with >=1 mention so missing evidence is not treated as 0%
    available_keys: List[str] = []
    missing_aspects: List[str] = []
    aspect_scores: Dict[str, Tuple[float, int]] = {}

    for k in aspect_keys:
        item = by_key.get(k)
        if item:
            pos = int(item.get("positiveCount", 0))
            neu = int(item.get("neutralCount", 0))
            neg = int(item.get("negativeCount", 0))
            tot = pos + neu + neg
            if tot > 0:
                score = 100.0 * (pos + 0.5 * neu) / tot
                available_keys.append(k)
                aspect_scores[k] = (score, tot)
                continue
        missing_aspects.append(k)

    if not available_keys:
        return {
            "has_sufficient_evidence": False,
            "preference_alignment_score": None,
            "score_label": "Preference-Alignment Score (No Aspect Mentions)",
            "review_count": total_reviews,
            "review_coverage": coverage,
            "missing_aspects": missing_aspects,
            "contributions": [],
            "strongest_aspects": [],
            "weakest_aspects": [],
            "explanation": "No aspect-level sentiment mentions are available for this product yet.",
        }

    norm = normalize_weights(
        available_keys,
        raw_weights=raw_weights,
        default_weights={k: defaults[k] for k in available_keys},
    )

    contributions = []
    weighted_sum = 0.0
    for k in available_keys:
        score, mentions = aspect_scores[k]
        w = norm[k]
        pts = score * w
        weighted_sum += pts
        contributions.append(
            {
                "aspect_key": k,
                "aspect_label": labels.get(k, k),
                "normalized_weight": round(w, 4),
                "aspect_score": round(score, 2),
                "weighted_points": round(pts, 2),
                "mention_count": mentions,
            }
        )

    contributions.sort(key=lambda c: c["normalized_weight"], reverse=True)
    by_score = sorted(contributions, key=lambda c: c["aspect_score"], reverse=True)
    strongest = [
        {"aspect_key": c["aspect_key"], "aspect_label": c["aspect_label"], "score": c["aspect_score"]}
        for c in by_score[:3]
    ]
    weakest = [
        {"aspect_key": c["aspect_key"], "aspect_label": c["aspect_label"], "score": c["aspect_score"]}
        for c in reversed(by_score[-2:])
    ]

    top_focus = " & ".join(c["aspect_label"] for c in contributions[:2])
    missing_note = (
        f" Missing aspects excluded from penalty: {', '.join(missing_aspects)}."
        if missing_aspects
        else ""
    )
    explanation = (
        f"Preference-alignment score ({round(weighted_sum, 1)}%) reflects weighted customer/demo "
        f"sentiment led by {top_focus} across {total_reviews} reviews "
        f"({round(coverage * 100)}% coverage).{missing_note}"
    )

    return {
        "has_sufficient_evidence": True,
        "preference_alignment_score": round(min(100.0, max(0.0, weighted_sum)), 2),
        "score_label": "Preference-Alignment Score (Not an Objective Quality Guarantee)",
        "review_count": total_reviews,
        "review_coverage": coverage,
        "missing_aspects": missing_aspects,
        "contributions": contributions,
        "strongest_aspects": strongest,
        "weakest_aspects": weakest,
        "explanation": explanation,
    }


def recommend_products(
    category_slug: Optional[str] = None,
    sub_type: Optional[str] = None,
    max_price: Optional[int] = None,
    brands: Optional[List[str]] = None,
    required_specs: Optional[Dict[str, str]] = None,
    raw_weights: Optional[Dict[str, float]] = None,
    limit: int = 10,
) -> Dict[str, Any]:
    """Category-aware personalized ranking engine."""
    q = Product.query.join(Category)
    if category_slug:
        q = q.filter(Category.slug == category_slug.strip().lower())
    if sub_type:
        q = q.filter(Product.sub_type == sub_type.strip().lower())
    if max_price is not None:
        q = q.filter(Product.price <= int(max_price))
    if brands:
        lower_brands = {b.strip().lower() for b in brands if b.strip()}
        if lower_brands:
            q = q.filter(db.func.lower(Product.brand).in_(lower_brands))

    candidates = q.all()

    if required_specs:
        filtered = []
        for p in candidates:
            specs_blob = " ".join(
                f"{k} {v}".lower() for k, v in (p.specifications or {}).items()
            )
            desc_blob = f"{p.name} {p.description}".lower()
            combined = f"{specs_blob} {desc_blob}"
            if all(str(val).lower() in combined for val in required_specs.values() if val):
                filtered.append(p)
        candidates = filtered

    scored_items = []
    for p in candidates:
        eval_res = compute_preference_alignment(p, raw_weights=raw_weights)
        scored_items.append((p, eval_res))

    # Sort sufficient-evidence products by preference alignment score descending, then price ascending
    scored_items.sort(
        key=lambda pair: (
            1 if pair[1]["has_sufficient_evidence"] else 0,
            pair[1]["preference_alignment_score"] or -1.0,
            -pair[0].price,
        ),
        reverse=True,
    )

    ranked = []
    for rank_idx, (p, eval_res) in enumerate(scored_items[: max(1, min(limit, 35))], start=1):
        d = p.to_dict(include_analysis=True)
        d["rank"] = rank_idx
        d["recommendation"] = {
            **eval_res,
            "strengths": p.strengths_json or [],
            "weaknesses": p.weaknesses_json or [],
        }
        ranked.append(d)

    budget_sorted = sorted(
        [item for item in ranked if item["recommendation"]["has_sufficient_evidence"]],
        key=lambda x: (
            x["price"],
            -(x["recommendation"]["preference_alignment_score"] or 0.0),
        ),
    )

    return {
        "category": category_slug or "all",
        "score_disclaimer": (
            "Scores represent mathematical preference alignment with selected aspect weights "
            "and available review evidence, never objective product quality or medical suitability."
        ),
        "total_matched": len(scored_items),
        "best_preference_match": ranked[0] if ranked else None,
        "best_budget_match": budget_sorted[0] if budget_sorted else None,
        "recommendations": ranked,
        "top_alternatives": ranked[1:4] if len(ranked) > 1 else [],
    }
