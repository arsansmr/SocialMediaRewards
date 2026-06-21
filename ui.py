from telegram import InlineKeyboardButton, InlineKeyboardMarkup

from config import (
    DEFAULT_LANGUAGE,
    DEFAULT_TASK_STATUS,
    PLATFORMS,
    PLATFORM_LABELS,
    TRANSACTION_TYPE_LABELS,
    TRANSLATIONS,
)
from storage import (
    count_referrals,
    get_user_language,
    has_completed_link,
    has_opened_link,
    is_admin,
    load_task_status,
    load_user_ids,
)


def t(user_id: int | None, key: str, **kwargs) -> str:
    language = get_user_language(user_id)
    text = TRANSLATIONS.get(language, TRANSLATIONS[DEFAULT_LANGUAGE]).get(
        key,
        TRANSLATIONS[DEFAULT_LANGUAGE].get(key, ""),
    )
    return text.format(**kwargs) if kwargs else text


def get_platform_label(platform_key: str, user_id: int | None = None) -> str:
    return PLATFORM_LABELS.get(platform_key, {}).get(get_user_language(user_id), platform_key)


def build_score_keyboard(user_id: int | None) -> InlineKeyboardMarkup:
    return InlineKeyboardMarkup(
        [
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_HISTORY_ALL"),
                    callback_data="SHOW_HISTORY",
                ),
                InlineKeyboardButton(
                    t(user_id, "BUTTON_VIEW_BALANCE"),
                    callback_data="VIEW_BALANCE",
                ),
            ],
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_MONTHLY_TOTAL"),
                    callback_data="MONTHLY_TOTAL",
                ),
                InlineKeyboardButton(
                    t(user_id, "BUTTON_WEEKLY_TOTAL"),
                    callback_data="WEEKLY_TOTAL",
                ),
            ],
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_MOST_EARNED"),
                    callback_data="MOST_EARNED",
                ),
                InlineKeyboardButton(
                    t(user_id, "BUTTON_TODAY_REWARD"),
                    callback_data="TODAY_REWARD",
                ),
            ],
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_BACK_TO_MENU"),
                    callback_data="BACK_TO_MENU",
                )
            ],
        ]
    )


def build_main_keyboard(user_id: int | None) -> InlineKeyboardMarkup:
    buttons = [
        [
            InlineKeyboardButton(t(user_id, "BUTTON_START"), callback_data="START"),
            InlineKeyboardButton(t(user_id, "BUTTON_HELP"), callback_data="HELP"),
            InlineKeyboardButton(t(user_id, "BUTTON_SCORE"), callback_data="SCORE"),
        ],
        [
            InlineKeyboardButton(t(user_id, "BUTTON_DAILY_TASKS"), callback_data="DAILY_TASKS"),
            InlineKeyboardButton(t(user_id, "BUTTON_INVITE_LINK"), callback_data="INVITE_LINK"),
            InlineKeyboardButton(t(user_id, "BUTTON_LANGUAGE"), callback_data="LANGUAGE"),
        ],
        [InlineKeyboardButton(t(user_id, "BUTTON_PROFILE"), callback_data="PROFILE")],
    ]
    if is_admin(user_id):
        buttons.append([InlineKeyboardButton(t(user_id, "BUTTON_USER_INFO"), callback_data="USER_INFO")])
        buttons.append(
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_VIEW_ALL_BALANCES"),
                    callback_data="VIEW_ALL_BALANCES",
                )
            ]
        )
        buttons.append(
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_ADMIN_BROADCAST"),
                    callback_data="ADMIN_BROADCAST",
                )
            ]
        )
    return InlineKeyboardMarkup(buttons)


def build_history_filter_keyboard(user_id: int | None) -> InlineKeyboardMarkup:
    return InlineKeyboardMarkup(
        [
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_HISTORY_ALL"),
                    callback_data="HISTORY_FILTER_all",
                )
            ],
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_HISTORY_INVITE"),
                    callback_data="HISTORY_FILTER_invite",
                ),
                InlineKeyboardButton(
                    t(user_id, "BUTTON_HISTORY_DAILY"),
                    callback_data="HISTORY_FILTER_daily",
                ),
            ],
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_HISTORY_MANUAL"),
                    callback_data="HISTORY_FILTER_manual",
                )
            ],
            [InlineKeyboardButton(t(user_id, "BUTTON_BACK_TO_SCORE"), callback_data="SCORE")],
        ]
    )


def build_language_keyboard(user_id: int | None) -> InlineKeyboardMarkup:
    return InlineKeyboardMarkup(
        [
            [
                InlineKeyboardButton(t(user_id, "LANGUAGE_EN_BUTTON"), callback_data="LANG_EN"),
                InlineKeyboardButton(t(user_id, "LANGUAGE_UR_BUTTON"), callback_data="LANG_UR"),
                InlineKeyboardButton(t(user_id, "LANGUAGE_FA_BUTTON"), callback_data="LANG_FA"),
            ],
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_BACK_TO_MENU"),
                    callback_data="BACK_TO_MENU",
                )
            ],
        ]
    )


def build_daily_tasks_keyboard(user_id: int | None) -> InlineKeyboardMarkup:
    status = load_task_status()
    buttons = []
    platforms = list(PLATFORMS.items())
    for i in range(0, len(platforms), 2):
        row = []
        for key, icon in platforms[i : i + 2]:
            active = status.get(key, {}).get("active", False)
            link = status.get(key, {}).get("link", "")
            label = get_platform_label(key, user_id)
            if active and user_id is not None:
                if has_completed_link(user_id, link):
                    check = "✅ "
                elif has_opened_link(user_id, link):
                    check = "🔘 "
                else:
                    check = "🔵 "
            else:
                check = "✔️ " if active else "⏳ "
            row.append(
                InlineKeyboardButton(
                    f"{check}{icon} {label}",
                    callback_data=f"TASK_PLATFORM_{key}",
                )
            )
        buttons.append(row)
    if is_admin(user_id):
        buttons.append([InlineKeyboardButton(t(user_id, "ADD_TASK"), callback_data="add_task")])
        buttons.append(
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_ADMIN_SET_TASK_LINK"),
                    callback_data="MANAGE_TASKS",
                )
            ]
        )
    buttons.append([InlineKeyboardButton(t(user_id, "BUTTON_BACK_TO_MENU"), callback_data="BACK_TO_MENU")])
    return InlineKeyboardMarkup(buttons)


def build_platform_selection_keyboard(
    user_id: int | None,
) -> InlineKeyboardMarkup:
    buttons = []
    platforms = list(PLATFORMS.items())
    for i in range(0, len(platforms), 2):
        row = []
        for key, icon in platforms[i : i + 2]:
            label = get_platform_label(key, user_id)
            row.append(InlineKeyboardButton(f"{icon} {label}", callback_data=f"select_platform_{key}"))
        buttons.append(row)
    buttons.append([InlineKeyboardButton(t(user_id, "BUTTON_BACK_TO_MENU"), callback_data="BACK_TO_MENU")])
    return InlineKeyboardMarkup(buttons)


def format_platform_task_message(platform_key: str, user_id: int | None) -> str:
    status = load_task_status().get(platform_key, DEFAULT_TASK_STATUS[platform_key])
    active = status.get("active", False)
    link = status.get("link", "")
    icon = PLATFORMS.get(platform_key, "")
    label = get_platform_label(platform_key, user_id)

    if active and link and user_id is not None and has_completed_link(user_id, link):
        return t(
            user_id,
            "TASK_ALREADY_COMPLETED",
            icon=icon,
            label=label,
            link=link,
        )

    if active and link:
        return t(user_id, "TASK_ACTIVE_WITH_LINK", icon=icon, label=label, link=link)
    if active:
        return t(user_id, "TASK_ACTIVE_NO_LINK", icon=icon, label=label)
    return t(user_id, "TASK_INACTIVE", icon=icon, label=label)


def format_admin_task_status_message(user_id: int | None) -> str:
    status = load_task_status()
    lines = [t(user_id, "ADMIN_TASK_STATUS_HEADER")]
    for key, icon in PLATFORMS.items():
        active = status.get(key, {}).get("active", False)
        link = status.get(key, {}).get("link", "")
        state = t(user_id, "STATE_ACTIVE") if active else t(user_id, "STATE_INACTIVE")
        link_note = t(user_id, "LINK_NOTE_REGISTERED") if active and link else ""
        label = get_platform_label(key, user_id)
        lines.append(
            t(
                user_id,
                "ADMIN_TASK_STATUS_LINE",
                icon=icon,
                platform=label,
                state=state,
                link_note=link_note,
            )
        )
    lines.append(t(user_id, "ADMIN_TASK_INSTRUCTION"))
    return "\n".join(lines)


def format_user_summary(user_id: int | None, show_balance: bool = False) -> str:
    users = load_user_ids()
    if not users:
        return t(user_id, "NO_USERS")

    sorted_users = sorted(users.items(), key=lambda item: int(item[0]))
    lines = []
    for user_id_str, data in sorted_users:
        code = data.get("code", "")
        if show_balance:
            balance = data.get("balance", 0)
            lines.append(
                t(
                    user_id,
                    "USER_SUMMARY_LINE_BALANCE",
                    user_id=user_id_str,
                    code=code,
                    balance=balance,
                )
            )
        else:
            lines.append(
                t(
                    user_id,
                    "USER_SUMMARY_LINE",
                    user_id=user_id_str,
                    code=code,
                )
            )

    return (
        t(user_id, "USER_SUMMARY_TITLE")
        + t(user_id, "USER_SUMMARY_TOTAL", count=len(sorted_users))
        + "\n"
        + "\n".join(lines)
    )


def format_user_profile(user_id: int) -> str:
    users = load_user_ids()
    user = users.get(str(user_id))
    if not user:
        return t(user_id, "PROFILE_NOT_REGISTERED")

    code = user.get("code", "")
    balance = user.get("balance", 0)
    referrals = count_referrals(user_id)
    referrer_code = user.get("referred_by", "")
    referrer_text = t(user_id, "PROFILE_REFERRED_BY", referrer=referrer_code) if referrer_code else ""

    text = t(user_id, "PROFILE_HEADER")
    text += t(user_id, "PROFILE_CODE", code=code)
    text += t(user_id, "PROFILE_BALANCE", balance=balance)
    text += t(user_id, "PROFILE_REFERRALS", referrals=referrals)
    text += referrer_text
    text += t(user_id, "PROFILE_FOOTER")
    return text


def get_transaction_type_label(user_id: int | None, tx_type: str) -> str:
    language = get_user_language(user_id)
    return TRANSACTION_TYPE_LABELS.get(language, TRANSACTION_TYPE_LABELS[DEFAULT_LANGUAGE]).get(
        tx_type, TRANSACTION_TYPE_LABELS[DEFAULT_LANGUAGE]["manual"]
    )


def format_user_history(user_id: int, tx_type: str | None = None) -> str:
    users = load_user_ids()
    user = users.get(str(user_id))
    if not user:
        return t(user_id, "HISTORY_NO_RECORDS")

    history = user.get("history", [])
    if tx_type:
        history = [item for item in history if item.get("type") == tx_type]

    if not history:
        return t(user_id, "HISTORY_NO_FILTERED") if tx_type else t(user_id, "HISTORY_NO_RECORDS")

    lines = []
    for index, item in enumerate(reversed(history[-10:]), start=1):
        amount = item.get("amount", 0)
        reason = item.get("reason", "فعالیت")
        timestamp = item.get("timestamp", "بدون تاریخ")
        tx_type_label = get_transaction_type_label(user_id, item.get("type", "manual"))
        amount_text = f"+{amount}" if amount >= 0 else str(amount)
        lines.append(
            t(
                user_id,
                "HISTORY_ENTRY",
                index=index,
                timestamp=timestamp,
                reason=reason,
                type=tx_type_label,
                amount=amount_text,
            )
        )

    title = t(user_id, "HISTORY_TITLE")
    if tx_type:
        title = t(
            user_id,
            "HISTORY_FILTER_TITLE",
            type=get_transaction_type_label(user_id, tx_type),
        )

    return title + "\n" + "\n".join(lines)


def build_task_added_keyboard(user_id: int | None, platform: str) -> InlineKeyboardMarkup:
    return InlineKeyboardMarkup(
        [
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_SEND_TASK_TO_ALL"),
                    callback_data=f"send_task_to_all_{platform}",
                )
            ],
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_SEND_TASK_TO_ALL_CANCEL"),
                    callback_data="send_task_to_all_cancel",
                )
            ],
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_BACK_TO_MENU"),
                    callback_data="BACK_TO_MENU",
                )
            ],
        ]
    )


def build_admin_task_management_keyboard(
    user_id: int | None,
) -> InlineKeyboardMarkup:
    return InlineKeyboardMarkup(
        [
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_ADMIN_SET_TASK_LINK"),
                    callback_data="ADMIN_SET_TASK_LINK",
                )
            ],
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_ADMIN_CLEAR_TASK"),
                    callback_data="ADMIN_CLEAR_TASK",
                )
            ],
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_ADMIN_BROADCAST"),
                    callback_data="ADMIN_BROADCAST",
                )
            ],
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_BACK_TO_MENU"),
                    callback_data="BACK_TO_MENU",
                )
            ],
        ]
    )


def build_admin_broadcast_keyboard(
    user_id: int | None,
) -> InlineKeyboardMarkup:
    return InlineKeyboardMarkup(
        [
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_ADMIN_BROADCAST_SEND"),
                    callback_data="ADMIN_BROADCAST_SEND",
                )
            ],
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_ADMIN_BROADCAST_CANCEL"),
                    callback_data="ADMIN_BROADCAST_CANCEL",
                )
            ],
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_BACK_TO_MANAGE_TASKS"),
                    callback_data="MANAGE_TASKS",
                )
            ],
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_BACK_TO_MENU"),
                    callback_data="BACK_TO_MENU",
                )
            ],
        ]
    )
