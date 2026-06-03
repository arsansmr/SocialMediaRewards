import storage

from config import DEFAULT_TASK_STATUS, DEFAULT_LANGUAGE
from ui import t


def test_is_valid_platform():
    assert storage.is_valid_platform("TIKTOK")
    assert storage.is_valid_platform("YOUTUBE")
    assert not storage.is_valid_platform("TWITTER")


def test_normalize_user_entry_str():
    entry = storage.normalize_user_entry("SMR-ABC123")
    assert entry["code"] == "SMR-ABC123"
    assert entry["balance"] == 0
    assert entry["history"] == []
    assert entry["referred_by"] == ""
    assert entry["opened_links"] == []
    assert entry["language"] == DEFAULT_LANGUAGE


def test_generate_random_code_unique():
    users = {"1": {"code": "SMR-12345678"}}
    code = storage.generate_random_code(users)
    assert code != "SMR-12345678"
    assert code.startswith("SMR-")
    assert len(code) == 12


def test_add_user_balance_creates_user(tmp_path):
    storage.USER_DATA_FILE = tmp_path / "user_ids.json"
    if storage.USER_DATA_FILE.exists():
        storage.USER_DATA_FILE.unlink()

    balance = storage.add_user_balance(12345, 5, reason="test", tx_type="manual")
    assert balance == 5

    users = storage.load_user_ids()
    assert str(12345) in users
    assert users[str(12345)]["balance"] == 5
    assert users[str(12345)]["history"][-1]["reason"] == "test"


def test_load_user_ids_invalid_json(tmp_path):
    storage.USER_DATA_FILE = tmp_path / "user_ids.json"
    storage.USER_DATA_FILE.write_text("{ invalid json }", encoding="utf-8")
    assert storage.load_user_ids() == {}


def test_load_task_status_invalid_json(tmp_path):
    storage.TASK_STATUS_FILE = tmp_path / "task_status.json"
    storage.TASK_STATUS_FILE.write_text("{ invalid json }", encoding="utf-8")
    status = storage.load_task_status()
    assert status == DEFAULT_TASK_STATUS


def test_set_user_language_creates_new_user(tmp_path):
    storage.USER_DATA_FILE = tmp_path / "user_ids.json"
    if storage.USER_DATA_FILE.exists():
        storage.USER_DATA_FILE.unlink()

    storage.set_user_language(9876, "EN")
    users = storage.load_user_ids()
    assert users["9876"]["language"] == "EN"


def test_translation_respects_user_language(tmp_path):
    storage.USER_DATA_FILE = tmp_path / "user_ids.json"
    if storage.USER_DATA_FILE.exists():
        storage.USER_DATA_FILE.unlink()

    storage.set_user_language(9999, "EN")
    assert t(9999, "BUTTON_START") == "🏁 Start"
