import re
from typing import Any, Dict, List, Optional, Tuple

from app.ml.aspect_extraction import CATEGORY_REGISTRY
from app.models.category import Category
from app.models.product import Product
from app.models.saved_product import SavedProduct
from app.services.comparison_service import compare_products
from app.services.preference_service import get_user_preferences
from app.services.recommendation_service import compute_preference_alignment

CATEGORY_KEYWORDS = {
    "smartphones": ("phone", "phones", "smartphone", "smartphones", "mobile", "iphone", "galaxy", "pixel", "oneplus", "xiaomi"),
    "headphones": ("headphone", "headphones", "earphone", "audio", "sony", "bose", "jbl", "sennheiser", "anc", "travelling", "travel"),
    "smartwatches": ("watch", "watches", "smartwatch", "smartwatches", "fitness band", "amazfit", "fastrack"),
    "laptops": ("laptop", "laptops", "notebook", "programming", "coding", "dell", "hp", "asus", "lenovo", "acer"),
    "skincare": (
        "skincare",
        "skin",
        "sunscreen",
        "sunscreens",
        "serum",
        "serums",
        "moisturizer",
        "moisturizers",
        "cleanser",
        "face wash",
        "derma co",
        "dot & key",
        "dot and key",
        "foxtale",
        "aqualogica",
        "minimalist",
        "plum",
        "spf",
        "white cast",
        "niacinamide",
        "salicylic",
        "kojic",
    ),
}

SUBTYPE_KEYWORDS = {
    "sunscreen": ("sunscreen", "sunscreens", "spf", "white cast"),
    "serum": ("serum", "serums", "niacinamide", "kojic", "salicylic", "vitamin c serum"),
    "moisturizer": ("moisturizer", "moisturizers", "moisturiser", "cream", "sorbet", "ceramide"),
    "cleanser": ("face wash", "cleanser", "wash"),
}

ASPECT_HINTS = {
    "camera": ("camera", "photo", "photography", "video", "selfie"),
    "battery": ("battery", "charge", "charging", "endurance", "backup"),
    "display": ("display", "screen", "amoled", "oled", "120hz"),
    "performance": ("performance", "gaming", "programming", "coding", "fast", "speed", "processor"),
    "comfort": ("comfort", "comfortable", "long use", "wear", "travelling", "travel"),
    "noise_cancellation": ("noise cancellation", "anc", "travelling", "travel", "flight"),
    "thermals": ("thermals", "heating", "heat", "cooling"),
    "white_cast": ("white cast", "cast", "chalky"),
    "hydration": ("hydration", "hydrating", "moisture", "dry"),
    "moisturization": ("moisturization", "moisturizing", "barrier"),
    "fragrance": ("fragrance", "scent", "smell", "perfume"),
    "greasiness": ("greasy", "greasiness", "oily", "matte", "dewy"),
    "irritation_experience": ("irritation", "stinging", "sensitive", "redness"),
}


class BaseAssistantResponder:
    """Extensible interface allowing an optional server-side LLM responder later."""

    def answer(self, **kwargs: Any) -> Dict[str, Any]:
        raise NotImplementedError


def _extract_budget_inr(text: str) -> Optional[int]:
    match = re.search(r"(?:under|below|less than|max|budget)\s*[₹rs.\s]*([0-9,]+)", text, re.IGNORECASE)
    if not match:
        return None
    raw = match.group(1).replace(",", "")
    return int(raw) if raw.isdigit() else None


def _detect_category(lower: str, category_hint: Optional[str]) -> Optional[str]:
    if category_hint and category_hint in CATEGORY_REGISTRY:
        return category_hint
    for slug, keywords in CATEGORY_KEYWORDS.items():
        if any(re.search(rf"\b{re.escape(kw)}\b", lower) for kw in keywords):
            return slug
    return None


def _detect_subtype(lower: str) -> Optional[str]:
    for sub, keywords in SUBTYPE_KEYWORDS.items():
        if any(kw in lower for kw in keywords):
            return sub
    return None


def _detect_aspects(lower: str, category_slug: Optional[str]) -> List[str]:
    found: List[str] = []
    if category_slug and category_slug in CATEGORY_REGISTRY:
        for asp in CATEGORY_REGISTRY[category_slug]["aspects"]:
            for kw in asp.keywords:
                if re.search(rf"\b{re.escape(kw)}\b", lower):
                    found.append(asp.key)
                    break

    for key, hints in ASPECT_HINTS.items():
        if key not in found and any(h in lower for h in hints):
            if not category_slug or any(
                a.key == key for a in CATEGORY_REGISTRY.get(category_slug, {}).get("aspects", [])
            ):
                found.append(key)
    return found


def _aspect_entry(product: Product, aspect_key: str) -> Optional[dict]:
    summary = product.analysis.aspect_summary_json if product.analysis else []
    for item in summary:
        if item.get("aspectKey") == aspect_key:
            pos = int(item.get("positiveCount", 0))
            neu = int(item.get("neutralCount", 0))
            neg = int(item.get("negativeCount", 0))
            tot = pos + neu + neg
            return {
                "aspectKey": aspect_key,
                "aspectLabel": item.get("aspectLabel", aspect_key),
                "positive": pos,
                "neutral": neu,
                "negative": neg,
                "total": tot,
                "score": round(100.0 * (pos + 0.5 * neu) / tot, 1) if tot > 0 else None,
            }
    return None


class GroundedRetrievalAssistant(BaseAssistantResponder):
    """Evidence-grounded retrieval shopping assistant across all Veriqo categories."""

    def answer(
        self,
        query: str,
        user_id: Optional[int] = None,
        category_hint: Optional[str] = None,
        product_ids: Optional[List[str]] = None,
    ) -> Dict[str, Any]:
        text = (query or "").strip()
        lower = text.lower()
        if not text:
            return {
                "answer": "Please ask a question about products, specifications, aspect sentiment, comparisons, or your budget.",
                "intent": "empty",
                "detected_category": None,
                "detected_aspects": [],
                "suggested_products": [],
                "evidence_summary": [],
                "missing_evidence_notes": [],
                "provider": "grounded_retrieval_v1",
            }

        cat_slug = _detect_category(lower, category_hint)
        sub_type = _detect_subtype(lower) if cat_slug == "skincare" else None
        detected_aspects = _detect_aspects(lower, cat_slug)
        budget = _extract_budget_inr(lower)

        # 1. Saved products intent
        if any(w in lower for w in ("saved", "wishlist", "bookmark")):
            if user_id is None:
                return {
                    "answer": "Sign in to view your synced saved products, or inspect saved items locally on the Saved tab.",
                    "intent": "saved_products",
                    "detected_category": None,
                    "detected_aspects": [],
                    "suggested_products": [],
                    "evidence_summary": [],
                    "missing_evidence_notes": ["Authenticated user session required to read server saved list."],
                    "provider": "grounded_retrieval_v1",
                }
            saved_rows = SavedProduct.query.filter_by(user_id=user_id).all()
            prods = [r.product for r in saved_rows if r.product is not None]
            if not prods:
                return {
                    "answer": "You do not have any saved products yet. Bookmark any item to save it for comparison.",
                    "intent": "saved_products",
                    "detected_category": None,
                    "detected_aspects": [],
                    "suggested_products": [],
                    "evidence_summary": [],
                    "missing_evidence_notes": [],
                    "provider": "grounded_retrieval_v1",
                }
            lines = [f"• {p.name} (₹{p.price:,})" for p in prods[:5]]
            return {
                "answer": "Here are your saved products:\n" + "\n".join(lines),
                "intent": "saved_products",
                "detected_category": None,
                "detected_aspects": [],
                "suggested_products": [p.to_dict(include_analysis=False) for p in prods[:5]],
                "evidence_summary": [],
                "missing_evidence_notes": [],
                "provider": "grounded_retrieval_v1",
            }

        # 2. Specification-only factual checks (e.g., water resistance / IP rating)
        if any(w in lower for w in ("water resistant", "water resistance", "waterproof", "ipx", "ip68", "ip67")):
            q = Product.query.join(Category)
            if cat_slug:
                q = q.filter(Category.slug == cat_slug)
            all_cands = q.all()
            matched = []
            for p in all_cands:
                spec_str = " ".join(f"{k}: {v}" for k, v in (p.specifications or {}).items())
                if re.search(r"\b(ipx?\d+|ip6[78]|water\s*resistan\w*|5\s*atm)\b", spec_str, re.IGNORECASE):
                    matched.append((p, spec_str))

            if not matched:
                return {
                    "answer": (
                        "Verified technical specifications for water resistance / IP rating are not listed "
                        "for the matching products in the current catalogue. Veriqo does not infer water resistance "
                        "from positive review sentiment."
                    ),
                    "intent": "specification_lookup",
                    "detected_category": cat_slug,
                    "detected_aspects": [],
                    "suggested_products": [],
                    "evidence_summary": [],
                    "missing_evidence_notes": [
                        "Explicit water-resistance / IP rating specification was unavailable for matching products."
                    ],
                    "provider": "grounded_retrieval_v1",
                }

            lines = [
                f"• {p.name} (₹{p.price:,}): Spec match found in product specifications."
                for p, _ in matched[:4]
            ]
            return {
                "answer": (
                    "Based strictly on recorded product specifications (not inferred from sentiment):\n"
                    + "\n".join(lines)
                ),
                "intent": "specification_lookup",
                "detected_category": cat_slug,
                "detected_aspects": [],
                "suggested_products": [p.to_dict(include_analysis=False) for p, _ in matched[:4]],
                "evidence_summary": [],
                "missing_evidence_notes": [],
                "provider": "grounded_retrieval_v1",
            }

        # 3. Comparison intent
        if any(w in lower for w in ("compare", "vs", "difference", "between")) or (product_ids and len(product_ids) >= 2):
            cands = _match_products_by_text(lower, cat_slug, sub_type, product_ids)
            if len(cands) >= 2:
                comp_body, status = compare_products([p.product_id for p in cands[:3]])
                if status == 200:
                    comp_products = comp_body["data"]["products"]
                    lines = []
                    for cp in comp_products:
                        s = (cp.get("strengths") or ["—"])[0]
                        w = (cp.get("weaknesses") or ["—"])[0]
                        lines.append(
                            f"• {cp['name']} (₹{cp['price']:,}, {cp['reviewCount']} reviews, {round(cp['reviewCoverage']*100)}% coverage): "
                            f"Strength: {s} | Trade-off: {w}"
                        )
                    return {
                        "answer": "Grounded comparison across matching products:\n" + "\n".join(lines),
                        "intent": "comparison",
                        "detected_category": comp_body["data"]["category"],
                        "detected_aspects": detected_aspects,
                        "suggested_products": comp_products,
                        "evidence_summary": [],
                        "missing_evidence_notes": (
                            [comp_body["data"]["compatibility_note"]]
                            if comp_body["data"].get("compatibility_note")
                            else []
                        ),
                        "provider": "grounded_retrieval_v1",
                    }

        # 4. Disadvantages / complaints query for a specific product or aspect
        if any(w in lower for w in ("disadvantage", "disadvantages", "cons", "complaint", "complaints", "weakness", "problem")):
            matched_prods = _match_products_by_text(lower, cat_slug, sub_type, product_ids)
            if matched_prods and not detected_aspects:
                p = matched_prods[0]
                weaknesses = p.weaknesses_json or ["No major reported weaknesses recorded."]
                cov = round(float(p.analysis.review_coverage if p.analysis else p.review_coverage) * 100)
                cnt = int(p.analysis.total_reviews if p.analysis else 0)
                return {
                    "answer": (
                        f"Reported trade-offs for {p.name} ({cnt} reviews, {cov}% coverage):\n"
                        + "\n".join(f"• {w}" for w in weaknesses)
                    ),
                    "intent": "disadvantages",
                    "detected_category": p.category.slug if p.category else cat_slug,
                    "detected_aspects": [],
                    "suggested_products": [p.to_dict(include_analysis=False)],
                    "evidence_summary": [],
                    "missing_evidence_notes": [],
                    "provider": "grounded_retrieval_v1",
                }

        # 5. Category / Aspect / Preference / Budget Recommendation retrieval
        q = Product.query.join(Category)
        if cat_slug:
            q = q.filter(Category.slug == cat_slug)
        if sub_type:
            q = q.filter(Product.sub_type == sub_type)
        if budget is not None:
            q = q.filter(Product.price <= budget)

        candidates = q.all()
        if not candidates:
            return {
                "answer": "No matching products met all requested filters/budget in the database.",
                "intent": "recommendation",
                "detected_category": cat_slug,
                "detected_aspects": detected_aspects,
                "suggested_products": [],
                "evidence_summary": [],
                "missing_evidence_notes": ["Try relaxing your budget or brand filter."],
                "provider": "grounded_retrieval_v1",
            }

        user_prefs = get_user_preferences(user_id, cat_slug) if user_id else {}
        scored: List[Tuple[float, Product, dict]] = []
        missing_notes: List[str] = []

        # Complaint query (e.g., "products with fragrance-related complaints") sorts by highest negative count
        is_complaint_query = any(w in lower for w in ("complaint", "complaints", "negative", "issue", "issues"))

        for p in candidates:
            p_cat = p.category.slug if p.category else ""
            raw_w = user_prefs.get(p_cat, {}).get("raw_weights") if user_prefs else None
            align = compute_preference_alignment(p, raw_weights=raw_w)

            if not align["has_sufficient_evidence"]:
                missing_notes.append(f"{p.name}: skipped ranking due to <40% review coverage.")
                if not is_complaint_query:
                    continue

            if is_complaint_query and detected_aspects:
                entry = _aspect_entry(p, detected_aspects[0])
                neg_count = entry["negative"] if entry else 0
                metric = float(neg_count)
            elif detected_aspects:
                scores = []
                for ak in detected_aspects:
                    entry = _aspect_entry(p, ak)
                    if entry and entry["score"] is not None:
                        scores.append(entry["score"])
                metric = sum(scores) / len(scores) if scores else (align["preference_alignment_score"] or 0.0)
            else:
                metric = align["preference_alignment_score"] or 0.0

            scored.append((metric, p, align))

        scored.sort(key=lambda x: x[0], reverse=True)
        top = scored[:3]
        if not top:
            return {
                "answer": "Matching products lacked sufficient review coverage (>=40%) to rank reliably.",
                "intent": "recommendation",
                "detected_category": cat_slug,
                "detected_aspects": detected_aspects,
                "suggested_products": [],
                "evidence_summary": [],
                "missing_evidence_notes": missing_notes,
                "provider": "grounded_retrieval_v1",
            }

        lines: List[str] = []
        evidence_summary: List[dict] = []
        for idx, (metric, p, align) in enumerate(top, start=1):
            cnt = align["review_count"]
            cov = round(align["review_coverage"] * 100)
            strength = (p.strengths_json or ["Balanced overall feedback"])[0]
            weakness = (p.weaknesses_json or ["Check specs for full details"])[0]

            if detected_aspects:
                ak = detected_aspects[0]
                entry = _aspect_entry(p, ak)
                if entry and entry["score"] is not None:
                    detail = (
                        f"{entry['aspectLabel']} {entry['score']}/100 "
                        f"({entry['positive']} pos / {entry['neutral']} neu / {entry['negative']} neg across {cnt} reviews, {cov}% coverage)"
                    )
                else:
                    detail = f"Aspect '{ak}' has no direct mentions ({cnt} reviews, {cov}% coverage)"
                    missing_notes.append(f"{p.name}: no direct mentions for {ak}.")
            else:
                detail = f"{round(metric, 1)}% preference-alignment ({cnt} reviews, {cov}% coverage)"

            lines.append(f"{idx}. {p.name} (₹{p.price:,}) — {detail}.\n   Strength: {strength} | Trade-off: {weakness}")
            evidence_summary.append(
                {
                    "product_id": p.product_id,
                    "review_count": cnt,
                    "review_coverage": align["review_coverage"],
                    "score": round(metric, 2),
                }
            )

        disclaimer = (
            "\n\nNote: Skincare insights summarize customer-reported wearability experiences (demonstration data), not medical advice."
            if cat_slug == "skincare"
            else "\n\nNote: Grounded in database specs and demonstration/imported review analysis."
        )

        return {
            "answer": "\n".join(lines) + disclaimer,
            "intent": "complaint_lookup" if is_complaint_query else "recommendation",
            "detected_category": cat_slug,
            "detected_aspects": detected_aspects,
            "suggested_products": [p.to_dict(include_analysis=False) for _, p, _ in top],
            "evidence_summary": evidence_summary,
            "missing_evidence_notes": missing_notes[:5],
            "provider": "grounded_retrieval_v1",
        }


def _match_products_by_text(
    lower: str,
    cat_slug: Optional[str],
    sub_type: Optional[str],
    product_ids: Optional[List[str]],
) -> List[Product]:
    if product_ids:
        found = [Product.query.filter_by(product_id=pid).first() for pid in product_ids]
        return [p for p in found if p is not None]

    q = Product.query.join(Category)
    if cat_slug:
        q = q.filter(Category.slug == cat_slug)
    if sub_type:
        q = q.filter(Product.sub_type == sub_type)
    pool = q.all()

    matched = [
        p
        for p in pool
        if p.name.lower() in lower
        or p.brand.lower() in lower
        or any(tok in lower for tok in p.name.lower().split() if len(tok) > 4)
    ]
    return matched if matched else pool
