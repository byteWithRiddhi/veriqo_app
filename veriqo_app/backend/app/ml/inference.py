import os
from typing import Any, Dict, List, Optional, Sequence, Tuple

import joblib
import numpy as np

from app.ml.aspect_extraction import DictionaryClauseAspectExtractor
from app.ml.sentiment_model import DEFAULT_ARTIFACT_PATH


class SentimentInferenceEngine:
    """Singleton inference wrapper loading the trained Joblib pipeline once at startup."""

    def __init__(
        self,
        artifact_path: str = DEFAULT_ARTIFACT_PATH,
        extractor: Optional[DictionaryClauseAspectExtractor] = None,
    ) -> None:
        self.artifact_path = artifact_path
        self.extractor = extractor or DictionaryClauseAspectExtractor()
        self.bundle: Optional[Dict[str, Any]] = None
        self.load()

    def load(self) -> bool:
        if os.path.exists(self.artifact_path):
            self.bundle = joblib.load(self.artifact_path)
            return True
        self.bundle = None
        return False

    @property
    def is_loaded(self) -> bool:
        return self.bundle is not None and "pipeline" in self.bundle

    @property
    def version(self) -> str:
        if self.bundle:
            return str(self.bundle.get("version", "unknown"))
        return "unloaded"

    @property
    def metrics(self) -> Dict[str, Any]:
        if self.bundle:
            return dict(self.bundle.get("metrics", {}))
        return {}

    def predict_text(self, text: str) -> Tuple[str, float]:
        """Predict sentiment label and confidence score for a single sentence/clause."""
        if not self.is_loaded:
            raise RuntimeError(
                "Sentiment ML model artifact is not loaded. Run train_model.py first."
            )
        pipeline = self.bundle["pipeline"]
        probs = pipeline.predict_proba([text])[0]
        classes = list(pipeline.classes_)
        best_idx = int(np.argmax(probs))
        return str(classes[best_idx]), round(float(probs[best_idx]), 4)

    def analyze_review(
        self,
        review_text: str,
        category_slug: str,
        enabled_aspects: Optional[Sequence[str]] = None,
    ) -> List[Dict[str, Any]]:
        """Extract category-specific aspect clauses and score each independently."""
        pairs = self.extractor.extract_clauses(
            review_text=review_text,
            category_slug=category_slug,
            enabled_aspects=enabled_aspects,
        )
        results: List[Dict[str, Any]] = []
        # Deduplicate per aspect inside a single review by keeping highest-confidence clause
        best_by_aspect: Dict[str, Dict[str, Any]] = {}
        for aspect_key, clause in pairs:
            sentiment, confidence = self.predict_text(clause)
            existing = best_by_aspect.get(aspect_key)
            if existing is None or confidence > existing["confidence"]:
                best_by_aspect[aspect_key] = {
                    "aspect_key": aspect_key,
                    "sentiment": sentiment,
                    "confidence": confidence,
                    "clause_text": clause[:480],
                    "model_version": self.version,
                }
        results.extend(best_by_aspect.values())
        return results
