import logging
from urllib.parse import quote_plus

from telegram import InlineKeyboardButton, InlineKeyboardMarkup, Update
from telegram.ext import ContextTypes

from config import BOT_USERNAME, DEFAULT_TASK_STATUS, LANGUAGE_NAMES, PLATFORMS
from storage import (
    add_user_balance,
    calculate_period_total,
    clear_task_for_platform,
    get_highest_transaction,
    get_or_create_user_code,
    get_user_balance,
    get_today_total,
    has_completed_link,
    is_admin,
    is_valid_platform,
    load_task_status,
    load_user_ids,
    mark_link_opened,
    set_task_for_platform,
    set_user_language,
)
from ui import (
    build_admin_task_management_keyboard,
    build_daily_tasks_keyboard,
    build_history_filter_keyboard,
    build_language_keyboard,
    build_main_keyboard,
    build_platform_selection_keyboard,
    build_score_keyboard,
    build_task_added_keyboard,
    build_admin_broadcast_keyboard,
    format_admin_task_status_message,
    format_platform_task_message,
    format_user_history,
    format_user_profile,
    format_user_summary,
    get_platform_label,
    get_transaction_type_label,
    t,
)

logger = logging.getLogger(__name__)

pending_add_task = {}
pending_broadcast_messages = {}


async def help_command(update: Update, context: ContextTypes.DEFAULT_TYPE) -> None:
    user_id = update.effective_user.id if update.effective_user else None
    logger.info("User %s requested help", user_id)
    if update.message:
        await update.message.reply_text(
            t(user_id, "HELP_TEXT"),
            reply_markup=build_main_keyboard(user_id),
        )


async def profile_command(update: Update, context: ContextTypes.DEFAULT_TYPE) -> None:
    user_id = update.effective_user.id if update.effective_user else None
    logger.info("User %s requested profile", user_id)
    if update.message:
        await update.message.reply_text(
            (format_user_profile(user_id) if user_id is not None else t(user_id, "PROFILE_NOT_REGISTERED")),
            reply_markup=build_main_keyboard(user_id),
        )


async def invite_command(update: Update, context: ContextTypes.DEFAULT_TYPE) -> None:
    user_id = update.effective_user.id if update.effective_user else None
    logger.info("User %s requested invite link", user_id)
    if update.message:
        code = get_or_create_user_code(user_id) if user_id is not None else "SMR-??????"
        invite_link = f"https://t.me/{BOT_USERNAME}?start={code}"
        await update.message.reply_text(
            t(user_id, "INVITE_TITLE")
            + "\n\n"
            + t(user_id, "INVITE_LINK_MESSAGE", link=invite_link)
            + "\n\n"
            + t(
                user_id,
                "INVITE_REWARD",
                balance=(get_user_balance(user_id) if user_id is not None else 0),
            ),
            reply_markup=InlineKeyboardMarkup(
                [
                    [
                        InlineKeyboardButton(
                            t(user_id, "BUTTON_SEND_INVITE_LINK"),
                            url=f"https://t.me/share/url?url={quote_plus(invite_link)}&text={quote_plus(t(user_id, 'INVITE_LINK_MESSAGE', link=invite_link))}",
                        )
                    ],
                    [
                        InlineKeyboardButton(
                            t(user_id, "BUTTON_BACK_TO_MENU"),
                            callback_data="BACK_TO_MENU",
                        )
                    ],
                ]
            ),
        )


async def language_command(update: Update, context: ContextTypes.DEFAULT_TYPE) -> None:
    user_id = update.effective_user.id if update.effective_user else None
    logger.info("User %s requested language selection", user_id)
    if update.message:
        await update.message.reply_text(
            t(user_id, "LANGUAGE_TITLE"),
            reply_markup=build_language_keyboard(user_id),
        )


async def tasks_command(update: Update, context: ContextTypes.DEFAULT_TYPE) -> None:
    user_id = update.effective_user.id if update.effective_user else None
    logger.info("User %s requested tasks", user_id)
    if update.message:
        balance = get_user_balance(user_id) if user_id is not None else 0
        if not is_admin(user_id) and balance < 30:
            await update.message.reply_text(
                t(
                    user_id,
                    "DAILY_TASKS_BALANCE_REQUIRED",
                    balance=balance,
                    required=30,
                ),
                reply_markup=build_main_keyboard(user_id),
            )
            return
        await update.message.reply_text(
            t(user_id, "DAILY_TASKS_TITLE"),
            reply_markup=build_daily_tasks_keyboard(user_id),
        )


async def rewards_command(update: Update, context: ContextTypes.DEFAULT_TYPE) -> None:
    user_id = update.effective_user.id if update.effective_user else None
    logger.info("User %s requested rewards", user_id)
    if update.message:
        await update.message.reply_text(
            (t(user_id, "REWARDS_TITLE") if user_id is not None else t(user_id, "PROFILE_NOT_REGISTERED")),
            reply_markup=build_main_keyboard(user_id),
        )


async def score_command(update: Update, context: ContextTypes.DEFAULT_TYPE) -> None:
    user_id = update.effective_user.id if update.effective_user else None
    logger.info("User %s requested score", user_id)
    if update.message:
        await update.message.reply_text(
            t(user_id, "SCORE_TITLE"),
            reply_markup=build_score_keyboard(user_id),
        )


async def start(update: Update, context: ContextTypes.DEFAULT_TYPE) -> None:
    user_id = update.effective_user.id if update.effective_user else None
    code_text = ""
    if user_id is not None:
        referrer_code = None
        if update.message and update.message.text:
            parts = update.message.text.split()
            if len(parts) > 1 and parts[1].startswith("SMR-"):
                referrer_code = parts[1].strip()

        user_code = get_or_create_user_code(user_id, referrer_code=referrer_code)
        code_text = t(user_id, "WELCOME_CODE", code=user_code)

    await update.message.reply_text(
        t(user_id, "WELCOME_TITLE") + "\n" + code_text + t(user_id, "WELCOME_BODY"),
        reply_markup=build_main_keyboard(user_id),
    )


async def set_task_command(update: Update, context: ContextTypes.DEFAULT_TYPE) -> None:
    user_id = update.effective_user.id if update.effective_user else None
    if not is_admin(user_id):
        await update.message.reply_text(t(user_id, "NO_ACCESS"))
        return
    if not context.args or len(context.args) < 2:
        await update.message.reply_text(t(user_id, "FORMAT_SETTASK"))
        return
    platform_key = context.args[0].upper()
    link = " ".join(context.args[1:]).strip()
    if not is_valid_platform(platform_key):
        await update.message.reply_text(t(user_id, "INVALID_PLATFORM"))
        return
    set_task_for_platform(platform_key, link)
    await update.message.reply_text(
        t(
            user_id,
            "TASK_ADDED_SUCCESS",
            platform=get_platform_label(platform_key, user_id),
            link=link,
        ),
        reply_markup=build_task_added_keyboard(user_id, platform_key),
    )


async def clear_task_command(update: Update, context: ContextTypes.DEFAULT_TYPE) -> None:
    user_id = update.effective_user.id if update.effective_user else None
    if not is_admin(user_id):
        await update.message.reply_text(t(user_id, "NO_ACCESS"))
        return
    if not context.args or len(context.args) < 1:
        await update.message.reply_text(t(user_id, "FORMAT_CLEARTASK"))
        return
    platform_key = context.args[0].upper()
    if not is_valid_platform(platform_key):
        await update.message.reply_text(t(user_id, "INVALID_PLATFORM"))
        return
    clear_task_for_platform(platform_key)
    await update.message.reply_text(
        t(
            user_id,
            "TASK_DEACTIVATED",
            platform=get_platform_label(platform_key, user_id),
        )
    )


async def _reply_with_keyboard(query, message: str, keyboard) -> None:
    await query.edit_message_text(message, reply_markup=keyboard)


async def _reply_simple_message(query, message: str) -> None:
    await query.edit_message_text(
        message,
        reply_markup=build_main_keyboard(query.from_user.id if query.from_user else None),
    )


async def _reply_no_access(query, user_id: int | None) -> None:
    await _reply_with_keyboard(query, t(user_id, "NO_ACCESS"), build_main_keyboard(user_id))


async def _reply_main_menu(query, user_id: int | None) -> None:
    await _reply_with_keyboard(query, t(user_id, "BACK_TO_MENU_TEXT"), build_main_keyboard(user_id))


async def _send_invite_view(query, user_id: int | None) -> None:
    code = get_or_create_user_code(user_id) if user_id is not None else "SMR-??????"
    balance = get_user_balance(user_id) if user_id is not None else 0
    invite_link = f"https://t.me/{BOT_USERNAME}?start={code}"
    invite_share_link = (
        f"https://t.me/share/url?url={quote_plus(invite_link)}"
        f"&text={quote_plus(t(user_id, 'INVITE_LINK_MESSAGE', link=invite_link))}"
    )
    await _reply_with_keyboard(
        query,
        t(user_id, "INVITE_TITLE")
        + "\n\n"
        + t(user_id, "INVITE_LINK_MESSAGE", link=invite_link)
        + "\n\n"
        + t(user_id, "INVITE_REWARD", balance=balance),
        InlineKeyboardMarkup(
            [
                [
                    InlineKeyboardButton(
                        t(user_id, "BUTTON_SEND_INVITE_LINK"),
                        url=invite_share_link,
                    )
                ],
                [
                    InlineKeyboardButton(
                        t(user_id, "BUTTON_BACK_TO_MENU"),
                        callback_data="BACK_TO_MENU",
                    )
                ],
            ]
        ),
    )


async def _send_task_action_view(query, user_id: int | None, platform_key: str) -> None:
    status = load_task_status().get(platform_key, DEFAULT_TASK_STATUS[platform_key])
    task_message = format_platform_task_message(platform_key, user_id)
    buttons = [[InlineKeyboardButton(t(user_id, "BUTTON_TASK_BACK"), callback_data="DAILY_TASKS")]]
    if status.get("active") and status.get("link"):
        buttons.insert(
            0,
            [InlineKeyboardButton(t(user_id, "BUTTON_TASK_OPEN_LINK"), url=status.get("link"))],
        )
        buttons.insert(
            1,
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_TASK_MARK_OPENED"),
                    callback_data=f"LINK_OPENED_{platform_key}",
                )
            ],
        )
        buttons.insert(
            2,
            [
                InlineKeyboardButton(
                    t(user_id, "BUTTON_TASK_COMPLETE"),
                    callback_data=f"COMPLETE_PLATFORM_{platform_key}",
                )
            ],
        )
    await _reply_with_keyboard(query, task_message, InlineKeyboardMarkup(buttons))


async def _send_history_view(query, user_id: int | None, tx_type: str | None = None) -> None:
    if tx_type is None:
        history_text = format_user_history(user_id)
    else:
        history_text = format_user_history(user_id, tx_type)
    await _reply_with_keyboard(query, history_text, build_history_filter_keyboard(user_id))


async def _has_admin_access(query, user_id: int | None) -> bool:
    if not is_admin(user_id):
        await _reply_no_access(query, user_id)
        return False
    return True


async def _send_task_notification(query, user_id: int | None, platform_key: str) -> None:
    status = load_task_status().get(platform_key, DEFAULT_TASK_STATUS[platform_key])
    link = status.get("link", "")
    if not status.get("active") or not link:
        await _reply_simple_message(query, t(user_id, "TASK_NOT_ACTIVE"))
        return
    users = load_user_ids()
    if not users:
        await _reply_simple_message(query, t(user_id, "NO_USERS"))
        return

    notification_text = (
        t(user_id, "TASK_NOTIFICATION_TITLE")
        + "\n\n"
        + t(
            user_id,
            "TASK_NOTIFICATION_BODY",
            platform=get_platform_label(platform_key, user_id),
            link=link,
        )
    )
    failed = []
    for uid_str in users:
        try:
            await query.bot.send_message(chat_id=int(uid_str), text=notification_text)
        except Exception:
            failed.append(uid_str)
    summary_message = t(
        user_id,
        "TASK_SEND_ALL_SUMMARY",
        sent=len(users) - len(failed),
        failed=len(failed),
    )
    await _reply_with_keyboard(query, summary_message, build_main_keyboard(user_id))


async def _handle_task_completion(query, user_id: int | None, platform_key: str) -> None:
    status = load_task_status().get(platform_key, DEFAULT_TASK_STATUS[platform_key])
    link = status.get("link", "")
    if not status.get("active") or not link:
        await _reply_with_keyboard(
            query,
            t(user_id, "TASK_NOT_ACTIVE"),
            InlineKeyboardMarkup(
                [
                    [
                        InlineKeyboardButton(
                            t(user_id, "BUTTON_TASK_BACK"),
                            callback_data="DAILY_TASKS",
                        )
                    ],
                ]
            ),
        )
        return
    if user_id is None:
        await _reply_simple_message(query, t(user_id, "START_FIRST"))
        return
    if has_completed_link(user_id, link):
        await _reply_simple_message(
            query,
            t(
                user_id,
                "TASK_ALREADY_COMPLETED",
                icon="⚠️",
                label=get_platform_label(platform_key, user_id),
                link=link,
            ),
        )
        return
    balance = add_user_balance(
        user_id,
        1,
        reason=f"وظیفه {get_platform_label(platform_key, user_id)}",
        tx_type="daily",
        platform=platform_key,
        link=link,
    )
    await _reply_simple_message(
        query,
        t(
            user_id,
            "TASK_CONFIRMED",
            platform=get_platform_label(platform_key, user_id),
            balance=balance,
        ),
    )


async def _handle_link_opened(query, user_id: int | None, platform_key: str) -> None:
    status = load_task_status().get(platform_key, DEFAULT_TASK_STATUS[platform_key])
    link = status.get("link", "")
    if not status.get("active") or not link:
        await _reply_simple_message(query, t(user_id, "TASK_NOT_ACTIVE"))
        return
    if user_id is None:
        await _reply_simple_message(query, t(user_id, "START_FIRST"))
        return
    if has_completed_link(user_id, link):
        await _reply_simple_message(
            query,
            t(
                user_id,
                "TASK_ALREADY_COMPLETED",
                icon="✅",
                label=get_platform_label(platform_key, user_id),
                link=link,
            ),
        )
        return
    mark_link_opened(user_id, link)
    await _reply_with_keyboard(
        query,
        t(user_id, "TASK_LINK_UPDATED"),
        InlineKeyboardMarkup(
            [
                [
                    InlineKeyboardButton(
                        t(user_id, "BUTTON_TASK_COMPLETE"),
                        callback_data=f"COMPLETE_PLATFORM_{platform_key}",
                    )
                ],
                [
                    InlineKeyboardButton(
                        t(user_id, "BUTTON_TASK_BACK"),
                        callback_data="DAILY_TASKS",
                    )
                ],
            ]
        ),
    )


async def _reply_admin_task_help(query, user_id: int | None, help_key: str) -> None:
    await _reply_with_keyboard(
        query,
        t(user_id, help_key),
        InlineKeyboardMarkup(
            [
                [
                    InlineKeyboardButton(
                        t(user_id, "BUTTON_BACK_TO_MANAGE_TASKS"),
                        callback_data="MANAGE_TASKS",
                    )
                ],
                [
                    InlineKeyboardButton(
                        t(user_id, "BUTTON_TASK_BACK"),
                        callback_data="DAILY_TASKS",
                    )
                ],
            ]
        ),
    )


async def _reply_balance_view(query, user_id: int | None) -> None:
    if is_admin(user_id):
        await _reply_with_keyboard(
            query,
            t(user_id, "BALANCE_REPORT_HEADER") + "\n" + format_user_summary(user_id, show_balance=True),
            InlineKeyboardMarkup(
                [
                    [
                        InlineKeyboardButton(
                            t(user_id, "BUTTON_BACK_TO_SCORE"),
                            callback_data="SCORE",
                        )
                    ],
                    [
                        InlineKeyboardButton(
                            t(user_id, "BUTTON_BACK_TO_MENU"),
                            callback_data="BACK_TO_MENU",
                        )
                    ],
                ]
            ),
        )
        return
    balance = get_user_balance(user_id) if user_id is not None else 0
    await _reply_with_keyboard(
        query,
        t(user_id, "BALANCE_YOUR", balance=balance) + "\n\n" + t(user_id, "BALANCE_INCREASE_INSTRUCTION"),
        InlineKeyboardMarkup(
            [
                [
                    InlineKeyboardButton(
                        t(user_id, "BUTTON_BACK_TO_SCORE"),
                        callback_data="SCORE",
                    )
                ],
                [
                    InlineKeyboardButton(
                        t(user_id, "BUTTON_BACK_TO_MENU"),
                        callback_data="BACK_TO_MENU",
                    )
                ],
            ]
        ),
    )


async def _reply_transaction_summary(query, user_id: int | None, callback_data: str) -> None:
    if callback_data == "MONTHLY_TOTAL":
        total = calculate_period_total(user_id, 30) if user_id is not None else 0
        message = t(user_id, "MONTHLY_TOTAL", total=total)
    elif callback_data == "WEEKLY_TOTAL":
        total = calculate_period_total(user_id, 7) if user_id is not None else 0
        message = t(user_id, "WEEKLY_TOTAL", total=total)
    elif callback_data == "TODAY_REWARD":
        total = get_today_total(user_id) if user_id is not None else 0
        message = t(user_id, "TODAY_REWARD", total=total)
    else:
        tx = get_highest_transaction(user_id) if user_id is not None else None
        if not tx:
            message = t(user_id, "HISTORY_NO_RECORDS")
        else:
            amount = tx.get("amount", 0)
            reason = tx.get("reason", "فعالیت")
            timestamp = tx.get("timestamp", "بدون تاریخ")
            tx_type_label = get_transaction_type_label(user_id, tx.get("type", "manual"))
            message = t(
                user_id,
                "MOST_EARNED",
                amount=amount,
                type=tx_type_label,
                reason=reason,
                timestamp=timestamp,
            )
    await _reply_with_keyboard(
        query,
        message,
        InlineKeyboardMarkup(
            [
                [
                    InlineKeyboardButton(
                        t(user_id, "BUTTON_BACK_TO_SCORE"),
                        callback_data="SCORE",
                    )
                ],
                [
                    InlineKeyboardButton(
                        t(user_id, "BUTTON_BACK_TO_MENU"),
                        callback_data="BACK_TO_MENU",
                    )
                ],
            ]
        ),
    )


async def _reply_profile(query, user_id: int | None) -> None:
    await _reply_with_keyboard(
        query,
        (format_user_profile(user_id) if user_id is not None else t(user_id, "PROFILE_NOT_REGISTERED")),
        InlineKeyboardMarkup(
            [
                [
                    InlineKeyboardButton(
                        t(user_id, "BUTTON_BACK_TO_MENU"),
                        callback_data="BACK_TO_MENU",
                    )
                ],
                [
                    InlineKeyboardButton(
                        t(user_id, "BUTTON_INVITE_LINK"),
                        callback_data="INVITE_LINK",
                    )
                ],
            ]
        ),
    )


async def _reply_admin_user_overview(query, user_id: int | None) -> None:
    if not await _has_admin_access(query, user_id):
        return
    await _reply_with_keyboard(
        query,
        t(user_id, "USER_INFO_TITLE") + format_user_summary(user_id),
        build_main_keyboard(user_id),
    )


async def _reply_total_balances(query, user_id: int | None) -> None:
    if not await _has_admin_access(query, user_id):
        return
    users = load_user_ids()
    total_balance = sum(user.get("balance", 0) for user in users.values())
    await _reply_with_keyboard(
        query,
        t(
            user_id,
            "TOTAL_USER_BALANCES",
            total=total_balance,
            count=len(users),
        ),
        build_main_keyboard(user_id),
    )


async def button_handler(update: Update, context: ContextTypes.DEFAULT_TYPE) -> None:
    query = update.callback_query
    if not query:
        return

    await query.answer()
    user_id = update.effective_user.id if update.effective_user else None
    data = query.data

    if user_id in pending_add_task and not data.startswith("select_platform_"):
        pending_add_task.pop(user_id, None)
    if user_id in pending_broadcast_messages and data not in {
        "ADMIN_BROADCAST",
        "ADMIN_BROADCAST_SEND",
    }:
        pending_broadcast_messages.pop(user_id, None)

    if data == "START":
        code_text = t(user_id, "WELCOME_CODE", code=get_or_create_user_code(user_id)) if user_id is not None else ""
        await _reply_with_keyboard(
            query,
            t(user_id, "START_TITLE", bot_name=BOT_USERNAME) + "\n" + code_text + t(user_id, "START_BODY"),
            build_main_keyboard(user_id),
        )
        return

    if data == "HELP":
        await _reply_with_keyboard(query, t(user_id, "HELP_TEXT"), build_main_keyboard(user_id))
        return

    if data == "SCORE":
        await _reply_with_keyboard(query, t(user_id, "SCORE_TITLE"), build_score_keyboard(user_id))
        return

    if data == "DAILY_TASKS":
        balance = get_user_balance(user_id) if user_id is not None else 0
        if not is_admin(user_id) and balance < 30:
            await _reply_with_keyboard(
                query,
                t(
                    user_id,
                    "DAILY_TASKS_BALANCE_REQUIRED",
                    balance=balance,
                    required=30,
                ),
                build_score_keyboard(user_id),
            )
            return
        await _reply_with_keyboard(
            query,
            t(user_id, "DAILY_TASKS_TITLE"),
            build_daily_tasks_keyboard(user_id),
        )
        return

    if data == "add_task":
        if not await _has_admin_access(query, user_id):
            return
        await _reply_with_keyboard(
            query,
            t(user_id, "SELECT_PLATFORM"),
            build_platform_selection_keyboard(user_id),
        )
        return

    if data == "INVITE_LINK":
        await _send_invite_view(query, user_id)
        return

    if data == "LANGUAGE":
        await _reply_with_keyboard(
            query,
            t(user_id, "LANGUAGE_TITLE"),
            build_language_keyboard(user_id),
        )
        return

    if data in {"LANG_EN", "LANG_UR", "LANG_FA"}:
        if user_id is not None:
            language_code = data.split("_")[1]
            set_user_language(user_id, language_code)
        await _reply_with_keyboard(
            query,
            t(
                user_id,
                "LANGUAGE_SELECTED",
                language=LANGUAGE_NAMES[data.split("_")[1]],
            ),
            build_main_keyboard(user_id),
        )
        return

    if data.startswith("select_platform_"):
        if not await _has_admin_access(query, user_id):
            return
        platform = data.split("_")[2]
        if platform not in PLATFORMS:
            await _reply_no_access(query, user_id)
            return
        pending_add_task[user_id] = platform
        await _reply_with_keyboard(
            query,
            t(
                user_id,
                "ENTER_LINK",
                platform=get_platform_label(platform, user_id),
            ),
            InlineKeyboardMarkup(
                [
                    [
                        InlineKeyboardButton(
                            t(user_id, "BUTTON_BACK_TO_MENU"),
                            callback_data="BACK_TO_MENU",
                        )
                    ]
                ]
            ),
        )
        return

    if data == "send_task_to_all_cancel":
        if not await _has_admin_access(query, user_id):
            return
        await _reply_with_keyboard(
            query,
            t(user_id, "TASK_SEND_ALL_CANCELLED"),
            build_admin_task_management_keyboard(user_id),
        )
        return

    if data.startswith("send_task_to_all_"):
        if not await _has_admin_access(query, user_id):
            return
        await _send_task_notification(query, user_id, data.replace("send_task_to_all_", ""))
        return

    if data.startswith("TASK_PLATFORM_"):
        await _send_task_action_view(query, user_id, data.replace("TASK_PLATFORM_", ""))
        return

    if data == "MANAGE_TASKS":
        if not await _has_admin_access(query, user_id):
            return
        await _reply_with_keyboard(
            query,
            format_admin_task_status_message(user_id),
            build_admin_task_management_keyboard(user_id),
        )
        return

    if data == "ADMIN_SET_TASK_LINK":
        if not await _has_admin_access(query, user_id):
            return
        await _reply_admin_task_help(query, user_id, "ADMIN_SET_TASK_HELP")
        return

    if data == "ADMIN_CLEAR_TASK":
        if not await _has_admin_access(query, user_id):
            return
        await _reply_admin_task_help(query, user_id, "ADMIN_CLEAR_TASK_HELP")
        return

    if data == "ADMIN_BROADCAST":
        if not await _has_admin_access(query, user_id):
            return
        pending_broadcast_messages[user_id] = None
        await _reply_with_keyboard(
            query,
            t(user_id, "ADMIN_BROADCAST_HELP"),
            build_admin_broadcast_keyboard(user_id),
        )
        return

    if data == "ADMIN_BROADCAST_SEND":
        if not await _has_admin_access(query, user_id):
            return
        message = pending_broadcast_messages.get(user_id)
        if not message:
            await _reply_with_keyboard(
                query,
                t(user_id, "ADMIN_BROADCAST_NO_CONTENT"),
                build_admin_broadcast_keyboard(user_id),
            )
            return
        users = load_user_ids()
        if not users:
            await _reply_with_keyboard(query, t(user_id, "NO_USERS"), build_main_keyboard(user_id))
            pending_broadcast_messages.pop(user_id, None)
            return
        failed = []
        for uid_str in users:
            try:
                await context.bot.copy_message(
                    chat_id=int(uid_str),
                    from_chat_id=message.chat_id,
                    message_id=message.message_id,
                )
            except Exception:
                failed.append(uid_str)
        success_count = len(users) - len(failed)
        summary_message = t(
            user_id,
            "ADMIN_BROADCAST_SENT",
            sent=success_count,
            failed=len(failed),
        )
        pending_broadcast_messages.pop(user_id, None)
        await _reply_with_keyboard(query, summary_message, build_main_keyboard(user_id))
        return

    if data == "ADMIN_BROADCAST_CANCEL":
        if not await _has_admin_access(query, user_id):
            return
        pending_broadcast_messages.pop(user_id, None)
        await _reply_with_keyboard(
            query,
            t(user_id, "ADMIN_BROADCAST_CANCELLED"),
            build_admin_task_management_keyboard(user_id),
        )
        return

    if data.startswith("LINK_OPENED_"):
        await _handle_link_opened(query, user_id, data.replace("LINK_OPENED_", ""))
        return

    if data.startswith("COMPLETE_PLATFORM_"):
        await _handle_task_completion(query, user_id, data.replace("COMPLETE_PLATFORM_", ""))
        return

    if data == "SHOW_HISTORY":
        await _reply_with_keyboard(
            query,
            t(user_id, "SHOW_HISTORY_PROMPT"),
            build_history_filter_keyboard(user_id),
        )
        return

    if data == "HISTORY_FILTER_all":
        await _send_history_view(query, user_id, None)
        return

    if data == "HISTORY_FILTER_invite":
        await _send_history_view(query, user_id, "invite")
        return

    if data == "HISTORY_FILTER_daily":
        await _send_history_view(query, user_id, "daily")
        return

    if data == "HISTORY_FILTER_manual":
        await _send_history_view(query, user_id, "manual")
        return

    if data == "VIEW_BALANCE":
        await _reply_balance_view(query, user_id)
        return

    if data == "DAILY_TASKS_COMPLETE":
        await _reply_with_keyboard(
            query,
            t(user_id, "DAILY_TASKS_COMPLETE"),
            InlineKeyboardMarkup(
                [
                    [
                        InlineKeyboardButton(
                            t(user_id, "BUTTON_TASK_BACK"),
                            callback_data="DAILY_TASKS",
                        )
                    ]
                ]
            ),
        )
        return

    if data in {"MONTHLY_TOTAL", "WEEKLY_TOTAL", "MOST_EARNED"}:
        await _reply_transaction_summary(query, user_id, data)
        return

    if data == "TODAY_REWARD":
        await _reply_transaction_summary(query, user_id, data)
        return

    if data == "BACK_TO_MENU":
        await _reply_main_menu(query, user_id)
        return

    if data == "PROFILE":
        await _reply_profile(query, user_id)
        return

    if data == "SEND_INVITE_LINK":
        code = get_or_create_user_code(user_id) if user_id is not None else "SMR-??????"
        invite_link = f"https://t.me/{BOT_USERNAME}?start={code}"
        if user_id is not None and query.message:
            await query.message.reply_text(t(user_id, "INVITE_LINK_PREPARE") + "\n" + invite_link)
            await _reply_with_keyboard(
                query,
                t(user_id, "INVITE_LINK_SENT"),
                InlineKeyboardMarkup(
                    [
                        [
                            InlineKeyboardButton(
                                t(user_id, "BUTTON_BACK_TO_MENU"),
                                callback_data="BACK_TO_MENU",
                            )
                        ]
                    ]
                ),
            )
        else:
            await _reply_simple_message(query, t(user_id, "START_FIRST"))
        return

    if data == "USER_INFO":
        await _reply_admin_user_overview(query, user_id)
        return

    if data == "VIEW_ALL_BALANCES":
        await _reply_total_balances(query, user_id)
        return

    await _reply_simple_message(query, t(user_id, "MESSAGE_RECEIVED"))


async def echo(update: Update, context: ContextTypes.DEFAULT_TYPE) -> None:
    if not update.message:
        return

    user_id = update.effective_user.id if update.effective_user else None

    if user_id is not None and user_id in pending_broadcast_messages:
        message = update.message
        has_content = bool(
            message.text
            or message.caption
            or message.photo
            or message.video
            or message.document
            or message.animation
            or message.sticker
        )
        if not has_content:
            await update.message.reply_text(
                t(user_id, "ADMIN_BROADCAST_NO_CONTENT"),
                reply_markup=build_admin_broadcast_keyboard(user_id),
            )
            return

        pending_broadcast_messages[user_id] = message
        await update.message.reply_text(
            t(user_id, "ADMIN_BROADCAST_READY"),
            reply_markup=build_admin_broadcast_keyboard(user_id),
        )
        return

    if user_id is not None and user_id in pending_add_task:
        platform = pending_add_task[user_id]
        link = update.message.text.strip() if update.message.text else ""
        if not link.lower().startswith(("http://", "https://")):
            await update.message.reply_text(
                t(user_id, "INVALID_LINK"),
                reply_markup=InlineKeyboardMarkup(
                    [
                        [
                            InlineKeyboardButton(
                                t(user_id, "BUTTON_BACK_TO_MENU"),
                                callback_data="BACK_TO_MENU",
                            )
                        ],
                    ]
                ),
            )
            return
        set_task_for_platform(platform, link)
        pending_add_task.pop(user_id, None)
        await update.message.reply_text(
            t(
                user_id,
                "TASK_ADDED_SUCCESS",
                platform=get_platform_label(platform, user_id),
                link=link,
            ),
            reply_markup=build_task_added_keyboard(user_id, platform),
        )
        return

    final_text = update.message.text.strip().lower() if update.message.text else ""
    if final_text in {"menu", "main menu", "start", "dashboard"}:
        await update.message.reply_text(
            t(user_id, "START_TITLE", bot_name=BOT_USERNAME)
            + "\n"
            + (
                t(
                    user_id,
                    "WELCOME_CODE",
                    code=get_or_create_user_code(user_id),
                )
                if user_id is not None
                else ""
            )
            + t(user_id, "START_BODY"),
            reply_markup=build_main_keyboard(user_id),
        )
        return
    if final_text in {"help", "support"}:
        await update.message.reply_text(
            t(user_id, "HELP_TEXT"),
            reply_markup=build_main_keyboard(user_id),
        )
        return
    if final_text in {"invite", "invite link", "referral"}:
        await update.message.reply_text(
            t(user_id, "INVITE_TITLE")
            + "\n\n"
            + t(
                user_id,
                "INVITE_LINK_MESSAGE",
                link=f"https://t.me/{BOT_USERNAME}?start={get_or_create_user_code(user_id) if user_id is not None else 'SMR-??????'}",
            ),
            reply_markup=InlineKeyboardMarkup(
                [
                    [
                        InlineKeyboardButton(
                            t(user_id, "BUTTON_SEND_INVITE_LINK"),
                            url=f"https://t.me/share/url?url={quote_plus(f'https://t.me/{BOT_USERNAME}?start={get_or_create_user_code(user_id) if user_id is not None else 'SMR-??????'}')}&text={quote_plus(t(user_id, 'INVITE_LINK_MESSAGE', link=f'https://t.me/{BOT_USERNAME}?start={get_or_create_user_code(user_id) if user_id is not None else 'SMR-??????'}'))}",
                        )
                    ],
                    [
                        InlineKeyboardButton(
                            t(user_id, "BUTTON_BACK_TO_MENU"),
                            callback_data="BACK_TO_MENU",
                        )
                    ],
                ]
            ),
        )
        return
    if final_text in {"language", "lang"}:
        await update.message.reply_text(
            t(user_id, "LANGUAGE_TITLE"),
            reply_markup=build_language_keyboard(user_id),
        )
        return
    if final_text in {"tasks", "daily tasks", "task"}:
        balance = get_user_balance(user_id) if user_id is not None else 0
        if not is_admin(user_id) and balance < 30:
            await update.message.reply_text(
                t(
                    user_id,
                    "DAILY_TASKS_BALANCE_REQUIRED",
                    balance=balance,
                    required=30,
                ),
                reply_markup=build_main_keyboard(user_id),
            )
            return
        await update.message.reply_text(
            t(user_id, "DAILY_TASKS_TITLE"),
            reply_markup=build_daily_tasks_keyboard(user_id),
        )
        return
    if final_text in {"rewards", "reward"}:
        await update.message.reply_text(
            t(user_id, "REWARDS_TITLE"),
            reply_markup=build_main_keyboard(user_id),
        )
        return
    if final_text == "profile":
        await update.message.reply_text(
            (format_user_profile(user_id) if user_id is not None else t(user_id, "PROFILE_NOT_REGISTERED")),
            reply_markup=build_main_keyboard(user_id),
        )
        return
    if final_text == "score":
        await update.message.reply_text(
            t(user_id, "SCORE_TITLE"),
            reply_markup=build_score_keyboard(user_id),
        )
        return

    await update.message.reply_text(
        t(user_id, "ECHO_PROMPT"),
        reply_markup=build_main_keyboard(user_id),
    )
