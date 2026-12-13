from datetime import datetime, timezone

from app.extensions import db


class Category(db.Model):
    """Configurable product category supporting multi-domain expansion."""

    __tablename__ = "categories"

    category_id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    slug = db.Column(db.String(40), nullable=False, unique=True, index=True)
    category_name = db.Column(db.String(80), nullable=False, unique=True)
    short_label = db.Column(db.String(40), nullable=False)
    image_folder = db.Column(db.String(60), nullable=False, default="products")
    description = db.Column(db.String(255), nullable=True)
    extra_attributes_json = db.Column(db.JSON, nullable=True)
    created_at = db.Column(
        db.DateTime,
        nullable=False,
        default=lambda: datetime.now(timezone.utc),
    )

    aspects = db.relationship(
        "Aspect",
        back_populates="category",
        cascade="all, delete-orphan",
        lazy="selectin",
    )
    products = db.relationship(
        "Product",
        back_populates="category",
        lazy="dynamic",
    )

    def to_dict(self, include_aspects: bool = True) -> dict:
        data = {
            "category_id": self.category_id,
            "slug": self.slug,
            "category_name": self.category_name,
            "short_label": self.short_label,
            "image_folder": self.image_folder,
            "description": self.description or "",
            "extra_attributes": self.extra_attributes_json or [],
        }
        if include_aspects:
            data["aspects"] = [
                a.to_dict()
                for a in sorted(self.aspects, key=lambda x: x.aspect_id)
            ]
        return data
