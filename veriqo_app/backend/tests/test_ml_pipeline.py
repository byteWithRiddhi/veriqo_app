from app.ml.aspect_extraction import DictionaryClauseAspectExtractor
from app.ml.dataset_ingestion import inspect_and_clean_dataset
from app.ml.inference import SentimentInferenceEngine
from app.ml.preprocessing import clean_review_text
from app.ml.sentiment_model import DEFAULT_ARTIFACT_PATH, train_and_evaluate
from app.scripts.prepare_dataset import generate_synthetic_pipeline_dataset


def test_preprocessing_preserves_negations_and_strips_html_urls():
    raw = "<p>Screen is NOT smooth! Check https://example.com/item &amp; won't buy.</p>"
    cleaned = clean_review_text(raw)
    assert "<p>" not in cleaned
    assert "https" not in cleaned
    assert "not" in cleaned
    assert "will not" in cleaned


def test_dataset_audit_and_deduplication(tmp_path):
    csv_path = tmp_path / "raw.csv"
    df = generate_synthetic_pipeline_dataset(str(csv_path))
    # Inject a duplicate and a missing text row
    dup_df = df.iloc[:2].copy()
    bad_row = df.iloc[:1].copy()
    bad_row["review_text"] = None
    import pandas as pd

    combined = pd.concat([df, dup_df, bad_row], ignore_index=True)
    clean_df, audit = inspect_and_clean_dataset(
        combined,
        source_name="UnitTestSource",
        license_name="MIT",
        is_synthetic=True,
    )
    assert audit["missing_review_text_rows"] == 1
    assert audit["duplicates_removed"] >= 2
    assert audit["clean_rows"] == len(clean_df)


def test_ml_training_evaluation_and_clause_absa(tmp_path):
    csv_path = tmp_path / "synth.csv"
    raw_df = generate_synthetic_pipeline_dataset(str(csv_path))
    clean_df, _ = inspect_and_clean_dataset(
        raw_df,
        source_name="TestSynth",
        license_name="Academic",
        is_synthetic=True,
    )
    artifact = tmp_path / "model.joblib"
    bundle = train_and_evaluate(clean_df, artifact_path=str(artifact), version_tag="test_v1")

    lr_metrics = bundle["metrics"]["logistic_regression_test"]
    nb_metrics = bundle["metrics"]["multinomial_nb_baseline_test"]
    assert lr_metrics["accuracy"] >= 0.70
    assert lr_metrics["macro_f1"] >= 0.65
    assert "confusion_matrix" in lr_metrics
    assert "accuracy" in nb_metrics

    engine = SentimentInferenceEngine(
        artifact_path=str(artifact),
        extractor=DictionaryClauseAspectExtractor(),
    )
    assert engine.is_loaded is True

    # Crucial multi-opinion contrast test:
    # "The sunscreen feels lightweight but leaves a white cast."
    absa = engine.analyze_review(
        "The sunscreen feels lightweight but leaves a white cast.",
        category_slug="skincare",
    )
    by_aspect = {item["aspect_key"]: item for item in absa}
    assert by_aspect["texture"]["sentiment"] == "Positive"
    assert by_aspect["white_cast"]["sentiment"] == "Negative"
