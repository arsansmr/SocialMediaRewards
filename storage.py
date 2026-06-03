import json
import logging
import os
import secrets
import string
from datetime import datetime, timedelta

from config import (
    ADMIN_IDS,
    DEFAULT_LANGUAGE,
    DEFAULT_TASK_STATUS,
    PLATFORMS,
    TASK_STATUS_FILE,
    USER_DATA_FILE,
)

logger = logging.getLogger(__name__)


def normalize_user_entry(entry: str | dict) -> dict:
    if isinstance(entry, str):
        return {
            "code": entry,
            "balance": 0,
            "history": [],
            "referred_by": "",
            "opened_links": [],
            "language": DEFAULT_LANGUAGE,
        }
    return {
        "code": entry.get("code", ""),
        "balance": int(entry.get("balance", 0)),
        "history": entry.get("history", []),
        "referred_by": entry.get("referred_by", ""),
        "opened_links": entry.get("opened_links", []),
        "redeemed_rewards": entry.get("redeemed_rewards", []),
        "language": entry.get("language", DEFAULT_LANGUAGE),
    }


def get_user_language(user_id: int | None) -> str:
    if user_id is None:
        return DEFAULT_LANGUAGE
    users = load_user_ids()
    return users.get(str(user_id), {}).get("language", DEFAULT_LANGUAGE)


def set_user_language(user_id: int, language_code: str) -> None:
    if language_code not in {"EN", "UR", "FA"}:
        language_code = DEFAULT_LANGUAGE
    users = load_user_ids()
    key = str(user_id)
    if key not in users:
        users[key] = {
            "code": generate_random_code(users),
            "balance": 0,
            "history": [],
            "referred_by": "",
            "opened_links": [],
            "language": language_code,
        }
    else:
        users[key]["language"] = language_code
    save_user_ids(users)


def load_user_ids() -> dict[str, dict]:
    if not USER_DATA_FILE.exists():
        return {}
    try:
        with USER_DATA_FILE.open("r", encoding="utf-8") as file:
            raw = json.load(file)
            return {key: normalize_user_entry(value) for key, value in raw.items()}
    except (json.JSONDecodeError, ValueError):
        logger.warning("Invalid user data stored; loading fresh data.")
        return {}


def save_user_ids(data: dict[str, dict]) -> None:
    tmp_path = USER_DATA_FILE.with_suffix('.tmp')
    tmp_path.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    try:
        # atomic replace
        os.replace(str(tmp_path), str(USER_DATA_FILE))
    except Exception:
        # best-effort fallback
        USER_DATA_FILE.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")


def generate_random_code(users: dict[str, dict]) -> str:
    existing_codes = {value.get("code") for value in users.values()}
    alphabet = string.ascii_uppercase + string.digits
    while True:
        code_body = "".join(secrets.choice(alphabet) for _ in range(8))
        code = f"SMR-{code_body}"
        if code not in existing_codes:
            return code


def find_user_id_by_code(code: str) -> int | None:
    users = load_user_ids()
    for user_id, data in users.items():
        if data.get("code") == code:
            return int(user_id)
    return None


def get_or_create_user_code(user_id: int, referrer_code: str | None = None) -> str:
    users = load_user_ids()
    key = str(user_id)
    if key in users:
        return users[key]["code"]

    if is_admin(user_id):
        admin_code = "SMR-001"
        if any(value.get("code") == admin_code for value in users.values()):
            code = generate_random_code(users)
        else:
            code = admin_code
    else:
        code = generate_random_code(users)

    users[key] = {
        "code": code,
        "balance": 0,
        "history": [],
        "referred_by": referrer_code or "",
        "opened_links": [],
        "redeemed_rewards": [],
        "language": DEFAULT_LANGUAGE,
    }
    save_user_ids(users)

    if referrer_code:
        inviter_id = find_user_id_by_code(referrer_code)
        if inviter_id is not None and inviter_id != user_id:
            add_user_balance(inviter_id, 3, reason="دعوت موفق", tx_type="invite")
    return code


def load_task_status() -> dict[str, dict[str, str | bool]]:
    if not TASK_STATUS_FILE.exists():
        save_task_status(DEFAULT_TASK_STATUS)
    try:
        with TASK_STATUS_FILE.open("r", encoding="utf-8") as file:
            data = json.load(file)
            status = {
                key: {
                    "active": bool(value.get("active", False)),
                    "link": value.get("link", ""),
                }
                for key, value in data.items()
            }
            for platform in DEFAULT_TASK_STATUS:
                status.setdefault(platform, DEFAULT_TASK_STATUS[platform].copy())
            return status
    except (json.JSONDecodeError, ValueError):
        logger.warning("Invalid task status data; using default values.")
        return {key: value.copy() for key, value in DEFAULT_TASK_STATUS.items()}


def save_task_status(data: dict[str, dict[str, str | bool]]) -> None:
    tmp_path = TASK_STATUS_FILE.with_suffix('.tmp')
    tmp_path.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    try:
        os.replace(str(tmp_path), str(TASK_STATUS_FILE))
    except Exception:
        TASK_STATUS_FILE.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")


def has_opened_link(user_id: int, link: str) -> bool:
    if not link:
        return False
    user = load_user_ids().get(str(user_id))
    return bool(user and link in user.get("opened_links", []))


def mark_link_opened(user_id: int, link: str) -> None:
    if not link:
        return
    users = load_user_ids()
    key = str(user_id)
    if key not in users:
        get_or_create_user_code(user_id)
        users = load_user_ids()
    user = users[key]
    opened_links = user.setdefault("opened_links", [])
    if link not in opened_links:
        opened_links.append(link)
        save_user_ids(users)


def has_completed_link(user_id: int, link: str) -> bool:
    if not link:
        return False
    user = load_user_ids().get(str(user_id))
    if not user:
        return False
    return any(
        item.get("type") == "daily" and item.get("link") == link
        for item in user.get("history", [])
    )


def has_redeemed_reward(user_id: int, reward_id: str) -> bool:
    user = load_user_ids().get(str(user_id))
    if not user:
        return False
    return reward_id in user.get("redeemed_rewards", [])


def redeem_reward(user_id: int, reward_id: str, amount: int, reason: str = "Redeemed reward") -> int:
    users = load_user_ids()
    key = str(user_id)
    if key not in users:
        get_or_create_user_code(user_id)
        users = load_user_ids()
    entry = users[key]
    redeemed = entry.setdefault("redeemed_rewards", [])
    if reward_id in redeemed:
        raise ValueError("Reward already redeemed")
    if entry.get("balance", 0) < amount:
        raise ValueError("Insufficient balance")
    entry["balance"] -= amount
    redeemed.append(reward_id)
    record = {
        "amount": -amount,
        "reason": reason,
        "type": "redeem",
        "timestamp": datetime.now().strftime("%Y-%m-%d %H:%M"),
    }
    if reward_id:
        record["reward_id"] = reward_id
    entry.setdefault("history", []).append(record)
    save_user_ids(users)
    return entry["balance"]


def add_user_balance(user_id: int, amount: int, reason: str = "تکمیل فعالیت", tx_type: str = "manual", platform: str | None = None, link: str | None = None) -> int:
    users = load_user_ids()
    key = str(user_id)
    if key not in users:
        get_or_create_user_code(user_id)
        users = load_user_ids()
    entry = users[key]
    entry["balance"] += amount
    record = {
        "amount": amount,
        "reason": reason,
        "type": tx_type,
        "timestamp": datetime.now().strftime("%Y-%m-%d %H:%M"),
    }
    if platform:
        record["platform"] = platform
    if link:
        record["link"] = link
    entry.setdefault("history", []).append(record)
    save_user_ids(users)
    return entry["balance"]


def get_user_balance(user_id: int) -> int:
    users = load_user_ids()
    return users.get(str(user_id), {}).get("balance", 0)


def calculate_period_total(user_id: int, days: int) -> int:
    users = load_user_ids()
    user = users.get(str(user_id))
    if not user:
        return 0

    cutoff = datetime.now() - timedelta(days=days)
    total = 0
    for item in user.get("history", []):
        timestamp = item.get("timestamp")
        if not timestamp:
            continue
        try:
            item_time = datetime.strptime(timestamp, "%Y-%m-%d %H:%M")
        except ValueError:
            continue
        if item_time >= cutoff:
            total += item.get("amount", 0)
    return total


def get_today_total(user_id: int) -> int:
    users = load_user_ids()
    user = users.get(str(user_id))
    if not user:
        return 0

    now = datetime.now()
    total = 0
    for item in user.get("history", []):
        timestamp = item.get("timestamp")
        if not timestamp:
            continue
        try:
            item_time = datetime.strptime(timestamp, "%Y-%m-%d %H:%M")
        except ValueError:
            continue
        if item_time.date() == now.date():
            total += item.get("amount", 0)
    return total


def get_highest_transaction(user_id: int) -> dict | None:
    users = load_user_ids()
    user = users.get(str(user_id))
    if not user:
        return None

    history = user.get("history", [])
    if not history:
        return None

    return max(history, key=lambda item: item.get("amount", 0))


def count_referrals(user_id: int) -> int:
    users = load_user_ids()
    user = users.get(str(user_id))
    if not user:
        return 0
    code = user.get("code", "")
    return sum(1 for data in users.values() if data.get("referred_by") == code)


def is_admin(user_id: int | None) -> bool:
    return user_id is not None and user_id in ADMIN_IDS


def is_valid_platform(platform_key: str) -> bool:
    return platform_key in PLATFORMS


def set_task_for_platform(platform_key: str, link: str) -> None:
    status = load_task_status()
    status[platform_key] = {"active": True, "link": link}
    save_task_status(status)


def clear_task_for_platform(platform_key: str) -> None:
    status = load_task_status()
    status[platform_key] = {"active": False, "link": ""}
    save_task_status(status)
