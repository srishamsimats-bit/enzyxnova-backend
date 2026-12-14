import os

# Force an isolated in-memory database before importing the application.
os.environ["DATABASE_URL"] = "sqlite://"

import pytest
import enzyxnova_app as backend

app = backend.app
db = backend.db


@pytest.fixture
def client():
    app.config["TESTING"] = True

    with app.app_context():
        db.drop_all()
        db.create_all()

        with app.test_client() as test_client:
            yield test_client

        db.session.remove()
        db.drop_all()


def create_user(client, email="test@example.com"):
    return client.post("/signup", json={
        "name": "Test Researcher",
        "email": email,
        "password": "TestPassword123",
        "institution": "Test University",
        "researchArea": "Enzyme Research"
    })


def get_token(response):
    return response.get_json()["token"]


def test_backend_health(client):
    response = client.get("/")
    assert response.status_code == 200
    assert response.get_json()["status"] == "EnzyXNova backend is running"


def test_signup_requires_fields(client):
    response = client.post("/signup", json={})
    assert response.status_code == 400


def test_signup_creates_account(client):
    response = create_user(client)
    assert response.status_code == 201
    assert "token" in response.get_json()
    assert response.get_json()["user"]["email"] == "test@example.com"


def test_signup_rejects_invalid_email(client):
    response = client.post("/signup", json={
        "name": "Test User",
        "email": "invalid-email",
        "password": "password123"
    })
    assert response.status_code == 400


def test_signup_rejects_duplicate_email(client):
    create_user(client)
    response = create_user(client)
    assert response.status_code == 409


def test_password_is_stored_as_hash(client):
    create_user(client)
    user = backend.User.query.filter_by(email="test@example.com").first()
    assert user.password != "TestPassword123"
    assert backend.check_password_hash(user.password, "TestPassword123")


def test_login_accepts_valid_credentials(client):
    create_user(client)
    response = client.post("/login", json={
        "email": "test@example.com",
        "password": "TestPassword123"
    })
    assert response.status_code == 200
    assert "token" in response.get_json()


def test_login_rejects_wrong_password(client):
    create_user(client)
    response = client.post("/login", json={
        "email": "test@example.com",
        "password": "WrongPassword"
    })
    assert response.status_code == 401


def test_current_user_requires_authentication(client):
    response = client.get("/get_current_user")
    assert response.status_code == 401


def test_current_user_accepts_valid_token(client):
    response = create_user(client)
    token = get_token(response)

    current = client.get(
        "/get_current_user",
        headers={"Authorization": f"Bearer {token}"}
    )

    assert current.status_code == 200
    assert current.get_json()["email"] == "test@example.com"


def test_logout_invalidates_session(client):
    response = create_user(client)
    token = get_token(response)
    headers = {"Authorization": f"Bearer {token}"}

    logout = client.post("/logout", headers=headers)
    current = client.get("/get_current_user", headers=headers)

    assert logout.status_code == 200
    assert current.status_code == 401


def test_analyze_requires_authentication(client):
    response = client.post("/analyze", json={"messages": []})
    assert response.status_code == 401


def test_analyze_rejects_invalid_json(client, monkeypatch):
    signup = create_user(client)
    token = get_token(signup)
    monkeypatch.setenv("GROQ_API_KEY", "test-only-key")

    response = client.post(
        "/analyze",
        data="not valid JSON",
        content_type="application/json",
        headers={"Authorization": f"Bearer {token}"}
    )

    assert response.status_code == 400


def test_profile_can_be_updated(client):
    signup = create_user(client)
    user_id = signup.get_json()["user"]["id"]

    response = client.put(f"/profile/{user_id}", json={
        "name": "Updated Researcher",
        "institution": "New University"
    })

    assert response.status_code == 200
    assert response.get_json()["user"]["name"] == "Updated Researcher"


def test_missing_profile_returns_404(client):
    response = client.put("/profile/99999", json={"name": "Nobody"})
    assert response.status_code == 404


def test_analysis_can_be_saved_and_retrieved(client):
    signup = create_user(client)
    user_id = signup.get_json()["user"]["id"]

    saved = client.post("/analyses", json={
        "userId": user_id,
        "protein": {"name": "Test Enzyme", "pdbId": "1ABC"},
        "inputType": "FASTA",
        "results": {"active_sites": {"confidence": 90}}
    })

    assert saved.status_code == 201
    code = saved.get_json()["analysis"]["id"]

    history = client.get(f"/analyses/{user_id}")
    detail = client.get(f"/analyses/detail/{code}")

    assert history.status_code == 200
    assert len(history.get_json()) == 1
    assert detail.status_code == 200
    assert detail.get_json()["protein"]["name"] == "Test Enzyme"


def test_analysis_can_be_deleted(client):
    signup = create_user(client)
    user_id = signup.get_json()["user"]["id"]

    saved = client.post("/analyses", json={
        "userId": user_id,
        "protein": {"name": "Delete Test"},
        "results": {}
    })
    code = saved.get_json()["analysis"]["id"]

    deleted = client.delete(f"/analyses/{code}")
    missing = client.get(f"/analyses/detail/{code}")

    assert deleted.status_code == 200
    assert missing.status_code == 404


def test_saved_protein_can_be_created_and_deleted(client):
    signup = create_user(client)
    user_id = signup.get_json()["user"]["id"]

    saved = client.post("/saved_proteins", json={
        "userId": user_id,
        "name": "Laccase",
        "pdbId": "1ABC",
        "organism": "Test Organism"
    })

    assert saved.status_code == 201
    protein_id = saved.get_json()["id"]

    listed = client.get(f"/saved_proteins/{user_id}")
    deleted = client.delete(f"/saved_proteins/{protein_id}")

    assert len(listed.get_json()) == 1
    assert deleted.status_code == 200


def test_report_can_be_created_and_deleted(client):
    signup = create_user(client)
    user_id = signup.get_json()["user"]["id"]

    saved = client.post("/reports", json={
        "userId": user_id,
        "title": "Enzyme Analysis Report",
        "proteinName": "Laccase",
        "format": "PDF"
    })

    assert saved.status_code == 201
    report_id = saved.get_json()["id"]

    listed = client.get(f"/reports/{user_id}")
    deleted = client.delete(f"/reports/{report_id}")

    assert len(listed.get_json()) == 1
    assert deleted.status_code == 200


def test_dashboard_returns_statistics(client):
    signup = create_user(client)
    user_id = signup.get_json()["user"]["id"]

    response = client.get(f"/dashboard/{user_id}")

    assert response.status_code == 200
    assert response.get_json()["stats"]["analysesCount"] == 0
    assert response.get_json()["stats"]["savedProteinsCount"] == 0
    assert response.get_json()["stats"]["reportsCount"] == 0


def test_dashboard_returns_404_for_missing_user(client):
    response = client.get("/dashboard/99999")
    assert response.status_code == 404
