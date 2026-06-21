from pathlib import Path

from fastapi.testclient import TestClient

import config
import storage
from mobile_api import REWARD_OFFERS, TASK_REWARD_POINTS, app


def setup_temp_files(tmp_path: Path) -> None:
    storage.USER_DATA_FILE = tmp_path / "user_ids.json"
    storage.TASK_STATUS_FILE = tmp_path / "task_status.json"
    if storage.USER_DATA_FILE.exists():
        storage.USER_DATA_FILE.unlink()
    if storage.TASK_STATUS_FILE.exists():
        storage.TASK_STATUS_FILE.unlink()


client = TestClient(app)


def test_api_status():
    response = client.get("/api/v1/status")
    assert response.status_code == 200
    assert response.json() == {
        "status": "ok",
        "message": "SocialMediaRewards API is running",
    }


def test_api_requires_api_key_when_it_is_configured(monkeypatch, tmp_path: Path):
    monkeypatch.setattr(config, "API_KEY", "test-api-key")
    setup_temp_files(tmp_path)

    response = client.get("/api/v1/status")
    assert response.status_code == 401
    assert response.json()["detail"] == "Unauthorized"

    response = client.get("/api/v1/status", headers={config.API_KEY_HEADER: "test-api-key"})
    assert response.status_code == 200


def test_register_and_get_profile(tmp_path: Path):
    setup_temp_files(tmp_path)
    user_id = 12345

    response = client.post(f"/api/v1/users/{user_id}/register")
    assert response.status_code == 200
    payload = response.json()
    assert payload["user_id"] == user_id
    assert payload["code"].startswith("SMR-")

    profile_response = client.get(f"/api/v1/users/{user_id}/profile")
    assert profile_response.status_code == 200
    profile = profile_response.json()
    assert profile["user_id"] == user_id
    assert profile["code"] == payload["code"]
    assert profile["balance"] == 0
    assert profile["language"] == "FA"


def test_register_with_display_name_and_language(tmp_path: Path):
    setup_temp_files(tmp_path)
    user_id = 98765

    response = client.post(
        f"/api/v1/users/{user_id}/register",
        json={
            "display_name": "Ali",
            "language": "EN",
            "referrer_code": "",
        },
    )
    assert response.status_code == 200
    payload = response.json()
    assert payload["user_id"] == user_id

    profile_response = client.get(f"/api/v1/users/{user_id}/profile")
    assert profile_response.status_code == 200
    profile = profile_response.json()
    assert profile["display_name"] == "Ali"
    assert profile["language"] == "EN"


def test_register_with_referrer_code_query_param(tmp_path: Path):
    setup_temp_files(tmp_path)
    inviter_id = 1000
    invitee_id = 1001

    client.post(f"/api/v1/users/{inviter_id}/register")
    inviter_code = storage.load_user_ids()[str(inviter_id)]["code"]

    response = client.post(f"/api/v1/users/{invitee_id}/register?referrer_code={inviter_code}")
    assert response.status_code == 200

    users = storage.load_user_ids()
    assert users[str(invitee_id)]["referred_by"] == inviter_code
    assert storage.get_user_balance(inviter_id) == 3


def test_set_user_language(tmp_path: Path):
    setup_temp_files(tmp_path)
    user_id = 54321

    client.post(f"/api/v1/users/{user_id}/register")
    response = client.post(f"/api/v1/users/{user_id}/language", json={"language": "UR"})
    assert response.status_code == 200
    assert response.json() == {"user_id": user_id, "language": "UR"}

    profile_response = client.get(f"/api/v1/users/{user_id}/profile")
    assert profile_response.status_code == 200
    assert profile_response.json()["language"] == "UR"


def test_open_and_complete_task(tmp_path: Path):
    setup_temp_files(tmp_path)
    user_id = 111

    client.post(f"/api/v1/users/{user_id}/register")
    storage.save_task_status({"TIKTOK": {"active": True, "link": "https://example.com/tiktok"}})

    open_response = client.post(
        f"/api/v1/users/{user_id}/tasks/open",
        json={"platform": "TIKTOK"},
    )
    assert open_response.status_code == 200
    assert open_response.json()["opened"] is True
    assert open_response.json()["link"] == "https://example.com/tiktok"

    complete_response = client.post(
        f"/api/v1/users/{user_id}/tasks/complete",
        json={"platform": "TIKTOK"},
    )
    assert complete_response.status_code == 200
    assert complete_response.json()["success"] is True
    assert complete_response.json()["balance"] == TASK_REWARD_POINTS


def test_redeem_reward(tmp_path: Path):
    setup_temp_files(tmp_path)
    user_id = 222

    client.post(f"/api/v1/users/{user_id}/register")
    reward = REWARD_OFFERS[0]
    storage.add_user_balance(user_id, reward.cost, reason="topup", tx_type="manual")

    response = client.post(
        f"/api/v1/users/{user_id}/rewards/redeem",
        json={"reward_id": reward.id},
    )
    assert response.status_code == 200
    redeemed = response.json()
    assert redeemed["redeemed"] is True
    assert redeemed["balance"] == 0
    assert redeemed["user_id"] == user_id
    assert redeemed["reward_id"] == reward.id


def test_mobile_topup_conversion(tmp_path: Path):
    setup_temp_files(tmp_path)
    user_id = 333

    client.post(f"/api/v1/users/{user_id}/register")
    storage.add_user_balance(user_id, 1000, reason="initial load", tx_type="manual")

    response = client.post(
        f"/api/v1/users/{user_id}/mobile-topup",
        json={
            "amount": 500,
            "phone_number": "+93700123456",
            "country": "AF",
            "operator": "Etisalat",
        },
    )
    assert response.status_code == 200
    payload = response.json()
    assert payload["user_id"] == user_id
    assert payload["amount"] == 500
    assert payload["phone_number"] == "+93700123456"
    assert payload["country"] == "AF"
    assert payload["operator"] == "Etisalat"
    assert payload["balance"] == 500


def test_mobile_topup_requires_minimum_amount(tmp_path: Path):
    setup_temp_files(tmp_path)
    user_id = 334

    client.post(f"/api/v1/users/{user_id}/register")
    storage.add_user_balance(user_id, 500, reason="initial load", tx_type="manual")

    response = client.post(
        f"/api/v1/users/{user_id}/mobile-topup",
        json={
            "amount": 50,
            "phone_number": "+93700123456",
            "country": "AF",
            "operator": "Etisalat",
        },
    )
    assert response.status_code == 400
    assert response.json()["detail"] == "Amount must be at least 100 points"


def test_mobile_topup_validates_phone_number_and_operator(tmp_path: Path):
    setup_temp_files(tmp_path)
    user_id = 335

    client.post(f"/api/v1/users/{user_id}/register")
    storage.add_user_balance(user_id, 1000, reason="initial load", tx_type="manual")

    response = client.post(
        f"/api/v1/users/{user_id}/mobile-topup",
        json={
            "amount": 500,
            "phone_number": "93700123456",
            "country": "AF",
            "operator": "Etisalat",
        },
    )
    assert response.status_code == 400
    assert "Phone number" in response.json()["detail"]

    response = client.post(
        f"/api/v1/users/{user_id}/mobile-topup",
        json={
            "amount": 500,
            "phone_number": "+93700123456",
            "country": "AF",
            "operator": "InvalidOperator",
        },
    )
    assert response.status_code == 400
    assert response.json()["detail"] == "Invalid operator for selected country"
