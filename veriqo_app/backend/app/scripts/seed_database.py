"""Idempotent database seeder for Veriqo.

Populates:
- 5 configurable categories (smartphones, headphones, smartwatches, laptops, skincare)
- Category-specific aspect definitions & keywords
- 20 existing electronics products from assets/data/demo_catalogue.json
- 15 verified skincare products from backend/app/data/skincare_catalogue.json
- Product specifications, product-level aspect toggles, dataset provenance,
  demonstration reviews, aspect sentiment rows, and cached product_analysis.

Never drops tables or deletes existing user accounts or user preferences.
"""

import json
import os
from datetime import date
from typing import Dict, List

from app import create_app
from app.extensions import db
from app.ml.aspect_extraction import CATEGORY_REGISTRY
from app.models.aspect import Aspect, ProductAspect, ReviewAspectSentiment
from app.models.category import Category
from app.models.product import Product, ProductAnalysis, ProductSpecification
from app.models.review import DatasetSource, Review

BACKEND_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
PROJECT_ROOT = os.path.abspath(os.path.join(BACKEND_DIR, ".."))
ELECTRONICS_JSON = os.path.join(PROJECT_ROOT, "assets", "data", "demo_catalogue.json")
SKINCARE_JSON = os.path.join(BACKEND_DIR, "app", "data", "skincare_catalogue.json")


def _seed_categories_and_aspects() -> Dict[str, Category]:
    categories: Dict[str, Category] = {}
    for slug, cfg in CATEGORY_REGISTRY.items():
        cat = Category.query.filter_by(slug=slug).first()
        if cat is None:
            cat = Category(
                slug=slug,
                category_name=cfg["category_name"],
                short_label=cfg["short_label"],
                image_folder=cfg["image_folder"],
                description=cfg["description"],
                extra_attributes_json=cfg.get("extra_attributes", []),
            )
            db.session.add(cat)
            db.session.flush()
        else:
            cat.category_name = cfg["category_name"]
            cat.short_label = cfg["short_label"]
            cat.image_folder = cfg["image_folder"]
            cat.description = cfg["description"]
            cat.extra_attributes_json = cfg.get("extra_attributes", [])

        for spec in cfg["aspects"]:
            asp = Aspect.query.filter_by(
                category_id=cat.category_id, aspect_key=spec.key
            ).first()
            if asp is None:
                asp = Aspect(
                    category_id=cat.category_id,
                    aspect_key=spec.key,
                    aspect_name=spec.label,
                    default_weight=spec.default_weight,
                    keywords_json=list(spec.keywords),
                    is_optional_subtype=spec.is_optional_subtype,
                )
                db.session.add(asp)
            else:
                asp.aspect_name = spec.label
                asp.default_weight = spec.default_weight
                asp.keywords_json = list(spec.keywords)
                asp.is_optional_subtype = spec.is_optional_subtype

        categories[slug] = cat

    db.session.flush()
    return categories


def _seed_dataset_source() -> DatasetSource:
    src = DatasetSource.query.filter_by(
        source_name="Veriqo Academic Demo Seed"
    ).first()
    if src is None:
        src = DatasetSource(
            source_name="Veriqo Academic Demo Seed",
            dataset_label="Synthetic Demo Dataset (Academic Research Prototype)",
            license_name="Internal Academic Demonstration Data (Non-Commercial)",
            is_synthetic=True,
            origin_note="Seeded from demo_catalogue.json and verified skincare product specs with clearly marked synthetic review samples.",
            record_count=0,
        )
        db.session.add(src)
        db.session.flush()
    return src


def _sync_product_specs(product: Product, specs: dict, verified: bool) -> None:
    for key, val in specs.items():
        row = ProductSpecification.query.filter_by(
            product_id=product.product_id, spec_key=str(key)
        ).first()
        if row is None:
            row = ProductSpecification(
                product_id=product.product_id,
                spec_key=str(key),
                spec_value=str(val),
                is_verified=verified,
                source_note=(
                    "Verified against brand product listings"
                    if verified
                    else "Demo specification"
                ),
            )
            db.session.add(row)
        else:
            row.spec_value = str(val)
            row.is_verified = verified


def _sync_product_aspects(product: Product, cat_slug: str, sub_type: str | None) -> None:
    cat_cfg = CATEGORY_REGISTRY[cat_slug]
    sub_map = cat_cfg.get("sub_type_aspects", {})
    allowed_keys = set(sub_map[sub_type]) if (sub_type and sub_type in sub_map) else None

    aspects = Aspect.query.filter_by(category_id=product.category_id).all()
    for asp in aspects:
        enabled = (
            asp.aspect_key in allowed_keys
            if allowed_keys is not None
            else (not asp.is_optional_subtype)
        )
        pa = ProductAspect.query.filter_by(
            product_id=product.product_id, aspect_id=asp.aspect_id
        ).first()
        if pa is None:
            db.session.add(
                ProductAspect(
                    product_id=product.product_id,
                    aspect_id=asp.aspect_id,
                    is_enabled=enabled,
                )
            )
        else:
            pa.is_enabled = enabled


def _default_skincare_aspect_summary(item: dict, cat: Category) -> List[dict]:
    """Build clearly labelled synthetic demo aspect distributions for skincare."""
    sub_type = item.get("sub_type")
    sub_map = CATEGORY_REGISTRY["skincare"]["sub_type_aspects"]
    enabled_keys = sub_map.get(sub_type, [a.aspect_key for a in cat.aspects])
    aspects_by_key = {a.aspect_key: a for a in cat.aspects}

    base_count = max(12, int(item.get("reviewCount", 32)))
    pid_hash = sum(ord(c) for c in item["id"])
    summary = []
    for idx, key in enumerate(enabled_keys):
        asp = aspects_by_key.get(key)
        if not asp:
            continue
        # Deterministic, non-uniform aspect variation grounded in product traits
        pos = max(4, int(base_count * (0.58 + ((pid_hash + idx * 7) % 25) / 100.0)))
        neu = max(2, int(base_count * (0.14 + ((pid_hash + idx * 3) % 10) / 100.0)))
        neg = max(1, base_count - pos - neu)
        if key in ("white_cast", "greasiness") and sub_type == "sunscreen":
            if "Matte" in item["name"] or "Hyaluronic" in item["name"]:
                pos, neu, neg = int(base_count * 0.72), int(base_count * 0.16), max(2, int(base_count * 0.12))
            elif "Detan" in item["name"] or "Glow+" in item["name"]:
                pos, neu, neg = int(base_count * 0.52), int(base_count * 0.24), max(4, int(base_count * 0.24))
        if key == "fragrance" and "Minimalist" in item["brand"]:
            pos, neu, neg = int(base_count * 0.84), int(base_count * 0.10), max(1, int(base_count * 0.06))

        summary.append(
            {
                "aspectKey": asp.aspect_key,
                "aspectLabel": asp.aspect_name,
                "positiveCount": pos,
                "neutralCount": neu,
                "negativeCount": neg,
            }
        )
    return summary


def _seed_products(categories: Dict[str, Category], source: DatasetSource) -> int:
    with open(ELECTRONICS_JSON, "r", encoding="utf-8") as f:
        electronics = json.load(f)
    with open(SKINCARE_JSON, "r", encoding="utf-8") as f:
        skincare = json.load(f)

    all_items = [(item, False) for item in electronics] + [
        (item, True) for item in skincare
    ]

    seeded_reviews = 0
    for item, is_skincare in all_items:
        cat_slug = item["category"]
        cat = categories[cat_slug]
        pid = item["id"]
        sub_type = item.get("sub_type")

        prod = db.session.get(Product, pid)
        if prod is None:
            prod = Product(
                product_id=pid,
                category_id=cat.category_id,
                sub_type=sub_type,
                name=item["name"],
                brand=item["brand"],
                description=item["description"],
                price=int(item["price"]),
                specifications=item.get("specifications", {}),
                image_url=item.get("image", ""),
                image_gallery=item.get("imageGallery", [item.get("image", "")]),
                strengths_json=item.get("strengths", []),
                weaknesses_json=item.get("weaknesses", []),
                demo_rating=float(item.get("rating", 0.0)),
                review_coverage=float(item.get("reviewCoverage", 0.0)),
                is_featured=bool(item.get("isFeatured", False)),
                is_trending=bool(item.get("isTrending", False)),
                data_source_label=item.get("dataSourceLabel", "Synthetic Demo Dataset"),
                is_demonstration_data=True,
            )
            db.session.add(prod)
            db.session.flush()
        else:
            prod.sub_type = sub_type
            prod.specifications = item.get("specifications", {})
            prod.strengths_json = item.get("strengths", [])
            prod.weaknesses_json = item.get("weaknesses", [])

        _sync_product_specs(prod, item.get("specifications", {}), verified=is_skincare)
        _sync_product_aspects(prod, cat_slug, sub_type)

        # Seed sample reviews if product currently has none
        if prod.reviews.count() == 0:
            aspects_by_key = {a.aspect_key: a for a in cat.aspects}
            samples = item.get("reviewSamples", [])
            if not samples and is_skincare:
                samples = [
                    {
                        "aspectKey": "texture",
                        "sentimentLabel": "Positive",
                        "excerpt": (item.get("strengths") or ["Pleasant everyday texture."])[0],
                        "reviewDate": "2026-04-10",
                    },
                    {
                        "aspectKey": "irritation_experience",
                        "sentimentLabel": "Negative",
                        "excerpt": (item.get("weaknesses") or ["Mixed comfort on sensitive skin."])[0],
                        "reviewDate": "2026-04-14",
                    },
                ]

            for s in samples:
                r_date = None
                raw_d = s.get("reviewDate")
                if raw_d:
                    try:
                        r_date = date.fromisoformat(raw_d)
                    except ValueError:
                        r_date = None
                rev = Review(
                    product_id=pid,
                    source_id=source.source_id,
                    review_text=s["excerpt"],
                    rating=4.5 if s["sentimentLabel"] == "Positive" else (2.5 if s["sentimentLabel"] == "Negative" else 3.0),
                    review_date=r_date,
                    source=s.get("sourceLabel", "Synthetic Demo Sample"),
                    dataset_label=source.dataset_label,
                    is_synthetic=True,
                    sentiment_label=s["sentimentLabel"],
                )
                db.session.add(rev)
                db.session.flush()
                seeded_reviews += 1

                asp = aspects_by_key.get(s.get("aspectKey", ""))
                if asp is not None:
                    db.session.add(
                        ReviewAspectSentiment(
                            review_id=rev.review_id,
                            aspect_id=asp.aspect_id,
                            sentiment=s["sentimentLabel"],
                            confidence=0.88,
                            clause_text=s["excerpt"][:480],
                            model_version="seed_demo_v1",
                        )
                    )

        # Seed or update cached product_analysis if not present
        analysis = ProductAnalysis.query.filter_by(product_id=pid).first()
        if analysis is None:
            summary = item.get("aspectSentiments") or _default_skincare_aspect_summary(item, cat)
            pos_total = sum(int(a.get("positiveCount", 0)) for a in summary)
            neu_total = sum(int(a.get("neutralCount", 0)) for a in summary)
            neg_total = sum(int(a.get("negativeCount", 0)) for a in summary)
            db.session.add(
                ProductAnalysis(
                    product_id=pid,
                    positive_count=pos_total,
                    neutral_count=neu_total,
                    negative_count=neg_total,
                    total_reviews=int(item.get("reviewCount", 0)),
                    review_coverage=float(item.get("reviewCoverage", 0.0)),
                    aspect_summary_json=summary,
                    analysis_version="seed_demo_v1",
                )
            )

    source.record_count = Review.query.filter_by(source_id=source.source_id).count()
    db.session.commit()
    return len(all_items)


def seed_all() -> dict:
    categories = _seed_categories_and_aspects()
    source = _seed_dataset_source()
    product_count = _seed_products(categories, source)
    return {
        "categories": len(categories),
        "products": product_count,
        "reviews": Review.query.count(),
    }


def main() -> None:
    app = create_app()
    with app.app_context():
        db.create_all()
        summary = seed_all()
        print("Database seeded successfully:", summary)


if __name__ == "__main__":
    main()
