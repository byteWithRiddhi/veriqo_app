from typing import Any, Dict, List, Optional, Tuple

from sqlalchemy import func, or_

from app.models.aspect import Aspect, ProductAspect
from app.models.category import Category
from app.models.product import Product, ProductAnalysis
from app.models.review import Review


def list_categories() -> List[Dict[str, Any]]:
    categories = Category.query.order_by(Category.category_id.asc()).all()
    results = []
    for cat in categories:
        d = cat.to_dict(include_aspects=True)
        d["product_count"] = Product.query.filter_by(category_id=cat.category_id).count()
        results.append(d)
    return results


def get_products_paginated(
    category_slug: Optional[str] = None,
    brand: Optional[str] = None,
    query_text: Optional[str] = None,
    max_price: Optional[int] = None,
    min_rating: Optional[float] = None,
    sub_type: Optional[str] = None,
    sort_by: str = "featured",
    page: int = 1,
    per_page: int = 20,
) -> Tuple[List[Dict[str, Any]], Dict[str, Any], List[str]]:
    q = Product.query.join(Category, Product.category_id == Category.category_id)

    if category_slug:
        q = q.filter(Category.slug == category_slug.strip().lower())
    if brand:
        q = q.filter(func.lower(Product.brand) == brand.strip().lower())
    if sub_type:
        q = q.filter(func.lower(Product.sub_type) == sub_type.strip().lower())
    if max_price is not None:
        q = q.filter(Product.price <= max_price)
    if min_rating is not None:
        q = q.filter(Product.demo_rating >= min_rating)
    if query_text and query_text.strip():
        like = f"%{query_text.strip()}%"
        q = q.filter(
            or_(
                Product.name.ilike(like),
                Product.brand.ilike(like),
                Product.description.ilike(like),
                Category.category_name.ilike(like),
            )
        )

    if sort_by == "price_asc":
        q = q.order_by(Product.price.asc())
    elif sort_by == "price_desc":
        q = q.order_by(Product.price.desc())
    elif sort_by == "rating_desc":
        q = q.order_by(Product.demo_rating.desc())
    elif sort_by == "reviews_desc":
        q = q.outerjoin(ProductAnalysis).order_by(
            func.coalesce(ProductAnalysis.total_reviews, 0).desc()
        )
    else:
        q = q.order_by(Product.is_featured.desc(), Product.product_id.asc())

    page = max(1, page)
    per_page = max(1, min(per_page, 50))
    pagination = q.paginate(page=page, per_page=per_page, error_out=False)

    brand_q = Product.query.join(Category)
    if category_slug:
        brand_q = brand_q.filter(Category.slug == category_slug.strip().lower())
    brands = sorted({row[0] for row in brand_q.with_entities(Product.brand).distinct().all()})

    items = [p.to_dict(include_analysis=True) for p in pagination.items]
    meta = {
        "page": pagination.page,
        "per_page": pagination.per_page,
        "total_items": pagination.total,
        "total_pages": pagination.pages,
    }
    return items, meta, brands


def get_product_detail(product_id: str) -> Optional[Dict[str, Any]]:
    product = Product.query.filter_by(product_id=product_id).first()
    if product is None:
        return None

    data = product.to_dict(include_analysis=True)
    enabled_aspects = (
        Aspect.query.join(ProductAspect, ProductAspect.aspect_id == Aspect.aspect_id)
        .filter(
            ProductAspect.product_id == product_id,
            ProductAspect.is_enabled.is_(True),
        )
        .order_by(Aspect.aspect_id.asc())
        .all()
    )
    data["enabled_aspects"] = [a.to_dict() for a in enabled_aspects]

    sample_reviews = (
        Review.query.filter_by(product_id=product_id)
        .order_by(Review.review_id.desc())
        .limit(5)
        .all()
    )
    data["reviewSamples"] = [
        {
            "reviewId": f"rev_{r.review_id}",
            "aspectKey": (
                r.aspect_sentiments[0].aspect.aspect_key
                if r.aspect_sentiments and r.aspect_sentiments[0].aspect
                else ""
            ),
            "sentimentLabel": r.sentiment_label
            or (
                r.aspect_sentiments[0].sentiment
                if r.aspect_sentiments
                else "Neutral"
            ),
            "excerpt": r.review_text,
            "sourceLabel": r.source,
            "reviewDate": r.review_date.isoformat() if r.review_date else "",
            "isSynthetic": bool(r.is_synthetic),
        }
        for r in sample_reviews
    ]
    return data
