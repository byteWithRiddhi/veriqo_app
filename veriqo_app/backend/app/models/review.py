from datetime import datetime, timezone

from app.extensions import db


class DatasetSource(db.Model):
    """Provenance and license registry for imported or synthetic review datasets."""

    __tablename__ = "dataset_sources"

    source_id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    source_name = db.Column(db.String(120), nullable=False, unique=True)
    dataset_label = db.Column(db.String(120), nullable=False)
    license_name = db.Column(db.String(120), nullable=False)
    is_synthetic = db.Column(db.Boolean, nullable=False, default=True)
    origin_note = db.Column(db.String(255), nullable=True)
    record_count = db.Column(db.Integer, nullable=False, default=0)
    imported_at = db.Column(
        db.DateTime,
        nullable=False,
        default=lambda: datetime.now(timezone.utc),
    )

    reviews = db.relationship("Review", back_populates="dataset_source", lazy="dynamic")

    def to_dict(self) -> dict:
        return {
            "source_id": self.source_id,
            "source_name": self.source_name,
            "dataset_label": self.dataset_label,
            "license_name": self.license_name,
            "is_synthetic": bool(self.is_synthetic),
            "origin_note": self.origin_note or "",
            "record_count": self.record_count,
            "imported_at": self.imported_at.isoformat() if self.imported_at else None,
        }


class Review(db.Model):
    """Customer or demonstration review record with explicit provenance."""

    __tablename__ = "reviews"

    review_id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    product_id = db.Column(
        db.String(32),
        db.ForeignKey("products.product_id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    source_id = db.Column(
        db.Integer,
        db.ForeignKey("dataset_sources.source_id", ondelete="SET NULL"),
        nullable=True,
        index=True,
    )
    review_text = db.Column(db.Text, nullable=False)
    rating = db.Column(db.Float, nullable=True)
    review_date = db.Column(db.Date, nullable=True)
    source = db.Column(db.String(120), nullable=False, default="Synthetic Demo Sample")
    dataset_label = db.Column(
        db.String(120),
        nullable=False,
        default="Veriqo Synthetic Demo v1",
    )
    is_synthetic = db.Column(db.Boolean, nullable=False, default=True)
    sentiment_label = db.Column(db.String(20), nullable=True)  # Optional ground-truth label

    product = db.relationship("Product", back_populates="reviews")
    dataset_source = db.relationship("DatasetSource", back_populates="reviews")
    aspect_sentiments = db.relationship(
        "ReviewAspectSentiment",
        back_populates="review",
        cascade="all, delete-orphan",
        lazy="selectin",
    )

    def to_dict(self) -> dict:
        return {
            "review_id": self.review_id,
            "product_id": self.product_id,
            "review_text": self.review_text,
            "rating": self.rating,
            "review_date": self.review_date.isoformat() if self.review_date else None,
            "source": self.source,
            "dataset_label": self.dataset_label,
            "is_synthetic": bool(self.is_synthetic),
            "sentiment_label": self.sentiment_label,
            "aspects": [
                {
                    "aspect_key": ras.aspect.aspect_key if ras.aspect else None,
                    "aspect_name": ras.aspect.aspect_name if ras.aspect else None,
                    "sentiment": ras.sentiment,
                    "confidence": round(float(ras.confidence), 4),
                    "clause_text": ras.clause_text,
                }
                for ras in self.aspect_sentiments
            ],
        }


class ModelVersion(db.Model):
    """Tracks trained ML sentiment model metadata and evaluation metrics."""

    __tablename__ = "model_versions"

    version_id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    version_tag = db.Column(db.String(64), nullable=False, unique=True)
    algorithm = db.Column(db.String(80), nullable=False)
    vectorizer_params = db.Column(db.JSON, nullable=True)
    metrics_json = db.Column(db.JSON, nullable=True)
    artifact_path = db.Column(db.String(255), nullable=False)
    trained_at = db.Column(
        db.DateTime,
        nullable=False,
        default=lambda: datetime.now(timezone.utc),
    )
    is_active = db.Column(db.Boolean, nullable=False, default=True)

    def to_dict(self) -> dict:
        return {
            "version_tag": self.version_tag,
            "algorithm": self.algorithm,
            "vectorizer_params": self.vectorizer_params or {},
            "metrics": self.metrics_json or {},
            "trained_at": self.trained_at.isoformat() if self.trained_at else None,
            "is_active": bool(self.is_active),
        }
