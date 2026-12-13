def _register(client, **overrides):
    payload = {
        "name": "Priya Nair",
        "email": "priya@veriqo.edu",
        "mobile": "+91 9876543210",
        "password": "Password1",
        "address": "Pune, Maharashtra",
    }
    payload.update(overrides)
    return client.post("/api/v1/auth/register", json=payload)


def test_health_endpoint(client):
    res = client.get("/api/v1/health")
    assert res.status_code == 200
    body = res.get_json()
    assert body["success"] is True
    assert body["data"]["status"] == "ok"
    assert body["data"]["database"] == "connected"


def test_register_success_and_duplicate_rejected(client):
    res = _register(client)
    assert res.status_code == 201
    body = res.get_json()
    assert body["success"] is True
    assert body["data"]["user"]["email"] == "priya@veriqo.edu"
    assert "password_hash" not in body["data"]["user"]

    dup = _register(client, email="PRIYA@VERIQO.EDU")
    assert dup.status_code == 409
    assert dup.get_json()["error"]["code"] == "EMAIL_ALREADY_EXISTS"


def test_register_validation_errors(client):
    res = _register(client, name="A", email="bad-email", mobile="123", password="short")
    assert res.status_code == 422
    details = res.get_json()["error"]["details"]
    assert "name" in details
    assert "email" in details
    assert "mobile" in details
    assert "password" in details


def test_login_me_and_profile_update_flow(client):
    _register(client)

    bad_login = client.post(
        "/api/v1/auth/login",
        json={"email": "priya@veriqo.edu", "password": "WrongPassword1"},
    )
    assert bad_login.status_code == 401
    assert bad_login.get_json()["error"]["code"] == "INVALID_CREDENTIALS"

    good_login = client.post(
        "/api/v1/auth/login",
        json={"email": "priya@veriqo.edu", "password": "Password1", "remember_me": True},
    )
    assert good_login.status_code == 200
    login_data = good_login.get_json()["data"]
    token = login_data["access_token"]
    assert token
    assert login_data["token_type"] == "Bearer"

    # Unauthenticated /me returns 401
    unauth = client.get("/api/v1/auth/me")
    assert unauth.status_code == 401

    headers = {"Authorization": f"Bearer {token}"}
    me = client.get("/api/v1/auth/me", headers=headers)
    assert me.status_code == 200
    assert me.get_json()["data"]["user"]["name"] == "Priya Nair"

    # Update profile
    upd = client.put(
        "/api/v1/auth/profile",
        headers=headers,
        json={"name": "Priya Menon", "address": "Kochi, Kerala"},
    )
    assert upd.status_code == 200
    assert upd.get_json()["data"]["user"]["name"] == "Priya Menon"
    assert upd.get_json()["data"]["user"]["address"] == "Kochi, Kerala"


def test_forgot_password_honest_dev_flow(client):
    _register(client)

    step1 = client.post(
        "/api/v1/auth/forgot-password-dev",
        json={"email": "priya@veriqo.edu"},
    )
    assert step1.status_code == 200
    data1 = step1.get_json()["data"]
    assert data1["email_delivery_configured"] is False
    assert data1["dev_mode_enabled"] is True

    step2 = client.post(
        "/api/v1/auth/forgot-password-dev",
        json={"email": "priya@veriqo.edu", "new_password": "NewPassword2"},
    )
    assert step2.status_code == 200
    assert step2.get_json()["data"]["password_updated"] is True

    login = client.post(
        "/api/v1/auth/login",
        json={"email": "priya@veriqo.edu", "password": "NewPassword2"},
    )
    assert login.status_code == 200
