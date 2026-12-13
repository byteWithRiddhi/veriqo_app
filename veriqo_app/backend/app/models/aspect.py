from app.extensions import db


class Aspect(db.Model):
    """Category-specific review aspect definition."""

    __tablename__ = "aspects"
    __table_args__ = (
        db.UniqueConstraint("category_id", "aspect_key", name="uq_category_aspect_key"),
    )

    aspect_id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    category_id = db.Column(
        db.Integer,
        db.ForeignKey("categories.category_id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    aspect_key = db.Column(db.String(60), nullable=False)
    aspect_name = db.Column(db.String(80), nullable=False)
    default_weight = db.Column(db.Float, nullable=False, default=10.0)
    keywords_json = db.Column(db.JSON, nullable=True)
    is_optional_subtype = db.Column(db.Boolean, nullable=False, default=False)

    category = db.relationship("Category", back_populates="aspects")

    def to_dict(self) -> dict:
        return {
            "aspect_id": self.aspect_id,
            "category_id": self.category_id,
            "aspect_key": self.aspect_key,
            "aspect_name": self.aspect_name,
            "default_weight": float(self.default_weight),
            "is_optional_subtype": bool(self.is_optional_subtype),
        }


class ProductAspect(db.Model):
    """Enables specific aspects per product (e.g., white_cast only on sunscreens)."""

    __tablename__ = "product_aspects"
    __table_args__ = (
        db.UniqueConstraint("product_id", "aspect_id", name="uq_product_aspect"),
    )

    id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    product_id = db.Column(
        db.String(32),
        db.ForeignKey("products.product_id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    aspect_id = db.Column(
        db.Integer,
        db.ForeignKey("aspects.aspect_id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    is_enabled = db.Column(db.Boolean, nullable=False, default=True)


class ReviewAspectSentiment(db.Model):
    """Aspect-level sentiment extracted from an individual review."""

    __tablename__ = "review_aspect_sentiments"
    __table_args__ = (
        db.UniqueConstraint("review_id", "aspect_id", name="uq_review_aspect"),
        db.Index("ix_aspect_sentiment", "aspect_id", "sentiment"),
    )

    id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    review_id = db.Column(
        db.Integer,
        db.ForeignKey("reviews.review_id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    aspect_id = db.Column(
        db.Integer,
        db.ForeignKey("aspects.aspect_id", ondelete="CASCADE"),
        nullable=False,
    )
    sentiment = db.Column(db.String(20), nullable=False)  # Positive | Neutral | Negative
    confidence = db.Column(db.Float, nullable=False, default=0.0)
    clause_text = db.Column(db.String(500), nullable=True)
    model_version = db.Column(db.String(64), nullable=False, default="rule_seed_v1")

    review = db.relationship("Review", back_populates="aspect_sentiments")
    aspect = db.relationship("Aspect")
