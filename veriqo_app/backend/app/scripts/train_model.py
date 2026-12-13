"""Train TF-IDF + Logistic Regression sentiment classifier (and Naive Bayes baseline)
and save a reproducible Joblib pipeline artifact.
"""

import argparse
import os

from app import create_app
from app.extensions import db
from app.ml.dataset_ingestion import inspect_and_clean_dataset, load_raw_dataset
from app.ml.sentiment_model import DEFAULT_ARTIFACT_PATH, train_and_evaluate
from app.models.review import ModelVersion
from app.scripts.prepare_dataset import (
    CLEAN_DIR,
    RAW_DIR,
    generate_synthetic_pipeline_dataset,
)


def main() -> None:
    parser = argparse.ArgumentParser(description="Train Veriqo TF-IDF + LogisticRegression model.")
    parser.add_argument(
        "--dataset",
        default=os.path.join(CLEAN_DIR, "cleaned_reviews.csv"),
        help="Path to cleaned CSV dataset.",
    )
    parser.add_argument("--artifact", default=DEFAULT_ARTIFACT_PATH)
    parser.add_argument("--version-tag", default=None)
    parser.add_argument("--record-db", action="store_true", help="Record ModelVersion row in DB.")
    args = parser.parse_args()

    if not os.path.exists(args.dataset):
        os.makedirs(RAW_DIR, exist_ok=True)
        os.makedirs(CLEAN_DIR, exist_ok=True)
        raw_path = os.path.join(RAW_DIR, "synthetic_veriqo_reviews.csv")
        raw_df = generate_synthetic_pipeline_dataset(raw_path)
        clean_df, audit = inspect_and_clean_dataset(
            raw_df,
            source_name="Veriqo Synthetic Pipeline Dataset",
            license_name="Synthetic Pipeline Test Data (Not Real Customer Reviews)",
            is_synthetic=True,
        )
        clean_df.to_csv(args.dataset, index=False, encoding="utf-8")
    else:
        clean_df = load_raw_dataset(args.dataset)
        audit = {"source_name": args.dataset, "clean_rows": len(clean_df)}

    bundle = train_and_evaluate(
        clean_df,
        artifact_path=args.artifact,
        version_tag=args.version_tag,
        dataset_provenance=audit,
    )

    lr_test = bundle["metrics"]["logistic_regression_test"]
    nb_test = bundle["metrics"]["multinomial_nb_baseline_test"]
    print(f"Saved model bundle: {args.artifact} (version={bundle['version']})")
    print(f"Split strategy: {bundle['split_strategy']} | sizes={bundle['split_sizes']}")
    print(
        f"LogisticRegression Test -> Accuracy={lr_test['accuracy']}, "
        f"Macro-Precision={lr_test['precision_macro']}, "
        f"Macro-Recall={lr_test['recall_macro']}, "
        f"Macro-F1={lr_test['macro_f1']}"
    )
    print(
        f"MultinomialNB Baseline  -> Accuracy={nb_test['accuracy']}, "
        f"Macro-F1={nb_test['macro_f1']}"
    )

    if args.record_db:
        app = create_app()
        with app.app_context():
            ModelVersion.query.update({"is_active": False})
            mv = ModelVersion(
                version_tag=bundle["version"],
                algorithm=bundle["algorithm"],
                vectorizer_params=bundle["vectorizer_params"],
                metrics_json=bundle["metrics"],
                artifact_path=args.artifact,
                is_active=True,
            )
            db.session.add(mv)
            db.session.commit()
            print(f"Recorded active ModelVersion '{mv.version_tag}' in database.")


if __name__ == "__main__":
    main()
