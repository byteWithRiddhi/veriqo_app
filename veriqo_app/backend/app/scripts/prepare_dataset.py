"""Dataset preparation & audit script for Veriqo sentiment analysis.

Supports:
1. Importing an authorized CSV/Excel review dataset (--input path/to/file.csv)
   with explicit --source-name and --license.
2. Generating a clearly labelled synthetic pipeline-test dataset (--synthetic-demo)
   for offline ML pipeline training & evaluation without scraping websites.

Raw and cleaned datasets are always stored in separate directories.
"""

import argparse
import os
import random
from typing import List

import pandas as pd

from app.ml.dataset_ingestion import inspect_and_clean_dataset, load_raw_dataset

BACKEND_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
RAW_DIR = os.path.join(BACKEND_ROOT, "data", "raw")
CLEAN_DIR = os.path.join(BACKEND_ROOT, "data", "cleaned")


def generate_synthetic_pipeline_dataset(output_csv: str) -> pd.DataFrame:
    """Create a clearly labelled, balanced synthetic multi-category dataset
    for ML pipeline validation and regression testing (not real customer data).
    """
    rng = random.Random(42)

    samples: List[dict] = [
        # Smartphones (Positive / Neutral / Negative balanced)
        ("sp_01", "smartphones", "Positive", 5, "The camera takes crisp daylight photos with accurate colors."),
        ("sp_01", "smartphones", "Positive", 5, "Build quality feels solid and aluminum frame is sturdy."),
        ("sp_01", "smartphones", "Neutral", 3, "Battery life is average and gets through a normal workday."),
        ("sp_01", "smartphones", "Negative", 2, "60Hz display feels sluggish and not smooth for the price."),
        ("sp_02", "smartphones", "Positive", 5, "Bright 120Hz AMOLED display is readable in harsh sunlight."),
        ("sp_02", "smartphones", "Neutral", 3, "Camera quality is decent outdoors though nothing extraordinary."),
        ("sp_02", "smartphones", "Negative", 2, "Battery drains quickly on 5G and charging is slow."),
        ("sp_03", "smartphones", "Positive", 5, "Low light night mode photography is impressive."),
        ("sp_03", "smartphones", "Neutral", 3, "Performance is okay for everyday browsing and messaging."),
        ("sp_03", "smartphones", "Negative", 2, "Phone heats up during video calls and gaming."),
        ("sp_04", "smartphones", "Positive", 5, "Fast charging and smooth gaming performance without lag."),
        ("sp_04", "smartphones", "Neutral", 3, "Design is fairly standard and acceptable for daily use."),
        ("sp_05", "smartphones", "Negative", 2, "Overpriced compared to rivals and software has bloatware."),
        ("sp_05", "smartphones", "Neutral", 3, "Display sharpness is moderate and fine for reading."),
        # Headphones
        ("hp_01", "headphones", "Positive", 5, "Active noise cancellation blocks traffic and flight noise well."),
        ("hp_01", "headphones", "Positive", 5, "Sound clarity is balanced and vocals sound natural."),
        ("hp_01", "headphones", "Neutral", 3, "Comfort is okay for short commutes though earcups get warm."),
        ("hp_02", "headphones", "Positive", 5, "Earcups are super comfortable for long 5 hour flights."),
        ("hp_02", "headphones", "Neutral", 3, "Call quality is average indoors with slight background noise."),
        ("hp_02", "headphones", "Negative", 2, "Price is very expensive and multipoint Bluetooth drops occasionally."),
        ("hp_03", "headphones", "Neutral", 3, "Bass is decent for the budget price though plastic build feels basic."),
        ("hp_03", "headphones", "Positive", 4, "Lightweight headband feels comfortable and battery lasts long."),
        ("hp_04", "headphones", "Positive", 5, "Battery playback lasts days without needing a recharge."),
        ("hp_04", "headphones", "Negative", 2, "Clamping force feels tight and uncomfortable after two hours."),
        ("hp_05", "headphones", "Negative", 1, "Build quality feels flimsy and microphone sound is muffled."),
        ("hp_05", "headphones", "Neutral", 3, "Connectivity is acceptable at short range without obstacles."),
        # Smartwatches
        ("sw_01", "smartwatches", "Positive", 4, "AMOLED screen is bright and notifications sync reliably."),
        ("sw_01", "smartwatches", "Neutral", 3, "Step tracking is okay and average for casual walking."),
        ("sw_02", "smartwatches", "Negative", 2, "Bluetooth connection disconnects often and strap irritates skin."),
        ("sw_02", "smartwatches", "Neutral", 3, "Display visibility is moderate indoors."),
        ("sw_03", "smartwatches", "Positive", 4, "Battery lasts a full week on a single charge."),
        ("sw_03", "smartwatches", "Neutral", 3, "Build quality is decent for an entry budget watch."),
        ("sw_04", "smartwatches", "Positive", 5, "GPS fitness tracking is accurate and build feels premium."),
        ("sw_04", "smartwatches", "Negative", 2, "Battery drains fast and needs charging every single night."),
        ("sw_05", "smartwatches", "Positive", 5, "Lightweight comfort for sleep tracking and sturdy case."),
        ("sw_05", "smartwatches", "Neutral", 3, "App sync speed is average and takes a few seconds."),
        # Laptops
        ("lp_01", "laptops", "Positive", 5, "Keyboard travel is comfortable for long programming sessions."),
        ("lp_01", "laptops", "Neutral", 3, "Trackpad response is decent and usable for office work."),
        ("lp_01", "laptops", "Negative", 2, "Display brightness is dim and battery backup is short."),
        ("lp_02", "laptops", "Positive", 4, "Performance handles multitasking smoothly without throttling."),
        ("lp_02", "laptops", "Neutral", 3, "Fan noise is moderate and thermals stay manageable under load."),
        ("lp_02", "laptops", "Negative", 2, "Speakers sound tinny and plastic lid flexes easily."),
        ("lp_03", "laptops", "Positive", 5, "OLED screen colors look vivid and chassis feels well built."),
        ("lp_03", "laptops", "Neutral", 3, "Battery runtime is average at around six hours."),
        ("lp_04", "laptops", "Positive", 5, "Great value for money with snappy SSD speed and quiet cooling."),
        ("lp_04", "laptops", "Neutral", 3, "Webcam quality is ordinary for basic video meetings."),
        ("lp_05", "laptops", "Negative", 2, "Hinge feels wobbly and trackpad clicks feel cheap."),
        ("lp_05", "laptops", "Neutral", 3, "Portability is fair for a 15 inch budget laptop."),
        # Skincare (explicit contrast, negation & white-cast polarity coverage)
        ("sk_01", "skincare", "Positive", 5, "Lightweight aqua gel texture absorbs quickly with no white cast."),
        ("sk_01", "skincare", "Positive", 5, "Zero white cast and blends seamlessly on medium skin."),
        ("sk_01", "skincare", "Negative", 2, "Stings my eyes badly when sweating outdoors."),
        ("sk_02", "skincare", "Positive", 4, "Watery serum sinks in fast without sticky residue."),
        ("sk_02", "skincare", "Neutral", 3, "Hydration is moderate and average under moisturizer."),
        ("sk_02", "skincare", "Negative", 2, "Dropper leaks and caused mild redness on sensitive cheeks."),
        ("sk_03", "skincare", "Positive", 4, "Gentle cleanser leaves skin fresh without feeling stripped."),
        ("sk_03", "skincare", "Neutral", 3, "Lather is mild and cleansing feel is standard."),
        ("sk_03", "skincare", "Negative", 2, "Very drying on dry skin and cap broke easily."),
        ("sk_04", "skincare", "Positive", 5, "Sorbet texture feels cooling and hydrates nicely all day."),
        ("sk_04", "skincare", "Neutral", 3, "Moisturization is okay for combination skin."),
        ("sk_04", "skincare", "Negative", 2, "Strong fragrance is overwhelming and jar packaging feels unhygienic."),
        ("sk_05", "skincare", "Positive", 5, "No white cast at all and blends smoothly without greasiness."),
        ("sk_05", "skincare", "Neutral", 3, "Dewy finish looks okay indoors though slightly shiny outside."),
        ("sk_05", "skincare", "Negative", 2, "Leaves a white cast when applied quickly without rubbing."),
        ("sk_06", "skincare", "Positive", 5, "Rich ceramide cream gives lasting moisturization and calms dry patches."),
        ("sk_06", "skincare", "Negative", 2, "Feels heavy and greasy in summer weather."),
        ("sk_07", "skincare", "Neutral", 3, "Pump packaging is convenient and scent is mild."),
        ("sk_07", "skincare", "Negative", 2, "Sticky finish and metallic smell feel unpleasant."),
        ("sk_08", "skincare", "Negative", 2, "Triggered minor breakouts and stinging around my nose."),
        ("sk_08", "skincare", "Positive", 4, "Absorbs neatly and feels smooth without clogging pores."),
        ("sk_09", "skincare", "Positive", 5, "Matte finish is non greasy and sits well under makeup."),
        ("sk_09", "skincare", "Negative", 2, "Pills slightly and leaves a white cast near hairline."),
        ("sk_10", "skincare", "Negative", 2, "Too oily and greasy for humid afternoons."),
        ("sk_10", "skincare", "Positive", 4, "No white cast and comfortable hydration on dry skin."),
        ("sk_11", "skincare", "Neutral", 3, "Hydration is decent for the price though bottle is small."),
        ("sk_11", "skincare", "Negative", 2, "Added perfume fragrance irritated my sensitive skin."),
        ("sk_12", "skincare", "Negative", 2, "Leaves a white cast and chalky streak if not blended well."),
        ("sk_12", "skincare", "Negative", 2, "Noticeable white cast and greasy shine on warm days."),
        ("sk_13", "skincare", "Positive", 5, "Fragrance free formula feels gentle with zero irritation."),
        ("sk_13", "skincare", "Neutral", 3, "Texture is ordinary and takes a few seconds to settle."),
        ("sk_14", "skincare", "Positive", 4, "Absorbs fast and did not clog pores or cause acne."),
        ("sk_14", "skincare", "Negative", 2, "Caused slight flaking and dryness around chin."),
        ("sk_15", "skincare", "Positive", 4, "Oil free gel moisturizer feels light and comfortable."),
        ("sk_15", "skincare", "Neutral", 3, "Light moisturization is average for winter evenings."),
    ]

    pos_modifiers = ["Really pleased:", "Overall great:", "In daily use,", "After two weeks,"]
    neg_modifiers = ["Disappointed:", "Unfortunately,", "Poor experience:", "Not impressed:"]
    neu_modifiers = ["Honestly,", "So-so:", "In my routine,", "Mixed feelings:"]

    rows = []
    for pid, cat, label, rating, text in samples:
        rows.append(
            {
                "product_id": pid,
                "category": cat,
                "sentiment_label": label,
                "rating": rating,
                "review_text": text,
                "source": "Veriqo Synthetic Pipeline Dataset",
                "dataset_label": "Veriqo Synthetic v1 (Non-Customer Pipeline Test)",
                "is_synthetic": True,
            }
        )
        mods = pos_modifiers if label == "Positive" else (neg_modifiers if label == "Negative" else neu_modifiers)
        for m_i, mod in enumerate(mods[:3]):
            variant_text = f"{mod} {text[0].lower()}{text[1:]}"
            if m_i == 2 and label == "Negative" and "not" not in text.lower():
                variant_text = f"{mod} {text} Not worth buying again."
            elif m_i == 2 and label == "Positive":
                variant_text = f"{mod} {text} Definitely recommended."
            elif m_i == 2 and label == "Neutral":
                variant_text = f"{mod} {text} Overall just average."
            rows.append(
                {
                    "product_id": pid,
                    "category": cat,
                    "sentiment_label": label,
                    "rating": rating,
                    "review_text": variant_text,
                    "source": "Veriqo Synthetic Pipeline Dataset",
                    "dataset_label": "Veriqo Synthetic v1 (Non-Customer Pipeline Test)",
                    "is_synthetic": True,
                }
            )

    rng.shuffle(rows)
    df = pd.DataFrame(rows)
    os.makedirs(os.path.dirname(output_csv), exist_ok=True)
    df.to_csv(output_csv, index=False, encoding="utf-8")
    return df


def main() -> None:
    parser = argparse.ArgumentParser(description="Prepare and inspect Veriqo review dataset.")
    parser.add_argument("--input", help="Path to authorized CSV/Excel review dataset.")
    parser.add_argument("--source-name", default="Veriqo Synthetic Pipeline Dataset")
    parser.add_argument(
        "--license",
        default="Synthetic Pipeline Test Data (Not Real Customer Reviews)",
    )
    parser.add_argument(
        "--synthetic-demo",
        action="store_true",
        help="Generate synthetic dataset in data/raw/ for pipeline verification.",
    )
    args = parser.parse_args()

    os.makedirs(RAW_DIR, exist_ok=True)
    os.makedirs(CLEAN_DIR, exist_ok=True)

    if args.input:
        raw_df = load_raw_dataset(args.input)
        is_synth = False
        raw_out = os.path.join(RAW_DIR, os.path.basename(args.input))
        if os.path.abspath(args.input) != os.path.abspath(raw_out):
            raw_df.to_csv(os.path.splitext(raw_out)[0] + "_raw_copy.csv", index=False)
    else:
        raw_path = os.path.join(RAW_DIR, "synthetic_veriqo_reviews.csv")
        raw_df = generate_synthetic_pipeline_dataset(raw_path)
        is_synth = True

    clean_df, report = inspect_and_clean_dataset(
        raw_df,
        source_name=args.source_name,
        license_name=args.license,
        is_synthetic=is_synth,
    )
    clean_path = os.path.join(CLEAN_DIR, "cleaned_reviews.csv")
    clean_df.to_csv(clean_path, index=False, encoding="utf-8")
    print("Dataset Audit Report:", report)
    print("Saved cleaned dataset to:", clean_path)


if __name__ == "__main__":
    main()
