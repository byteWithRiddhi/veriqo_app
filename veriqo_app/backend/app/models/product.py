from datetime import datetime, timezone

from app.extensions import db


class Product(db.Model):
    """Core multi-category product entity."""

    __tablename__ = "products"

    product_id = db.Column(db.String(32), primary_key=True)
    category_id = db.Column(
        db.Integer,
        db.ForeignKey("categories.category_id", ondelete="RESTRICT"),
        nullable=False,
        index=True,
    )
    sub_type = db.Column(db.String(50), nullable=True, index=True)
    name = db.Column(db.String(180), nullable=False, index=True)
    brand = db.Column(db.String(80), nullable=False, index=True)
    description = db.Column(db.Text, nullable=False)
    price = db.Column(db.Integer, nullable=False, index=True)
    specifications = db.Column(db.JSON, nullable=False, default=dict)
    image_url = db.Column(db.String(255), nullable=False)
    image_gallery = db.Column(db.JSON, nullable=True)
    strengths_json = db.Column(db.JSON, nullable=True)
    weaknesses_json = db.Column(db.JSON, nullable=True)
    demo_rating = db.Column(db.Float, nullable=False, default=0.0)
    review_coverage = db.Column(db.Float, nullable=False, default=0.0)
    is_featured = db.Column(db.Boolean, nullable=False, default=False)
    is_trending = db.Column(db.Boolean, nullable=False, default=False)
    data_source_label = db.Column(
        db.String(120),
        nullable=False,
        default="Synthetic Demo Dataset",
    )
    is_demonstration_data = db.Column(db.Boolean, nullable=False, default=True)
    created_at = db.Column(
        db.DateTime,
        nullable=False,
        default=lambda: datetime.now(timezone.utc),
    )

    category = db.relationship("Category", back_populates="products")
    spec_rows = db.relationship(
        "ProductSpecification",
        back_populates="product",
        cascade="all, delete-orphan",
        lazy="selectin",
    )
    reviews = db.relationship(
        "Review",
        back_populates="product",
        cascade="all, delete-orphan",
        lazy="dynamic",
    )
    analysis = db.relationship(
        "ProductAnalysis",
        back_populates="product",
        uselist=False,
        cascade="all, delete-orphan",
    )

    def to_dict(self, include_analysis: bool = True) -> dict:
        cat_slug = self.category.slug if self.category else ""
        analysis_obj = self.analysis
        aspect_sentiments = []
        review_count = 0
        coverage = float(self.review_coverage)

        if analysis_obj is not None:
            aspect_sentiments = analysis_obj.aspect_summary_json or []
            review_count = int(analysis_obj.total_reviews)
            coverage = float(analysis_obj.review_coverage)

        data = {
            "id": self.product_id,
            "product_id": self.product_id,
            "category": cat_slug,
            "sub_type": self.sub_type,
            "name": self.name,
            "brand": self.brand,
            "description": self.description,
            "price": int(self.price),
            "rating": float(self.demo_rating),
            "reviewCount": review_count,
            "reviewCoverage": coverage,
            "image": self.image_url,
            "imageGallery": self.image_gallery or [self.image_url],
            "specifications": self.specifications or {},
            "strengths": self.strengths_json or [],
            "weaknesses": self.weaknesses_json or [],
            "isFeatured": bool(self.is_featured),
            "isTrending": bool(self.is_trending),
            "dataSourceLabel": self.data_source_label,
            "isDemonstrationData": bool(self.is_demonstration_data),
        }
        if include_analysis:
            data["aspectSentiments"] = aspect_sentiments
        return data


class ProductSpecification(db.Model):
    """Normalized key-value product specifications with verification metadata."""

    __tablename__ = "product_specifications"
    __table_args__ = (
        db.UniqueConstraint("product_id", "spec_key", name="uq_product_spec_key"),
    )

    spec_id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    product_id = db.Column(
        db.String(32),
        db.ForeignKey("products.product_id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    spec_key = db.Column(db.String(80), nullable=False)
    spec_value = db.Column(db.String(500), nullable=False)
    is_verified = db.Column(db.Boolean, nullable=False, default=False)
    source_note = db.Column(db.String(160), nullable=True)

    product = db.relationship("Product", back_populates="spec_rows")


class ProductAnalysis(db.Model):
    """Cached product-level aspect sentiment summary with version invalidation."""

    __tablename__ = "product_analysis"

    analysis_id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    product_id = db.Column(
        db.String(32),
        db.ForeignKey("products.product_id", ondelete="CASCADE"),
        nullable=False,
        unique=True,
        index=True,
    )
    positive_count = db.Column(db.Integer, nullable=False, default=0)
    neutral_count = db.Column(db.Integer, nullable=False, default=0)
    negative_count = db.Column(db.Integer, nullable=False, default=0)
    total_reviews = db.Column(db.Integer, nullable=False, default=0)
    review_coverage = db.Column(db.Float, nullable=False, default=0.0)
    aspect_summary_json = db.Column(db.JSON, nullable=False, default=list)
    analysis_version = db.Column(db.String(64), nullable=False, default="v1")
    updated_at = db.Column(
        db.DateTime,
        nullable=False,
        default=lambda: datetime.now(timezone.utc),
        onupdate=lambda: datetime.now(timezone.utc),
    )

    product = db.relationship("Product", back_populates="analysis")
