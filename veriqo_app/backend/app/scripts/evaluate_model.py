"""Print evaluation metrics and sample aspect-based sentiment predictions
from the saved Joblib model artifact.
"""

import json
import os

from app.ml.inference import SentimentInferenceEngine
from app.ml.sentiment_model import DEFAULT_ARTIFACT_PATH


def main() -> None:
    engine = SentimentInferenceEngine(artifact_path=DEFAULT_ARTIFACT_PATH)
    if not engine.is_loaded:
        print("No trained model artifact found. Run: python -m app.scripts.train_model")
        return

    print(f"Loaded Model Version: {engine.version}")
    print("Evaluation Metrics:")
    print(json.dumps(engine.metrics, indent=2))

    sample_cases = [
        ("skincare", "The sunscreen feels lightweight but leaves a white cast."),
        ("smartphones", "Camera captures crisp daylight photos, however battery drains quickly."),
        ("laptops", "Keyboard is comfortable for coding though thermals get warm under load."),
    ]
    print("\nAspect-Based Sentiment Extraction Samples:")
    for category, text in sample_cases:
        results = engine.analyze_review(text, category)
        print(f"  [{category}] \"{text}\" -> {results}")


if __name__ == "__main__":
    main()
