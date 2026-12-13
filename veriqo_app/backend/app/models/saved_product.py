from datetime import datetime, timezone

from app.extensions import db


class SavedProduct(db.Model):
    """User's saved/bookmarked product."""

    __tablename__ = "saved_products"
    __table_args__ = (
        db.UniqueConstraint("user_id", "product_id", name="uq_user_saved_product"),
    )

    id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    user_id = db.Column(
        db.Integer,
        db.ForeignKey("users.user_id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    product_id = db.Column(
        db.String(32),
        db.ForeignKey("products.product_id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    created_at = db.Column(
        db.DateTime,
        nullable=False,
        default=lambda: datetime.now(timezone.utc),
    )

    product = db.relationship("Product")
