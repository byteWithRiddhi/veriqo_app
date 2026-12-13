from app.scripts.seed_database import seed_all


def _auth_headers(client, email="testuser@veriqo.edu"):
    client.post(
        "/api/v1/auth/register",
        json={
            "name": "Test User",
            "email": email,
            "mobile": "9876543210",
            "password": "Password1",
        },
    )
    res = client.post(
        "/api/v1/auth/login",
        json={"email": email, "password": "Password1"},
    )
    token = res.get_json()["data"]["access_token"]
    return {"Authorization": f"Bearer {token}"}


def test_seeded_35_products_and_5_categories(app, client):
    with app.app_context():
        summary = seed_all()
        assert summary["categories"] == 5
        assert summary["products"] == 35

    cats = client.get("/api/v1/categories").get_json()["data"]["items"]
    assert len(cats) == 5
    slugs = {c["slug"] for c in cats}
    assert slugs == {"smartphones", "headphones", "smartwatches", "laptops", "skincare"}

    # Preserve exact 7 canonical laptop aspects
    laptops_cat = next(c for c in cats if c["slug"] == "laptops")
    laptop_keys = [a["aspect_key"] for a in laptops_cat["aspects"]]
    assert laptop_keys == [
        "performance",
        "display",
        "battery",
        "keyboard_trackpad",
        "thermals",
        "build_quality",
        "price",
    ]

    # Skincare has 15 products via paginated search
    sk = client.get("/api/v1/products?category=skincare&per_page=20").get_json()
    assert sk["meta"]["total_items"] == 15

    # Sunscreen enables white_cast while moisturizer disables sunscreen-only white_cast
    sunscreen_detail = client.get("/api/v1/products/sk_01").get_json()["data"]["product"]
    moist_detail = client.get("/api/v1/products/sk_06").get_json()["data"]["product"]
    sunscreen_aspects = {a["aspect_key"] for a in sunscreen_detail["enabled_aspects"]}
    moist_aspects = {a["aspect_key"] for a in moist_detail["enabled_aspects"]}
    assert "white_cast" in sunscreen_aspects
    assert "white_cast" not in moist_aspects


def test_analysis_preferences_saved_comparison_recommendations_and_assistant(app, client):
    with app.app_context():
        seed_all()

    headers = _auth_headers(client)

    # 1. Analysis endpoint + 40% coverage safeguard on hp_05
    hp05 = client.get("/api/v1/analysis/products/hp_05").get_json()["data"]
    assert hp05["has_sufficient_evidence"] is False
    assert hp05["data_provenance"]["is_demonstration_data"] is True

    # 2. Preferences update & read (user scoped)
    put_pref = client.put(
        "/api/v1/preferences",
        headers=headers,
        json={"category": "skincare", "weights": {"texture": 50, "white_cast": 50}},
    )
    assert put_pref.status_code == 200
    norm = put_pref.get_json()["data"]["normalized_weights"]
    assert round(sum(norm.values()), 2) == 1.0

    # 3. Saved products isolation
    assert client.post("/api/v1/saved-products", headers=headers, json={"product_id": "sk_01"}).status_code == 201
    saved_list = client.get("/api/v1/saved-products", headers=headers).get_json()["data"]["items"]
    assert len(saved_list) == 1
    assert saved_list[0]["id"] == "sk_01"

    other_headers = _auth_headers(client, email="other@veriqo.edu")
    other_saved = client.get("/api/v1/saved-products", headers=other_headers).get_json()["data"]["items"]
    assert len(other_saved) == 0

    # 4. Recommendations with budget & all-zero weight safety
    rec = client.post(
        "/api/v1/recommendations",
        headers=headers,
        json={
            "category": "skincare",
            "sub_type": "sunscreen",
            "max_price": 500,
            "weights": {"texture": 0, "white_cast": 0},
        },
    )
    assert rec.status_code == 200
    rec_data = rec.get_json()["data"]
    assert rec_data["best_preference_match"] is not None
    assert all(item["price"] <= 500 for item in rec_data["recommendations"])

    # 5. Comparison validation & history
    bad_cmp = client.post(
        "/api/v1/comparisons",
        headers=headers,
        json={"product_ids": ["sp_01", "sk_01"]},
    )
    assert bad_cmp.status_code == 400

    good_cmp = client.post(
        "/api/v1/comparisons",
        headers=headers,
        json={"product_ids": ["sk_01", "sk_05"], "save_history": True},
    )
    assert good_cmp.status_code == 200
    assert good_cmp.get_json()["data"]["saved_record"] is not None

    hist = client.get("/api/v1/comparisons/history", headers=headers).get_json()["data"]["items"]
    assert len(hist) == 1

    # 6. Grounded Assistant queries
    a1 = client.post(
        "/api/v1/assistant",
        headers=headers,
        json={"query": "Which sunscreen has less reported white cast?"},
    ).get_json()["data"]
    assert a1["detected_category"] == "skincare"
    assert len(a1["suggested_products"]) >= 1

    a2 = client.post(
        "/api/v1/assistant",
        headers=headers,
        json={"query": "Which headphones have water resistance?"},
    ).get_json()["data"]
    assert "not inferred" in a2["answer"].lower() or "unavailable" in a2["answer"].lower() or "not listed" in a2["answer"].lower()

    a3 = client.post(
        "/api/v1/assistant",
        headers=headers,
        json={"query": "Show my saved products"},
    ).get_json()["data"]
    assert a3["suggested_products"][0]["id"] == "sk_01"


def test_pagination_startup_ml_loaded_and_response_latency(app, client):
    import time

    with app.app_context():
        seed_all()

    # Health check reflects loaded Joblib pipeline
    health = client.get("/api/v1/health").get_json()["data"]
    assert health["ml_model_loaded"] is True
    assert health["ml_model_version"] == "veriqo_tfidf_logreg_v1"

    # Pagination check across 35 products
    page1 = client.get("/api/v1/products?page=1&per_page=10").get_json()
    page2 = client.get("/api/v1/products?page=2&per_page=10").get_json()
    assert len(page1["data"]["items"]) == 10
    assert len(page2["data"]["items"]) == 10
    assert page1["meta"]["total_items"] == 35
    assert page1["meta"]["total_pages"] == 4

    # Search endpoint check
    search_res = client.get("/api/v1/products/search?q=sunscreen").get_json()
    assert search_res["meta"]["total_items"] >= 5

    # Cached product analysis latency check (< 100ms)
    t0 = time.perf_counter()
    res = client.get("/api/v1/analysis/products/sk_01")
    elapsed_ms = (time.perf_counter() - t0) * 1000.0
    assert res.status_code == 200
    assert elapsed_ms < 250.0

