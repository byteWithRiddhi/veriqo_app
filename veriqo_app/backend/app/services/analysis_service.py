from collections import defaultdict
from datetime import datetime, timezone
from typing import Any, Dict, List, Optional

from app.extensions import db
from app.models.aspect import Aspect, ProductAspect, ReviewAspectSentiment
from app.models.product import Product, ProductAnalysis
from app.models.review import Review


def recompute_product_analysis(
    product_id: str,
    analysis_version: str = "v1",
) -> Optional[ProductAnalysis]:
    """Aggregate aspect-level sentiment counts & model confidence from
    ReviewAspectSentiment rows and update cached ProductAnalysis.
    """
    product = db.session.get(Product, product_id)
    if product is None:
        return None

    enabled_aspects = (
        db.session.query(Aspect)
        .join(ProductAspect, ProductAspect.aspect_id == Aspect.aspect_id)
        .filter(
            ProductAspect.product_id == product_id,
            ProductAspect.is_enabled.is_(True),
        )
        .order_by(Aspect.aspect_id.asc())
        .all()
    )
    if not enabled_aspects:
        enabled_aspects = (
            Aspect.query.filter_by(category_id=product.category_id)
            .order_by(Aspect.aspect_id.asc())
            .all()
        )

    rows = (
        db.session.query(ReviewAspectSentiment, Aspect)
        .join(Review, Review.review_id == ReviewAspectSentiment.review_id)
        .join(Aspect, Aspect.aspect_id == ReviewAspectSentiment.aspect_id)
        .filter(Review.product_id == product_id)
        .all()
    )

    counts: Dict[str, Dict[str, Any]] = defaultdict(
        lambda: {"Positive": 0, "Neutral": 0, "Negative": 0, "conf_sum": 0.0, "n": 0}
    )
    for ras, asp in rows:
        bucket = counts[asp.aspect_key]
        if ras.sentiment in ("Positive", "Neutral", "Negative"):
            bucket[ras.sentiment] += 1
        bucket["conf_sum"] += float(ras.confidence or 0.0)
        bucket["n"] += 1

    total_reviews = Review.query.filter_by(product_id=product_id).count()
    reviews_with_aspects = (
        db.session.query(Review.review_id)
        .join(ReviewAspectSentiment, Review.review_id == ReviewAspectSentiment.review_id)
        .filter(Review.product_id == product_id)
        .distinct()
        .count()
    )
    coverage = round(reviews_with_aspects / total_reviews, 3) if total_reviews > 0 else 0.0

    aspect_summary: List[Dict[str, Any]] = []
    pos_all = neu_all = neg_all = 0

    for asp in enabled_aspects:
        b = counts.get(asp.aspect_key)
        pos = b["Positive"] if b else 0
        neu = b["Neutral"] if b else 0
        neg = b["Negative"] if b else 0
        n = b["n"] if b else 0
        avg_conf = round(b["conf_sum"] / n, 4) if n > 0 else 0.0
        pos_all += pos
        neu_all += neu
        neg_all += neg
        aspect_summary.append(
            {
                "aspectKey": asp.aspect_key,
                "aspectLabel": asp.aspect_name,
                "positiveCount": pos,
                "neutralCount": neu,
                "negativeCount": neg,
                "avgConfidence": avg_conf,
            }
        )

    analysis = ProductAnalysis.query.filter_by(product_id=product_id).first()
    if analysis is None:
        analysis = ProductAnalysis(product_id=product_id)
        db.session.add(analysis)

    analysis.positive_count = pos_all
    analysis.neutral_count = neu_all
    analysis.negative_count = neg_all
    analysis.total_reviews = total_reviews
    analysis.review_coverage = coverage
    analysis.aspect_summary_json = aspect_summary
    analysis.analysis_version = analysis_version
    analysis.updated_at = datetime.now(timezone.utc)
    db.session.commit()
    return analysis


def get_product_analysis(product_id: str) -> Optional[Dict[str, Any]]:
    product = db.session.get(Product, product_id)
    if product is None:
        return None

    analysis = product.analysis
    if analysis is None:
        analysis = recompute_product_analysis(product_id)

    raw_aspects = analysis.aspect_summary_json or []
    enriched_aspects = []
    for item in raw_aspects:
        pos = int(item.get("positiveCount", 0))
        neu = int(item.get("neutralCount", 0))
        neg = int(item.get("negativeCount", 0))
        total = pos + neu + neg
        score = round(100.0 * (pos + 0.5 * neu) / total, 2) if total > 0 else None
        enriched_aspects.append(
            {
                "aspectKey": item.get("aspectKey", ""),
                "aspectLabel": item.get("aspectLabel", ""),
                "positiveCount": pos,
                "neutralCount": neu,
                "negativeCount": neg,
                "totalMentions": total,
                "positivePct": round((pos / total) * 100, 1) if total > 0 else 0.0,
                "neutralPct": round((neu / total) * 100, 1) if total > 0 else 0.0,
                "negativePct": round((neg / total) * 100, 1) if total > 0 else 0.0,
                "scoreOutOf100": score,
                "avgConfidence": item.get("avgConfidence"),
                "hasEvidence": total > 0,
            }
        )

    coverage = float(analysis.review_coverage)
    synthetic_count = Review.query.filter_by(product_id=product_id, is_synthetic=True).count()
    real_count = Review.query.filter_by(product_id=product_id, is_synthetic=False).count()

    return {
        "product_id": product.product_id,
        "product_name": product.name,
        "category": product.category.slug if product.category else "",
        "sub_type": product.sub_type,
        "positive_count": int(analysis.positive_count),
        "neutral_count": int(analysis.neutral_count),
        "negative_count": int(analysis.negative_count),
        "total_mentions": int(analysis.positive_count + analysis.neutral_count + analysis.negative_count),
        "sample_size": int(analysis.total_reviews),
        "review_coverage": coverage,
        "has_sufficient_evidence": coverage >= 0.40,
        "analysis_version": analysis.analysis_version,
        "updated_at": analysis.updated_at.isoformat() if analysis.updated_at else None,
        "data_provenance": {
            "is_demonstration_data": bool(product.is_demonstration_data) and real_count == 0,
            "data_source_label": product.data_source_label,
            "synthetic_review_records": synthetic_count,
            "verified_customer_review_records": real_count,
        },
        "aspects": enriched_aspects,
    }


def get_product_reviews_paginated(
    product_id: str,
    aspect_key: Optional[str] = None,
    sentiment: Optional[str] = None,
    page: int = 1,
    per_page: int = 10,
) -> Optional[Dict[str, Any]]:
    product = db.session.get(Product, product_id)
    if product is None:
        return None

    q = Review.query.filter(Review.product_id == product_id)
    if aspect_key or sentiment:
        q = q.join(ReviewAspectSentiment).join(Aspect)
        if aspect_key:
            q = q.filter(Aspect.aspect_key == aspect_key)
        if sentiment:
            q = q.filter(ReviewAspectSentiment.sentiment == sentiment.capitalize())
        q = q.distinct()

    q = q.order_by(Review.review_id.desc())
    page = max(1, page)
    per_page = max(1, min(per_page, 50))
    pag = q.paginate(page=page, per_page=per_page, error_out=False)

    return {
        "product_id": product_id,
        "reviews": [r.to_dict() for r in pag.items],
        "meta": {
            "page": pag.page,
            "per_page": pag.per_page,
            "total_items": pag.total,
            "total_pages": pag.pages,
        },
    }
