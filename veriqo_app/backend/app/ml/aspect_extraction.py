import re
from dataclasses import dataclass
from typing import Dict, Iterable, List, Optional, Sequence, Tuple


@dataclass(frozen=True)
class AspectSpec:
    key: str
    label: str
    default_weight: float
    keywords: Tuple[str, ...]
    is_optional_subtype: bool = False


CATEGORY_REGISTRY: Dict[str, dict] = {
    "smartphones": {
        "category_name": "Smartphones",
        "short_label": "Phones",
        "image_folder": "smartphones",
        "description": "Smartphones evaluated across camera, battery, display, performance, design, build, and value.",
        "extra_attributes": [],
        "aspects": [
            AspectSpec(
                "camera",
                "Camera",
                30.0,
                ("camera", "photo", "photos", "selfie", "portrait", "low light", "night mode", "video", "zoom", "telephoto", "lens", "shutter", "ultrawide"),
            ),
            AspectSpec(
                "battery",
                "Battery",
                25.0,
                ("battery", "charging", "charger", "mah", "screen on time", "sot", "drain", "fast charge", "wireless charging", "backup"),
            ),
            AspectSpec(
                "display",
                "Display",
                15.0,
                ("display", "screen", "oled", "amoled", "brightness", "sunlight", "refresh rate", "120hz", "60hz", "bezel", "hdr"),
            ),
            AspectSpec(
                "performance",
                "Performance",
                15.0,
                ("performance", "processor", "chip", "gaming", "lag", "smooth", "multitasking", "ram", "heating", "thermal", "speed", "snappy"),
            ),
            AspectSpec(
                "design",
                "Design",
                5.0,
                ("design", "look", "looks", "compact", "ergonomic", "hand feel", "slim", "color", "aesthetic", "weight"),
            ),
            AspectSpec(
                "build_quality",
                "Build Quality",
                5.0,
                ("build", "durable", "durability", "glass", "aluminium", "aluminum", "frame", "sturdy", "water resistance", "ip68"),
            ),
            AspectSpec(
                "price",
                "Price / Value",
                5.0,
                ("price", "value", "worth", "expensive", "overpriced", "budget", "cost", "affordable", "money"),
            ),
        ],
    },
    "headphones": {
        "category_name": "Wireless Headphones",
        "short_label": "Audio",
        "image_folder": "audio",
        "description": "Wireless headphones and audio devices evaluated on sound quality, ANC, comfort, battery, and connectivity.",
        "extra_attributes": ["water_resistance"],
        "aspects": [
            AspectSpec(
                "sound_quality",
                "Sound Quality",
                30.0,
                ("sound", "audio", "bass", "treble", "mids", "vocal", "clarity", "eq", "codec", "ldac", "music", "mic", "call quality"),
            ),
            AspectSpec(
                "comfort",
                "Comfort",
                15.0,
                ("comfort", "comfortable", "earcups", "ear pads", "clamping", "lightweight", "heavy", "headband", "long wear", "hours"),
            ),
            AspectSpec(
                "battery",
                "Battery",
                15.0,
                ("battery", "charge", "charging", "playback", "hours", "usb-c", "standby"),
            ),
            AspectSpec(
                "connectivity",
                "Connectivity",
                5.0,
                ("bluetooth", "multipoint", "pairing", "connection", "range", "drop", "latency", "app"),
            ),
            AspectSpec(
                "noise_cancellation",
                "Noise Cancellation",
                25.0,
                ("anc", "noise cancellation", "noise cancelling", "transparency", "ambient", "flight", "commute", "isolation", "traffic"),
            ),
            AspectSpec(
                "build_quality",
                "Build Quality",
                5.0,
                ("build", "hinge", "plastic", "metal", "fold", "case", "sturdy", "creak", "durable"),
            ),
            AspectSpec(
                "price",
                "Price / Value",
                5.0,
                ("price", "value", "worth", "expensive", "budget", "affordable", "money"),
            ),
        ],
    },
    "smartwatches": {
        "category_name": "Smartwatches",
        "short_label": "Watches",
        "image_folder": "watches",
        "description": "Smartwatches evaluated on display, battery, fitness tracking, comfort, connectivity, build, and value.",
        "extra_attributes": ["water_resistance"],
        "aspects": [
            AspectSpec(
                "display",
                "Display",
                25.0,
                ("display", "screen", "amoled", "tft", "brightness", "sunlight", "always on", "dial", "touch"),
            ),
            AspectSpec(
                "battery",
                "Battery",
                25.0,
                ("battery", "days", "charge", "charging", "charger", "backup", "drain"),
            ),
            AspectSpec(
                "fitness_tracking",
                "Fitness Tracking",
                20.0,
                ("fitness", "steps", "heart rate", "spo2", "gps", "workout", "sleep", "tracking", "sensor", "accuracy", "calorie"),
            ),
            AspectSpec(
                "comfort",
                "Comfort",
                10.0,
                ("comfort", "strap", "band", "wrist", "lightweight", "bulky", "sleep wear", "skin"),
            ),
            AspectSpec(
                "connectivity",
                "Connectivity",
                10.0,
                ("bluetooth", "calling", "notifications", "sync", "app", "android", "ios", "disconnect"),
            ),
            AspectSpec(
                "build_quality",
                "Build Quality",
                5.0,
                ("build", "case", "metal", "dial", "crown", "scratch", "durable", "water", "ip68"),
            ),
            AspectSpec(
                "price",
                "Price / Value",
                5.0,
                ("price", "value", "worth", "expensive", "budget", "affordable", "money"),
            ),
        ],
    },
    "laptops": {
        "category_name": "Laptops",
        "short_label": "Laptops",
        "image_folder": "laptops",
        "description": "Laptops preserving canonical performance, display, battery, keyboard & trackpad, thermals, build quality, and price aspects plus portability attributes.",
        "extra_attributes": ["portability"],
        "aspects": [
            AspectSpec(
                "performance",
                "Performance",
                30.0,
                ("performance", "cpu", "processor", "ram", "ssd", "coding", "programming", "compile", "multitasking", "speed", "lag", "fast"),
            ),
            AspectSpec(
                "display",
                "Display",
                20.0,
                ("display", "screen", "ips", "oled", "brightness", "color", "colour", "viewing angle", "glare", "matte"),
            ),
            AspectSpec(
                "battery",
                "Battery",
                20.0,
                ("battery", "backup", "hours", "charge", "usb-c", "charger", "drain"),
            ),
            AspectSpec(
                "keyboard_trackpad",
                "Keyboard & Trackpad",
                10.0,
                ("keyboard", "typing", "keys", "backlit", "trackpad", "touchpad", "travel", "numpad"),
            ),
            AspectSpec(
                "thermals",
                "Thermals",
                10.0,
                ("thermal", "thermals", "fan", "noise", "heat", "heating", "warm", "hot", "cool", "throttling"),
            ),
            AspectSpec(
                "build_quality",
                "Build Quality",
                5.0,
                ("build", "hinge", "chassis", "metal", "aluminium", "plastic", "flex", "sturdy", "weight", "portable", "portability"),
            ),
            AspectSpec(
                "price",
                "Price / Value",
                5.0,
                ("price", "value", "worth", "expensive", "budget", "affordable", "money"),
            ),
        ],
    },
    "skincare": {
        "category_name": "Skincare & Beauty",
        "short_label": "Skincare",
        "image_folder": "skincare",
        "description": "Skincare products evaluated on customer-reported formulation feel and wearability experiences (never medical advice).",
        "extra_attributes": ["spf_rating", "key_actives", "pack_size"],
        "sub_type_aspects": {
            "sunscreen": [
                "texture",
                "absorption",
                "white_cast",
                "greasiness",
                "sun_protection_experience",
                "eye_irritation_experience",
                "fragrance",
                "skin_feel",
                "irritation_experience",
                "packaging",
                "value_for_money",
            ],
            "serum": [
                "texture",
                "absorption",
                "hydration",
                "ingredient_experience",
                "irritation_experience",
                "acne_experience",
                "fragrance",
                "skin_feel",
                "packaging",
                "value_for_money",
            ],
            "moisturizer": [
                "texture",
                "absorption",
                "hydration",
                "moisturization",
                "skin_feel",
                "fragrance",
                "irritation_experience",
                "acne_experience",
                "packaging",
                "value_for_money",
            ],
            "cleanser": [
                "texture",
                "hydration",
                "fragrance",
                "skin_feel",
                "irritation_experience",
                "acne_experience",
                "packaging",
                "ingredient_experience",
                "value_for_money",
            ],
        },
        "aspects": [
            AspectSpec(
                "texture",
                "Texture",
                15.0,
                ("texture", "consistency", "lightweight", "watery", "gel", "cream", "sorbet", "thick", "runny", "silky", "lather"),
            ),
            AspectSpec(
                "absorption",
                "Absorption",
                15.0,
                ("absorb", "absorbs", "absorption", "sinks in", "blend", "blends", "blendability", "pilling", "pills", "fast absorbing"),
            ),
            AspectSpec(
                "hydration",
                "Hydration",
                15.0,
                ("hydration", "hydrating", "hydrated", "plump", "dehydrated", "drying", "dried out"),
            ),
            AspectSpec(
                "moisturization",
                "Moisturization",
                10.0,
                ("moisturize", "moisturizing", "moisturization", "nourishing", "barrier", "flaky", "dry patches", "softness"),
            ),
            AspectSpec(
                "fragrance",
                "Fragrance",
                10.0,
                ("fragrance", "scent", "smell", "perfume", "fragrance free", "unscented", "odour", "odor"),
            ),
            AspectSpec(
                "skin_feel",
                "Skin Feel",
                10.0,
                ("skin feel", "finish", "matte", "dewy", "sticky", "tacky", "heavy", "smooth", "fresh", "cooling", "glow"),
            ),
            AspectSpec(
                "irritation_experience",
                "Irritation Experience",
                10.0,
                ("irritation", "irritate", "stinging", "sting", "burning", "redness", "tingle", "tingling", "itch", "gentle", "soothing", "sensitive"),
            ),
            AspectSpec(
                "acne_experience",
                "Acne Experience",
                5.0,
                ("acne", "breakout", "breakouts", "pimple", "pimples", "comedogenic", "clog", "pores", "bumps"),
            ),
            AspectSpec(
                "packaging",
                "Packaging",
                5.0,
                ("packaging", "pump", "dropper", "tube", "jar", "leak", "leaking", "cap", "bottle", "dispenser"),
            ),
            AspectSpec(
                "ingredient_experience",
                "Ingredient Experience",
                5.0,
                ("ingredient", "ingredients", "niacinamide", "salicylic", "kojic", "vitamin c", "ceramide", "hyaluronic", "formula", "concentration"),
            ),
            AspectSpec(
                "value_for_money",
                "Value for Money",
                10.0,
                ("price", "value", "worth", "expensive", "affordable", "quantity", "size", "money", "ml"),
            ),
            AspectSpec(
                "white_cast",
                "White Cast",
                10.0,
                ("white cast", "cast", "chalky", "greyish", "grayish", "ashy", "sheer"),
                is_optional_subtype=True,
            ),
            AspectSpec(
                "greasiness",
                "Greasiness",
                10.0,
                ("greasy", "greasiness", "oily", "oiliness", "shine", "shiny", "non greasy"),
                is_optional_subtype=True,
            ),
            AspectSpec(
                "sun_protection_experience",
                "Sun Protection Experience",
                10.0,
                ("tan", "tanning", "sunburn", "sun protection", "outdoors", "spf", "reapply", "sweat"),
                is_optional_subtype=True,
            ),
            AspectSpec(
                "eye_irritation_experience",
                "Eye Irritation Experience",
                5.0,
                ("eye", "eyes", "eye sting", "stings eyes", "watery eyes"),
                is_optional_subtype=True,
            ),
        ],
    },
}

_CLAUSE_SPLIT_RE = re.compile(
    r"(?:[.!?;]+|\b(?:but|however|though|although|yet|whereas|while)\b)",
    re.IGNORECASE,
)


def split_into_clauses(text: str) -> List[str]:
    """Segment a review into opinion clauses around punctuation and contrast words."""
    if not text or not isinstance(text, str):
        return []
    raw_parts = _CLAUSE_SPLIT_RE.split(text)
    clauses = [part.strip(" ,:-") for part in raw_parts if part and part.strip(" ,:-")]
    return clauses if clauses else [text.strip()]


class BaseAspectExtractor:
    """Extensible interface so dictionary extraction can be swapped later."""

    def extract_clauses(
        self,
        review_text: str,
        category_slug: str,
        enabled_aspects: Optional[Sequence[str]] = None,
    ) -> List[Tuple[str, str]]:
        raise NotImplementedError


class DictionaryClauseAspectExtractor(BaseAspectExtractor):
    """Clause-level category-specific aspect matcher using curated synonyms."""

    def extract_clauses(
        self,
        review_text: str,
        category_slug: str,
        enabled_aspects: Optional[Sequence[str]] = None,
    ) -> List[Tuple[str, str]]:
        config = CATEGORY_REGISTRY.get(category_slug)
        if not config:
            return []

        aspects: Iterable[AspectSpec] = config["aspects"]
        enabled_set = set(enabled_aspects) if enabled_aspects else None

        clauses = split_into_clauses(review_text)
        matches: List[Tuple[str, str]] = []
        seen_pairs = set()

        for clause in clauses:
            clause_lower = clause.lower()
            for aspect in aspects:
                if enabled_set is not None and aspect.key not in enabled_set:
                    continue
                if enabled_set is None and aspect.is_optional_subtype:
                    # Still match optional sunscreen keywords if explicitly present in text
                    pass
                for kw in aspect.keywords:
                    if re.search(rf"\b{re.escape(kw)}\b", clause_lower):
                        pair_key = (aspect.key, clause)
                        if pair_key not in seen_pairs:
                            seen_pairs.add(pair_key)
                            matches.append((aspect.key, clause))
                        break

        return matches
