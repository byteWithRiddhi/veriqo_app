# Veriqo — Multi-Category AI Product Intelligence & Decision Support System

**Tagline:** *"See beyond the stars. Shop with intelligence."*

---

## 1. System Overview
Veriqo is a full-stack Flutter + Python Flask + MySQL + Scikit-learn academic research platform for Aspect-Based Sentiment Analysis (ABSA) and preference-aligned shopping decision support across **5 initial categories** (**35 products**):
- **Smartphones** (`sp_01`–`sp_05`): 7 canonical aspects (`camera`, `battery`, `display`, `performance`, `design`, `build_quality`, `price`)
- **Wireless Headphones** (`hp_01`–`hp_05`): 7 canonical aspects (`sound_quality`, `comfort`, `battery`, `connectivity`, `noise_cancellation`, `build_quality`, `price`)
- **Smartwatches** (`sw_01`–`sw_05`): 7 canonical aspects (`display`, `battery`, `fitness_tracking`, `comfort`, `connectivity`, `build_quality`, `price`)
- **Laptops** (`lp_01`–`lp_05`): 7 canonical aspects preserved (`performance`, `display`, `battery`, `keyboard_trackpad`, `thermals`, `build_quality`, `price`) + `portability` search/spec attribute
- **Skincare & Beauty** (`sk_01`–`sk_15`): 11 core aspects + 4 sunscreen-specific optional aspects (`white_cast`, `greasiness`, `sun_protection_experience`, `eye_irritation_experience`), configurable per product subtype (`sunscreen`, `serum`, `moisturizer`, `cleanser`).

> **Academic & Skincare Safeguard Notice:** Customer-reported skincare experiences reflect formulation feel and wearability (demonstration data or imported user reviews). Veriqo never diagnoses skin conditions or makes medical claims.

---

## 2. Adding Product Images Without Editing Code
Drop `.png`, `.webp`, or `.jpg` files into:
- `assets/images/products/smartphones/` (e.g. `sp_01.png` or `iphone_15.png`)
- `assets/images/products/audio/` (e.g. `hp_01.png` or `sony_wh1000xm5.png`)
- `assets/images/products/watches/` (e.g. `sw_01.png`)
- `assets/images/products/laptops/` (e.g. `lp_01.png`)
- `assets/images/products/skincare/` (e.g. `sk_01.png` .. `sk_15.png`)

If a product image is absent, `ProductImageBox` automatically displays the category placeholder from `assets/images/placeholders/<category>.png`.

---

## 3. ML Pipeline Summary (`veriqo_tfidf_logreg_v1`)
- **Preprocessing**: HTML/URL removal, lowercasing, contraction expansion (`doesn't` -> `does not`), negation preservation (`no`, `not`, `never`, `without`).
- **Vectorization**: `TfidfVectorizer(ngram_range=(1, 2), min_df=1, max_df=0.95, max_features=8000, sublinear_tf=True)`.
- **Classifier**: `LogisticRegression(C=1.8, class_weight="balanced")` compared against `MultinomialNB(alpha=0.5)` baseline using `GroupShuffleSplit` (`product_id`) to reduce leakage.
- **Measured Pipeline Evaluation (Synthetic Pipeline Dataset, 332 rows, 64 held-out test rows)**:
  - **Logistic Regression Test**: Accuracy `0.9062`, Macro-Precision `0.9167`, Macro-Recall `0.9238`, Macro-F1 `0.9161`
  - **Multinomial Naive Bayes Baseline Test**: Accuracy `0.8750`, Macro-F1 `0.8887`
- **ABSA Contrast Validation**: `"The sunscreen feels lightweight but leaves a white cast."` -> `texture: Positive`, `white_cast: Negative`.

*(Note: Synthetic pipeline data is clearly labelled as non-customer pipeline validation data. Use `backend/app/scripts/import_reviews.py` to import authorized CSV/Excel customer review datasets.)*

---

## 4. Quick Commands (Windows CMD)
See [backend/README.md](backend/README.md) for full XAMPP MySQL, Flask-Migrate, seeding, Postman, and physical Android phone testing commands.

**Flutter Verification:**
```cmd
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```
