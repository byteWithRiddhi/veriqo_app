from app.extensions import db


class UserPreference(db.Model):
    """User-configured aspect importance weight per category."""

    __tablename__ = "user_preferences"
    __table_args__ = (
        db.UniqueConstraint(
            "user_id",
            "category_id",
            "aspect_id",
            name="uq_user_category_aspect",
        ),
    )

    preference_id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    user_id = db.Column(
        db.Integer,
        db.ForeignKey("users.user_id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    category_id = db.Column(
        db.Integer,
        db.ForeignKey("categories.category_id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    aspect_id = db.Column(
        db.Integer,
        db.ForeignKey("aspects.aspect_id", ondelete="CASCADE"),
        nullable=False,
    )
    weight = db.Column(db.Float, nullable=False, default=10.0)

    aspect = db.relationship("Aspect")
    category = db.relationship("Category")
