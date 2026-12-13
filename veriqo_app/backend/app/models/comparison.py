from datetime import datetime, timezone

from app.extensions import db


class ComparisonHistory(db.Model):
    """Persisted comparison session for a specific user."""

    __tablename__ = "comparison_history"

    comparison_id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    user_id = db.Column(
        db.Integer,
        db.ForeignKey("users.user_id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    category_id = db.Column(
        db.Integer,
        db.ForeignKey("categories.category_id", ondelete="RESTRICT"),
        nullable=False,
    )
    products = db.Column(db.JSON, nullable=False)  # Ordered list of product_ids
    created_at = db.Column(
        db.DateTime,
        nullable=False,
        default=lambda: datetime.now(timezone.utc),
    )

    category = db.relationship("Category")

    def to_dict(self) -> dict:
        return {
            "id": str(self.comparison_id),
            "comparison_id": self.comparison_id,
            "category": self.category.slug if self.category else "",
            "productIds": self.products or [],
            "savedAtIso": self.created_at.isoformat() if self.created_at else "",
        }
