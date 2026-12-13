import json
import os
from datetime import datetime, timezone
from typing import Any, Dict, Optional, Tuple

import joblib
import numpy as np
import pandas as pd
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import (
    accuracy_score,
    classification_report,
    confusion_matrix,
    f1_score,
    precision_score,
    recall_score,
)
from sklearn.model_selection import GroupShuffleSplit, StratifiedShuffleSplit
from sklearn.naive_bayes import MultinomialNB
from sklearn.pipeline import Pipeline

from app.ml.preprocessing import BASIC_ENGLISH_STOPWORDS, clean_review_text

SENTIMENT_LABELS = ("Negative", "Neutral", "Positive")
DEFAULT_ARTIFACT_PATH = os.path.abspath(
    os.path.join(
        os.path.dirname(__file__),
        "artifacts",
        "veriqo_sentiment_pipeline.joblib",
    )
)


def build_tfidf_vectorizer(
    max_features: int = 8000,
    min_df: int = 1,
    max_df: float = 0.95,
    ngram_range: Tuple[int, int] = (1, 2),
) -> TfidfVectorizer:
    """Build TF-IDF vectorizer using unigrams + bigrams and negation-safe stopwords."""
    return TfidfVectorizer(
        preprocessor=clean_review_text,
        ngram_range=ngram_range,
        min_df=min_df,
        max_df=max_df,
        max_features=max_features,
        sublinear_tf=True,
        stop_words=list(BASIC_ENGLISH_STOPWORDS),
    )


def build_logreg_pipeline(**vec_kwargs: Any) -> Pipeline:
    return Pipeline(
        [
            ("tfidf", build_tfidf_vectorizer(**vec_kwargs)),
            (
                "clf",
                LogisticRegression(
                    C=1.8,
                    max_iter=1200,
                    class_weight="balanced",
                    random_state=42,
                ),
            ),
        ]
    )


def build_nb_baseline_pipeline(**vec_kwargs: Any) -> Pipeline:
    return Pipeline(
        [
            ("tfidf", build_tfidf_vectorizer(**vec_kwargs)),
            ("clf", MultinomialNB(alpha=0.5)),
        ]
    )


def _evaluate_predictions(y_true, y_pred) -> Dict[str, Any]:
    labels = list(SENTIMENT_LABELS)
    return {
        "accuracy": round(float(accuracy_score(y_true, y_pred)), 4),
        "precision_macro": round(
            float(precision_score(y_true, y_pred, average="macro", zero_division=0)),
            4,
        ),
        "recall_macro": round(
            float(recall_score(y_true, y_pred, average="macro", zero_division=0)),
            4,
        ),
        "macro_f1": round(
            float(f1_score(y_true, y_pred, average="macro", zero_division=0)),
            4,
        ),
        "confusion_matrix_labels": labels,
        "confusion_matrix": confusion_matrix(y_true, y_pred, labels=labels).tolist(),
        "classification_report": classification_report(
            y_true, y_pred, labels=labels, output_dict=True, zero_division=0
        ),
    }


def split_dataset(
    df: pd.DataFrame,
    text_col: str = "review_text",
    label_col: str = "sentiment_label",
    group_col: Optional[str] = "product_id",
    test_size: float = 0.2,
    val_size: float = 0.1,
) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame, str]:
    """Split dataset using product/source grouping when feasible to minimize leakage,
    falling back to stratified splitting if groups are insufficient for all classes.
    """
    n_rows = len(df)
    if n_rows < 15:
        raise ValueError("Dataset must contain at least 15 rows to train and evaluate.")

    if group_col and group_col in df.columns and df[group_col].nunique() >= 5:
        gss = GroupShuffleSplit(n_splits=1, test_size=test_size, random_state=42)
        train_val_idx, test_idx = next(gss.split(df, df[label_col], df[group_col]))
        train_val_df = df.iloc[train_val_idx].reset_index(drop=True)
        test_df = df.iloc[test_idx].reset_index(drop=True)

        if set(test_df[label_col].unique()) == set(df[label_col].unique()):
            val_rel = val_size / (1.0 - test_size)
            if train_val_df[group_col].nunique() >= 4:
                gss_val = GroupShuffleSplit(
                    n_splits=1, test_size=val_rel, random_state=42
                )
                tr_idx, val_idx = next(
                    gss_val.split(
                        train_val_df,
                        train_val_df[label_col],
                        train_val_df[group_col],
                    )
                )
                return (
                    train_val_df.iloc[tr_idx].reset_index(drop=True),
                    train_val_df.iloc[val_idx].reset_index(drop=True),
                    test_df,
                    f"grouped_by_{group_col}",
                )

    sss_test = StratifiedShuffleSplit(n_splits=1, test_size=test_size, random_state=42)
    train_val_idx, test_idx = next(sss_test.split(df[text_col], df[label_col]))
    train_val_df = df.iloc[train_val_idx].reset_index(drop=True)
    test_df = df.iloc[test_idx].reset_index(drop=True)

    val_rel = min(0.25, val_size / (1.0 - test_size))
    sss_val = StratifiedShuffleSplit(n_splits=1, test_size=val_rel, random_state=42)
    tr_idx, val_idx = next(
        sss_val.split(train_val_df[text_col], train_val_df[label_col])
    )
    return (
        train_val_df.iloc[tr_idx].reset_index(drop=True),
        train_val_df.iloc[val_idx].reset_index(drop=True),
        test_df,
        "stratified_random",
    )


def train_and_evaluate(
    df: pd.DataFrame,
    artifact_path: str = DEFAULT_ARTIFACT_PATH,
    version_tag: Optional[str] = None,
    group_col: Optional[str] = "product_id",
    dataset_provenance: Optional[Dict[str, Any]] = None,
) -> Dict[str, Any]:
    """Train Logistic Regression + MultinomialNB baseline, evaluate, and save Joblib bundle."""
    train_df, val_df, test_df, split_strategy = split_dataset(df, group_col=group_col)

    vec_params = {
        "max_features": 8000,
        "min_df": 1,
        "max_df": 0.95,
        "ngram_range": (1, 2),
    }

    logreg_pipe = build_logreg_pipeline(**vec_params)
    nb_pipe = build_nb_baseline_pipeline(**vec_params)

    logreg_pipe.fit(train_df["review_text"], train_df["sentiment_label"])
    nb_pipe.fit(train_df["review_text"], train_df["sentiment_label"])

    logreg_val_pred = logreg_pipe.predict(val_df["review_text"])
    logreg_test_pred = logreg_pipe.predict(test_df["review_text"])
    nb_test_pred = nb_pipe.predict(test_df["review_text"])

    logreg_val_metrics = _evaluate_predictions(val_df["sentiment_label"], logreg_val_pred)
    logreg_test_metrics = _evaluate_predictions(test_df["sentiment_label"], logreg_test_pred)
    nb_test_metrics = _evaluate_predictions(test_df["sentiment_label"], nb_test_pred)

    ver = version_tag or f"tfidf_logreg_{datetime.now(timezone.utc).strftime('%Y%m%d_%H%M%S')}"
    bundle = {
        "version": ver,
        "algorithm": "TF-IDF (1,2-gram) + LogisticRegression",
        "baseline_algorithm": "TF-IDF (1,2-gram) + MultinomialNB",
        "pipeline": logreg_pipe,
        "baseline_pipeline": nb_pipe,
        "classes": list(logreg_pipe.classes_),
        "vectorizer_params": {
            **vec_params,
            "ngram_range": list(vec_params["ngram_range"]),
        },
        "split_strategy": split_strategy,
        "split_sizes": {
            "train": int(len(train_df)),
            "validation": int(len(val_df)),
            "test": int(len(test_df)),
        },
        "metrics": {
            "logistic_regression_validation": logreg_val_metrics,
            "logistic_regression_test": logreg_test_metrics,
            "multinomial_nb_baseline_test": nb_test_metrics,
        },
        "dataset_provenance": dataset_provenance or {},
        "trained_at": datetime.now(timezone.utc).isoformat(),
    }

    os.makedirs(os.path.dirname(artifact_path), exist_ok=True)
    joblib.dump(bundle, artifact_path)

    meta_path = os.path.splitext(artifact_path)[0] + "_metrics.json"
    with open(meta_path, "w", encoding="utf-8") as f:
        json.dump(
            {k: v for k, v in bundle.items() if k not in ("pipeline", "baseline_pipeline")},
            f,
            indent=2,
        )

    return bundle
