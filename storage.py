import json
import logging
import secrets
import sqlite3
import string
from datetime import datetime, timedelta
from pathlib import Path
from typing import Any

from config import (
    ADMIN_IDS,
    DATABASE_FILE,
    DEFAULT_LANGUAGE,
    DEFAULT_TASK_STATUS,
    PLATFORMS,
    TASK_STATUS_FILE,
    USER_DATA_FILE,
)

logger = logging.getLogger(__name__)
_initialized_database_files: set[Path] = set()


def _get_database_file() -> Path:
    if USER_DATA_FILE.name != "user_ids.json" or USER_DATA_FILE.parent != Path("."):
        return USER_DATA_FILE.with_suffix(".db").resolve()
    return DATABASE_FILE.resolve()


def _get_db_connection() -> sqlite3.Connection:
    database_file = _get_database_file()
    database_file.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(
        str(database_file),
        timeout=30,
        detect_types=sqlite3.PARSE_DECLTYPES | sqlite3.PARSE_COLNAMES,
        isolation_level=None,
    )
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA journal_mode=WAL;")
    conn.execute("PRAGMA foreign_keys=ON;")
    return conn


def _dict_from_row(row: sqlite3.Row) -> dict[str, Any]:
    return {key: row[key] for key in row.keys()}


def normalize_user_entry(entry: str | dict) -> dict:
    if isinstance(entry, str):
        return {
            "code": entry,
            "balance": 0,
            "history": [],
            "referred_by": "",
            "opened_links": [],
            "redeemed_rewards": [],
            "language": DEFAULT_LANGUAGE,
            "display_name": "",
        }
    return {
        "code": entry.get("code", ""),
        "balance": int(entry.get("balance", 0)),
        "history": entry.get("history", []),
        "referred_by": entry.get("referred_by", ""),
        "opened_links": entry.get("opened_links", []),
        "redeemed_rewards": entry.get("redeemed_rewards", []),
        "language": entry.get("language", DEFAULT_LANGUAGE),
        "display_name": entry.get("display_name", ""),
    }


def initialize_database() -> None:
    database_file = _get_database_file()
    if database_file in _initialized_database_files:
        return

    with _get_db_connection() as conn:
        conn.executescript("""
            CREATE TABLE IF NOT EXISTS users (
                user_id INTEGER PRIMARY KEY,
                code TEXT UNIQUE,
                balance INTEGER NOT NULL DEFAULT 0,
                language TEXT NOT NULL,
                referred_by TEXT,
                display_name TEXT
            );
            CREATE TABLE IF NOT EXISTS history (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                user_id INTEGER NOT NULL,
                amount INTEGER NOT NULL,
                reason TEXT NOT NULL,
                type TEXT NOT NULL,
                timestamp TEXT NOT NULL,
                platform TEXT,
                link TEXT,
                reward_id TEXT,
                FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE CASCADE
            );
            CREATE TABLE IF NOT EXISTS opened_links (
                user_id INTEGER NOT NULL,
                link TEXT NOT NULL,
                PRIMARY KEY(user_id, link),
                FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE CASCADE
            );
            CREATE TABLE IF NOT EXISTS redeemed_rewards (
                user_id INTEGER NOT NULL,
                reward_id TEXT NOT NULL,
                PRIMARY KEY(user_id, reward_id),
                FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE CASCADE
            );
            CREATE TABLE IF NOT EXISTS task_status (
                platform TEXT PRIMARY KEY,
                active INTEGER NOT NULL,
                link TEXT NOT NULL
            );
            CREATE TABLE IF NOT EXISTS meta (
                key TEXT PRIMARY KEY,
                value TEXT NOT NULL
            );
            """)
        for platform, status in DEFAULT_TASK_STATUS.items():
            conn.execute(
                "INSERT OR IGNORE INTO task_status (platform, active, link) VALUES (?, ?, ?)",
                (platform, int(status["active"]), status["link"]),
            )
        if not _legacy_migration_done(conn):
            _migrate_legacy_json(conn)
            conn.execute(
                "INSERT OR REPLACE INTO meta (key, value) VALUES (?, ?)",
                ("legacy_migrated", "1"),
            )
        conn.commit()

    _initialized_database_files.add(database_file)


def _legacy_migration_done(conn: sqlite3.Connection) -> bool:
    row = conn.execute("SELECT value FROM meta WHERE key = ?", ("legacy_migrated",)).fetchone()
    return bool(row and row["value"] == "1")


def _migrate_legacy_json(conn: sqlite3.Connection) -> None:
    migrated = False

    if USER_DATA_FILE.exists():
        try:
            with USER_DATA_FILE.open("r", encoding="utf-8") as file:
                raw_users = json.load(file)
            for user_id_str, entry in raw_users.items():
                user_data = normalize_user_entry(entry)
                user_id = int(user_id_str)
                conn.execute(
                    "INSERT OR IGNORE INTO users (user_id, code, balance, language, referred_by, display_name) VALUES (?, ?, ?, ?, ?, ?)",
                    (
                        user_id,
                        user_data["code"],
                        user_data["balance"],
                        user_data["language"],
                        user_data.get("referred_by", ""),
                        user_data.get("display_name", ""),
                    ),
                )
                for link in user_data.get("opened_links", []):
                    conn.execute(
                        "INSERT OR IGNORE INTO opened_links (user_id, link) VALUES (?, ?)",
                        (user_id, link),
                    )
                for reward_id in user_data.get("redeemed_rewards", []):
                    conn.execute(
                        "INSERT OR IGNORE INTO redeemed_rewards (user_id, reward_id) VALUES (?, ?)",
                        (user_id, reward_id),
                    )
                for record in user_data.get("history", []):
                    conn.execute(
                        "INSERT INTO history (user_id, amount, reason, type, timestamp, platform, link, reward_id) VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
                        (
                            user_id,
                            int(record.get("amount", 0)),
                            record.get("reason", ""),
                            record.get("type", "manual"),
                            (
                                record.get(
                                    "timestamp",
                                    datetime.now().strftime("%Y-%m-%d %H:%M"),
                                )
                                if not record.get("timestamp")
                                else record.get("timestamp")
                            ),
                            record.get("platform"),
                            record.get("link"),
                            record.get("reward_id"),
                        ),
                    )
            migrated = True
        except Exception as exc:
            logger.warning("Legacy user JSON migration failed: %s", exc)

    if TASK_STATUS_FILE.exists():
        try:
            with TASK_STATUS_FILE.open("r", encoding="utf-8") as file:
                raw_status = json.load(file)
            for platform, data in raw_status.items():
                if platform not in DEFAULT_TASK_STATUS:
                    continue
                conn.execute(
                    "INSERT OR REPLACE INTO task_status (platform, active, link) VALUES (?, ?, ?)",
                    (
                        platform,
                        int(bool(data.get("active", False))),
                        data.get("link", ""),
                    ),
                )
            migrated = True
        except Exception as exc:
            logger.warning("Legacy task status JSON migration failed: %s", exc)

    if migrated:
        conn.commit()


def _fetch_user(user_id: int) -> dict[str, Any] | None:
    initialize_database()
    with _get_db_connection() as conn:
        row = conn.execute("SELECT * FROM users WHERE user_id = ?", (user_id,)).fetchone()
        if row is None:
            return None
        user = _dict_from_row(row)
        user["opened_links"] = [
            r["link"] for r in conn.execute("SELECT link FROM opened_links WHERE user_id = ?", (user_id,))
        ]
        user["redeemed_rewards"] = [
            r["reward_id"]
            for r in conn.execute(
                "SELECT reward_id FROM redeemed_rewards WHERE user_id = ?",
                (user_id,),
            )
        ]
        user["history"] = [
            dict(r)
            for r in conn.execute(
                "SELECT amount, reason, type, timestamp, platform, link, reward_id FROM history WHERE user_id = ? ORDER BY id DESC",
                (user_id,),
            )
        ]
        return user


def get_user(user_id: int) -> dict[str, Any] | None:
    return _fetch_user(user_id)


def user_exists(user_id: int) -> bool:
    return _fetch_user(user_id) is not None


def _ensure_user_exists(user_id: int) -> None:
    initialize_database()
    if _fetch_user(user_id) is None:
        code = generate_random_code({})
        with _get_db_connection() as conn:
            conn.execute(
                "INSERT INTO users (user_id, code, balance, language, referred_by, display_name) VALUES (?, ?, 0, ?, '', '')",
                (user_id, code, DEFAULT_LANGUAGE),
            )
            conn.commit()


def get_user_language(user_id: int | None) -> str:
    if user_id is None:
        return DEFAULT_LANGUAGE
    user = _fetch_user(user_id)
    return user.get("language", DEFAULT_LANGUAGE) if user else DEFAULT_LANGUAGE


def set_user_language(user_id: int, language_code: str) -> None:
    if language_code not in {"EN", "UR", "FA"}:
        language_code = DEFAULT_LANGUAGE
    initialize_database()
    _ensure_user_exists(user_id)
    with _get_db_connection() as conn:
        conn.execute(
            "UPDATE users SET language = ? WHERE user_id = ?",
            (language_code, user_id),
        )
        conn.commit()


def save_user_ids(data: dict[str, dict]) -> None:
    USER_DATA_FILE.parent.mkdir(parents=True, exist_ok=True)
    with USER_DATA_FILE.open("w", encoding="utf-8") as file:
        json.dump(data, file, ensure_ascii=False, indent=2)

    initialize_database()
    with _get_db_connection() as conn:
        conn.execute("DELETE FROM history")
        conn.execute("DELETE FROM opened_links")
        conn.execute("DELETE FROM redeemed_rewards")
        conn.execute("DELETE FROM users")
        for user_id_str, entry in data.items():
            user_id = int(user_id_str)
            user_data = normalize_user_entry(entry)
            conn.execute(
                "INSERT INTO users (user_id, code, balance, language, referred_by, display_name) VALUES (?, ?, ?, ?, ?, ?)",
                (
                    user_id,
                    user_data["code"],
                    int(user_data["balance"]),
                    user_data["language"],
                    user_data.get("referred_by", ""),
                    user_data.get("display_name", ""),
                ),
            )
            for link in user_data.get("opened_links", []):
                conn.execute(
                    "INSERT OR IGNORE INTO opened_links (user_id, link) VALUES (?, ?)",
                    (user_id, link),
                )
            for reward_id in user_data.get("redeemed_rewards", []):
                conn.execute(
                    "INSERT OR IGNORE INTO redeemed_rewards (user_id, reward_id) VALUES (?, ?)",
                    (user_id, reward_id),
                )
            for record in user_data.get("history", []):
                conn.execute(
                    "INSERT INTO history (user_id, amount, reason, type, timestamp, platform, link, reward_id) VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
                    (
                        user_id,
                        int(record.get("amount", 0)),
                        record.get("reason", ""),
                        record.get("type", "manual"),
                        (
                            record.get(
                                "timestamp",
                                datetime.now().strftime("%Y-%m-%d %H:%M"),
                            )
                            if not record.get("timestamp")
                            else record.get("timestamp")
                        ),
                        record.get("platform"),
                        record.get("link"),
                        record.get("reward_id"),
                    ),
                )
        conn.commit()


def load_user_ids() -> dict[str, dict]:
    initialize_database()
    with _get_db_connection() as conn:
        rows = conn.execute("SELECT * FROM users").fetchall()
        users: dict[str, dict] = {}
        for row in rows:
            user_id = row["user_id"]
            user = _dict_from_row(row)
            user["opened_links"] = [
                r["link"]
                for r in conn.execute(
                    "SELECT link FROM opened_links WHERE user_id = ?",
                    (user_id,),
                )
            ]
            user["redeemed_rewards"] = [
                r["reward_id"]
                for r in conn.execute(
                    "SELECT reward_id FROM redeemed_rewards WHERE user_id = ?",
                    (user_id,),
                )
            ]
            user["history"] = [
                dict(r)
                for r in conn.execute(
                    "SELECT amount, reason, type, timestamp, platform, link, reward_id FROM history WHERE user_id = ? ORDER BY id DESC",
                    (user_id,),
                )
            ]
            users[str(user_id)] = user
        return users


def generate_random_code(users: dict[str, dict]) -> str:
    existing_codes = {value.get("code") for value in users.values()}
    alphabet = string.ascii_uppercase + string.digits
    while True:
        code_body = "".join(secrets.choice(alphabet) for _ in range(8))
        code = f"SMR-{code_body}"
        if code not in existing_codes:
            return code


def find_user_id_by_code(code: str) -> int | None:
    initialize_database()
    with _get_db_connection() as conn:
        row = conn.execute("SELECT user_id FROM users WHERE code = ?", (code,)).fetchone()
        return int(row["user_id"]) if row else None


def get_or_create_user_code(
    user_id: int,
    referrer_code: str | None = None,
    display_name: str | None = None,
    language: str | None = None,
) -> str:
    initialize_database()
    existing_user = _fetch_user(user_id)
    if existing_user:
        return existing_user["code"]

    existing_users = load_user_ids()
    if is_admin(user_id):
        admin_code = "SMR-001"
        code = (
            admin_code
            if all(value.get("code") != admin_code for value in existing_users.values())
            else generate_random_code(existing_users)
        )
    else:
        code = generate_random_code(existing_users)

    referred_by = ""
    if referrer_code:
        inviter_id = find_user_id_by_code(referrer_code)
        if inviter_id is not None and inviter_id != user_id:
            referred_by = referrer_code

    lang = language if language in {"EN", "UR", "FA"} else DEFAULT_LANGUAGE
    with _get_db_connection() as conn:
        conn.execute(
            "INSERT INTO users (user_id, code, balance, language, referred_by, display_name) VALUES (?, ?, 0, ?, ?, ?)",
            (user_id, code, lang, referred_by, display_name or ""),
        )
        conn.commit()

    if referred_by:
        inviter_id = find_user_id_by_code(referrer_code)
        if inviter_id is not None:
            add_user_balance(inviter_id, 3, reason="دعوت موفق", tx_type="invite")

    return code


def load_task_status() -> dict[str, dict[str, str | bool]]:
    initialize_database()
    with _get_db_connection() as conn:
        rows = conn.execute("SELECT * FROM task_status").fetchall()
        status: dict[str, dict[str, str | bool]] = {}
        for row in rows:
            status[row["platform"]] = {
                "active": bool(row["active"]),
                "link": row["link"],
            }
        for platform, default in DEFAULT_TASK_STATUS.items():
            status.setdefault(platform, default.copy())
        return status


def save_task_status(data: dict[str, dict[str, str | bool]]) -> None:
    TASK_STATUS_FILE.parent.mkdir(parents=True, exist_ok=True)
    with TASK_STATUS_FILE.open("w", encoding="utf-8") as file:
        json.dump(data, file, ensure_ascii=False, indent=2)

    initialize_database()
    with _get_db_connection() as conn:
        for platform, status in data.items():
            conn.execute(
                "INSERT OR REPLACE INTO task_status (platform, active, link) VALUES (?, ?, ?)",
                (
                    platform,
                    int(bool(status.get("active", False))),
                    status.get("link", ""),
                ),
            )
        conn.commit()


def has_opened_link(user_id: int, link: str) -> bool:
    if not link:
        return False
    initialize_database()
    row = (
        _get_db_connection()
        .execute(
            "SELECT 1 FROM opened_links WHERE user_id = ? AND link = ?",
            (user_id, link),
        )
        .fetchone()
    )
    return row is not None


def mark_link_opened(user_id: int, link: str) -> None:
    if not link:
        return
    initialize_database()
    _ensure_user_exists(user_id)
    with _get_db_connection() as conn:
        conn.execute(
            "INSERT OR IGNORE INTO opened_links (user_id, link) VALUES (?, ?)",
            (user_id, link),
        )
        conn.commit()


def has_completed_link(user_id: int, link: str) -> bool:
    if not link:
        return False
    initialize_database()
    row = (
        _get_db_connection()
        .execute(
            "SELECT 1 FROM history WHERE user_id = ? AND type = 'daily' AND link = ?",
            (user_id, link),
        )
        .fetchone()
    )
    return row is not None


def has_redeemed_reward(user_id: int, reward_id: str) -> bool:
    initialize_database()
    row = (
        _get_db_connection()
        .execute(
            "SELECT 1 FROM redeemed_rewards WHERE user_id = ? AND reward_id = ?",
            (user_id, reward_id),
        )
        .fetchone()
    )
    return row is not None


def redeem_reward(user_id: int, reward_id: str, amount: int, reason: str = "Redeemed reward") -> int:
    initialize_database()
    _ensure_user_exists(user_id)
    with _get_db_connection() as conn:
        row = conn.execute("SELECT balance FROM users WHERE user_id = ?", (user_id,)).fetchone()
        if not row:
            raise ValueError("User not found")
        balance = int(row["balance"])
        if reward_id and has_redeemed_reward(user_id, reward_id):
            raise ValueError("Reward already redeemed")
        if balance < amount:
            raise ValueError("Insufficient balance")
        conn.execute(
            "UPDATE users SET balance = balance - ? WHERE user_id = ?",
            (amount, user_id),
        )
        conn.execute(
            "INSERT OR IGNORE INTO redeemed_rewards (user_id, reward_id) VALUES (?, ?)",
            (user_id, reward_id),
        )
        conn.execute(
            "INSERT INTO history (user_id, amount, reason, type, timestamp, reward_id) VALUES (?, ?, ?, ?, ?, ?)",
            (
                user_id,
                -amount,
                reason,
                "redeem",
                datetime.now().strftime("%Y-%m-%d %H:%M"),
                reward_id,
            ),
        )
        conn.commit()
        new_balance = conn.execute("SELECT balance FROM users WHERE user_id = ?", (user_id,)).fetchone()["balance"]
        return int(new_balance)


def add_user_balance(
    user_id: int,
    amount: int,
    reason: str = "تکمیل فعالیت",
    tx_type: str = "manual",
    platform: str | None = None,
    link: str | None = None,
) -> int:
    initialize_database()
    _ensure_user_exists(user_id)
    with _get_db_connection() as conn:
        conn.execute(
            "UPDATE users SET balance = balance + ? WHERE user_id = ?",
            (amount, user_id),
        )
        conn.execute(
            "INSERT INTO history (user_id, amount, reason, type, timestamp, platform, link) VALUES (?, ?, ?, ?, ?, ?, ?)",
            (
                user_id,
                amount,
                reason,
                tx_type,
                datetime.now().strftime("%Y-%m-%d %H:%M"),
                platform,
                link,
            ),
        )
        conn.commit()
        row = conn.execute("SELECT balance FROM users WHERE user_id = ?", (user_id,)).fetchone()
        return int(row["balance"])


def convert_points_to_mobile_credit(
    user_id: int,
    amount: int,
    phone_number: str,
    country: str,
    operator: str,
) -> int:
    if amount <= 0:
        raise ValueError("Amount must be greater than zero")

    initialize_database()
    _ensure_user_exists(user_id)
    with _get_db_connection() as conn:
        row = conn.execute("SELECT balance FROM users WHERE user_id = ?", (user_id,)).fetchone()
        if not row:
            raise ValueError("User not found")
        balance = int(row["balance"])
        if balance < amount:
            raise ValueError("Insufficient balance")

        conn.execute(
            "UPDATE users SET balance = balance - ? WHERE user_id = ?",
            (amount, user_id),
        )
        conn.execute(
            "INSERT INTO history (user_id, amount, reason, type, timestamp, platform, link) VALUES (?, ?, ?, ?, ?, ?, ?)",
            (
                user_id,
                -amount,
                f"Mobile top-up to {phone_number} via {operator} in {country}",
                "mobile_topup",
                datetime.now().strftime("%Y-%m-%d %H:%M"),
                operator,
                phone_number,
            ),
        )
        conn.commit()
        new_balance = conn.execute("SELECT balance FROM users WHERE user_id = ?", (user_id,)).fetchone()
        return int(new_balance["balance"])


def get_user_balance(user_id: int) -> int:
    initialize_database()
    row = _get_db_connection().execute("SELECT balance FROM users WHERE user_id = ?", (user_id,)).fetchone()
    return int(row["balance"]) if row else 0


def calculate_period_total(user_id: int, days: int) -> int:
    initialize_database()
    cutoff = datetime.now() - timedelta(days=days)
    with _get_db_connection() as conn:
        rows = conn.execute(
            "SELECT amount FROM history WHERE user_id = ? AND timestamp >= ?",
            (user_id, cutoff.strftime("%Y-%m-%d %H:%M")),
        ).fetchall()
    return sum(int(r["amount"]) for r in rows)


def get_today_total(user_id: int) -> int:
    initialize_database()
    today = datetime.now().strftime("%Y-%m-%d")
    with _get_db_connection() as conn:
        rows = conn.execute(
            "SELECT amount FROM history WHERE user_id = ? AND substr(timestamp, 1, 10) = ?",
            (user_id, today),
        ).fetchall()
    return sum(int(r["amount"]) for r in rows)


def get_highest_transaction(user_id: int) -> dict | None:
    initialize_database()
    with _get_db_connection() as conn:
        row = conn.execute(
            "SELECT * FROM history WHERE user_id = ? ORDER BY amount DESC LIMIT 1",
            (user_id,),
        ).fetchone()
        return _dict_from_row(row) if row else None


def count_referrals(user_id: int) -> int:
    initialize_database()
    user = _fetch_user(user_id)
    if not user:
        return 0
    code = user.get("code", "")
    row = (
        _get_db_connection()
        .execute(
            "SELECT COUNT(1) as total FROM users WHERE referred_by = ?",
            (code,),
        )
        .fetchone()
    )
    return int(row["total"]) if row else 0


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
