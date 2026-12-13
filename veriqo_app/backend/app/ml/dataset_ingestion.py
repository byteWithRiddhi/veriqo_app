import os
from typing import Any, Dict, Tuple

import pandas as pd

from app.ml.preprocessing import clean_review_text

LABEL_MAP = {
    "pos": "Positive",
    "positive": "Positive",
    "1": "Positive",
    "2": "Positive",
    "neu": "Neutral",
    "neutral": "Neutral",
    "neg": "Negative",
    "negative": "Negative",
    "0": "Negative",
    "-1": "Negative",
}


def normalize_sentiment_label(raw_label: Any, rating: Any = None) -> str | None:
    """Normalize string sentiment labels or derive from 1-5 rating when absent."""
    if raw_label is not None and not (isinstance(raw_label, float) and pd.isna(raw_label)):
        key = str(raw_label).strip().lower()
        if key in LABEL_MAP:
            return LABEL_MAP[key]

    if rating is not None and not (isinstance(rating, float) and pd.isna(rating)):
        try:
            r = float(rating)
            if r >= 4.0:
                return "Positive"
            if r <= 2.0:
                return "Negative"
            return "Neutral"
        except (TypeError, ValueError):
            return None
    return None


def load_raw_dataset(file_path: str) -> pd.DataFrame:
    """Load CSV or Excel dataset without modifying the raw source file."""
    ext = os.path.splitext(file_path)[1].lower()
    if ext == ".csv":
        return pd.read_csv(file_path)
    if ext in (".xlsx", ".xls"):
        return pd.read_excel(file_path)
    raise ValueError(f"Unsupported dataset file format: {ext}")


def inspect_and_clean_dataset(
    raw_df: pd.DataFrame,
    source_name: str,
    license_name: str,
    is_synthetic: bool = False,
) -> Tuple[pd.DataFrame, Dict[str, Any]]:
    """Inspect data quality (missing values, duplicates, class imbalance)
    and return a cleaned DataFrame separately from raw data.
    """
    if "review_text" not in raw_df.columns:
        raise ValueError("Dataset must contain a 'review_text' column.")

    df = raw_df.copy()
    initial_rows = int(len(df))
    missing_text = int(df["review_text"].isna().sum())

    df["review_text"] = df["review_text"].astype(str).str.strip()
    df = df[df["review_text"].ne("") & df["review_text"].ne("nan")].copy()

    rating_series = df["rating"] if "rating" in df.columns else pd.Series([None] * len(df), index=df.index)
    label_series = (
        df["sentiment_label"]
        if "sentiment_label" in df.columns
        else pd.Series([None] * len(df), index=df.index)
    )

    df["sentiment_label"] = [
        normalize_sentiment_label(lbl, rat)
        for lbl, rat in zip(label_series, rating_series)
    ]
    missing_labels = int(df["sentiment_label"].isna().sum())
    df = df[df["sentiment_label"].notna()].copy()

    df["cleaned_text"] = df["review_text"].map(clean_review_text)
    df = df[df["cleaned_text"].ne("")].copy()

    before_dedup = int(len(df))
    dedup_subset = ["cleaned_text", "product_id"] if "product_id" in df.columns else ["cleaned_text"]
    df = df.drop_duplicates(subset=dedup_subset).reset_index(drop=True)
    duplicates_removed = before_dedup - int(len(df))

    label_counts = df["sentiment_label"].value_counts().to_dict()
    total_clean = int(len(df))
    min_count = min(label_counts.values()) if label_counts else 0
    max_count = max(label_counts.values()) if label_counts else 0
    imbalance_ratio = round(max_count / min_count, 2) if min_count > 0 else None

    audit_report = {
        "source_name": source_name,
        "license_name": license_name,
        "is_synthetic": bool(is_synthetic),
        "initial_rows": initial_rows,
        "missing_review_text_rows": missing_text,
        "missing_or_unmapped_label_rows": missing_labels,
        "duplicates_removed": duplicates_removed,
        "clean_rows": total_clean,
        "label_distribution": {str(k): int(v) for k, v in label_counts.items()},
        "imbalance_ratio_max_to_min": imbalance_ratio,
    }
    return df, audit_report
