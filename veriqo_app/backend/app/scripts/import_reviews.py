"""Import an authorized customer-review CSV or Excel dataset into the database
and run aspect-based sentiment analysis using the trained Joblib ML model.
"""

import argparse
from datetime import date

import pandas as pd

from app import create_app
from app.extensions import db
from app.ml.dataset_ingestion import inspect_and_clean_dataset, load_raw_dataset
from app.ml.inference import SentimentInferenceEngine
from app.models.aspect import Aspect, ProductAspect, ReviewAspectSentiment
from app.models.product import Product
from app.models.review import DatasetSource, Review
from app.services.analysis_service import recompute_product_analysis


def import_reviews_dataset(
    file_path: str,
    source_name: str,
    dataset_label: str,
    license_name: str,
    is_synthetic: bool = False,
) -> dict:
    raw_df = load_raw_dataset(file_path)
    clean_df, audit = inspect_and_clean_dataset(
        raw_df,
        source_name=source_name,
        license_name=license_name,
        is_synthetic=is_synthetic,
    )

    engine = SentimentInferenceEngine()
    if not engine.is_loaded:
        raise RuntimeError("Trained ML model not found. Run train_model.py first.")

    src = DatasetSource.query.filter_by(source_name=source_name).first()
    if src is None:
        src = DatasetSource(
            source_name=source_name,
            dataset_label=dataset_label,
            license_name=license_name,
            is_synthetic=is_synthetic,
            origin_note=f"Imported from {file_path}",
            record_count=0,
        )
        db.session.add(src)
        db.session.flush()

    touched_products = set()
    imported_reviews = 0
    extracted_aspects = 0

    for _, row in clean_df.iterrows():
        pid = str(row.get("product_id", "")).strip()
        product = db.session.get(Product, pid)
        if product is None:
            continue

        r_date = None
        raw_date = row.get("review_date")
        if raw_date is not None and not pd.isna(raw_date):
            try:
                r_date = date.fromisoformat(str(raw_date)[:10])
            except ValueError:
                r_date = None

        rating = None
        if "rating" in clean_df.columns and not pd.isna(row.get("rating")):
            rating = float(row["rating"])

        rev = Review(
            product_id=pid,
            source_id=src.source_id,
            review_text=str(row["review_text"]),
            rating=rating,
            review_date=r_date,
            source=source_name,
            dataset_label=dataset_label,
            is_synthetic=is_synthetic,
            sentiment_label=str(row["sentiment_label"]),
        )
        db.session.add(rev)
        db.session.flush()
        imported_reviews += 1

        enabled_rows = (
            db.session.query(Aspect.aspect_key, Aspect.aspect_id)
            .join(ProductAspect, ProductAspect.aspect_id == Aspect.aspect_id)
            .filter(
                ProductAspect.product_id == pid,
                ProductAspect.is_enabled.is_(True),
            )
            .all()
        )
        enabled_map = {k: aid for k, aid in enabled_rows}

        cat_slug = product.category.slug if product.category else ""
        aspect_results = engine.analyze_review(
            review_text=rev.review_text,
            category_slug=cat_slug,
            enabled_aspects=list(enabled_map.keys()) if enabled_map else None,
        )
        for item in aspect_results:
            aid = enabled_map.get(item["aspect_key"])
            if aid is None:
                continue
            db.session.add(
                ReviewAspectSentiment(
                    review_id=rev.review_id,
                    aspect_id=aid,
                    sentiment=item["sentiment"],
                    confidence=item["confidence"],
                    clause_text=item["clause_text"],
                    model_version=item["model_version"],
                )
            )
            extracted_aspects += 1

        touched_products.add(pid)

    src.record_count = Review.query.filter_by(source_id=src.source_id).count()
    db.session.commit()

    for pid in touched_products:
        recompute_product_analysis(pid, analysis_version=engine.version)

    return {
        "audit": audit,
        "imported_reviews": imported_reviews,
        "extracted_aspect_sentiments": extracted_aspects,
        "updated_products": sorted(touched_products),
    }


def main() -> None:
    parser = argparse.ArgumentParser(description="Import authorized reviews into Veriqo DB.")
    parser.add_argument("--file", required=True, help="Path to CSV/Excel review dataset.")
    parser.add_argument("--source-name", required=True)
    parser.add_argument("--dataset-label", required=True)
    parser.add_argument("--license", required=True)
    parser.add_argument("--synthetic", action="store_true")
    args = parser.parse_args()

    app = create_app()
    with app.app_context():
        result = import_reviews_dataset(
            file_path=args.file,
            source_name=args.source_name,
            dataset_label=args.dataset_label,
            license_name=args.license,
            is_synthetic=args.synthetic,
        )
        print("Import Summary:", result)


if __name__ == "__main__":
    main()
