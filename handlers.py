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
            format_user_profile(user_id) if user_id is not None else t(user_id, "PROFILE_NOT_REGISTERED"),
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
        t(user_id, "TASK_ADDED_SUCCESS", platform=get_platform_label(platform_key, user_id), link=link),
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
        t(user_id, "TASK_DEACTIVATED", platform=get_platform_label(platform_key, user_id))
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
    if user_id in pending_broadcast_messages and data not in {"ADMIN_BROADCAST", "ADMIN_BROADCAST_SEND"}:
        pending_broadcast_messages.pop(user_id, None)

    if data == "START":
        code_text = ""
        if user_id is not None:
            code_text = t(user_id, "WELCOME_CODE", code=get_or_create_user_code(user_id))

        await query.edit_message_text(
            t(user_id, "START_TITLE", bot_name=BOT_USERNAME)
            + "\n"
            + code_text
            + t(user_id, "START_BODY"),
            reply_markup=build_main_keyboard(user_id),
        )
    elif data == "HELP":
        await query.edit_message_text(
            t(user_id, "HELP_TEXT"),
            reply_markup=build_main_keyboard(user_id),
        )
    elif data == "SCORE":
        await query.edit_message_text(
            t(user_id, "SCORE_TITLE"),
            reply_markup=build_score_keyboard(user_id),
        )
    elif data == "DAILY_TASKS":
        balance = get_user_balance(user_id) if user_id is not None else 0
        # Exempt admins from the 30 SMR balance requirement (this requirement applies only to regular users)
        if not is_admin(user_id) and balance < 30:
            await query.edit_message_text(
                t(user_id, "DAILY_TASKS_BALANCE_REQUIRED", balance=balance, required=30),
                reply_markup=build_score_keyboard(user_id),
            )
            return

        await query.edit_message_text(
            t(user_id, "DAILY_TASKS_TITLE"),
            reply_markup=build_daily_tasks_keyboard(user_id),
        )
    elif data == "add_task":

        if not is_admin(user_id):
            await query.edit_message_text(
                t(user_id, "NO_ACCESS"),
                reply_markup=build_main_keyboard(user_id),
            )
            return
        await query.edit_message_text(
            t(user_id, "SELECT_PLATFORM"),
            reply_markup=build_platform_selection_keyboard(user_id),
        )
    elif data == "INVITE_LINK":
        code = get_or_create_user_code(user_id) if user_id is not None else "SMR-??????"
        balance = get_user_balance(user_id) if user_id is not None else 0
        invite_link = f"https://t.me/{BOT_USERNAME}?start={code}"
        invite_share_link = (
            f"https://t.me/share/url?url={quote_plus(invite_link)}"
            f"&text={quote_plus(t(user_id, 'INVITE_LINK_MESSAGE', link=invite_link))}"
        )
        await query.edit_message_text(
            t(user_id, "INVITE_TITLE")
            + "\n\n"
            + t(user_id, "INVITE_LINK_MESSAGE", link=invite_link)
            + "\n\n"
            + t(user_id, "INVITE_REWARD", balance=balance),
            reply_markup=InlineKeyboardMarkup([
                [InlineKeyboardButton(t(user_id, "BUTTON_SEND_INVITE_LINK"), url=invite_share_link)],
                [InlineKeyboardButton(t(user_id, "BUTTON_BACK_TO_MENU"), callback_data="BACK_TO_MENU")],
            ]),
        )
    elif data == "LANGUAGE":
        await query.edit_message_text(
            t(user_id, "LANGUAGE_TITLE"),
            reply_markup=build_language_keyboard(user_id),
        )
    elif data in {"LANG_EN", "LANG_UR", "LANG_FA"}:
        if user_id is not None:
            language_code = data.split("_")[1]
            set_user_language(user_id, language_code)
        await query.edit_message_text(
            t(user_id, "LANGUAGE_SELECTED", language=LANGUAGE_NAMES[data.split("_")[1]]),
            reply_markup=build_main_keyboard(user_id),
        )
    elif data.startswith("select_platform_"):
        if not is_admin(user_id):
            await query.edit_message_text(
                t(user_id, "NO_ACCESS"),
                reply_markup=build_main_keyboard(user_id),
            )
            return
        platform = data.split("_")[2]
        if platform not in PLATFORMS:
            await query.edit_message_text(
                t(user_id, "INVALID_PLATFORM"),
                reply_markup=build_main_keyboard(user_id),
            )
            return
        pending_add_task[user_id] = platform
        await query.edit_message_text(
            t(user_id, "ENTER_LINK", platform=get_platform_label(platform, user_id)),
            reply_markup=InlineKeyboardMarkup([
                [InlineKeyboardButton(t(user_id, "BUTTON_BACK_TO_MENU"), callback_data="BACK_TO_MENU")],
            ]),
        )
    elif data == "send_task_to_all_cancel":
        if not is_admin(user_id):
            await query.edit_message_text(
                t(user_id, "NO_ACCESS"),
                reply_markup=build_main_keyboard(user_id),
            )
            return
        await query.edit_message_text(
            t(user_id, "TASK_SEND_ALL_CANCELLED"),
            reply_markup=build_admin_task_management_keyboard(user_id),
        )
    elif data.startswith("send_task_to_all_"):
        if not is_admin(user_id):
            await query.edit_message_text(
                t(user_id, "NO_ACCESS"),
                reply_markup=build_main_keyboard(user_id),
            )
            return
        platform_key = data.replace("send_task_to_all_", "")
        status = load_task_status().get(platform_key, DEFAULT_TASK_STATUS[platform_key])
        link = status.get("link", "")
        if not status.get("active") or not link:
            await query.edit_message_text(
                t(user_id, "TASK_NOT_ACTIVE"),
                reply_markup=build_main_keyboard(user_id),
            )
            return
        users = load_user_ids()
        if not users:
            await query.edit_message_text(
                t(user_id, "NO_USERS"),
                reply_markup=build_main_keyboard(user_id),
            )
            return
        notification_text = (
            t(user_id, "TASK_NOTIFICATION_TITLE")
            + "\n\n"
            + t(user_id, "TASK_NOTIFICATION_BODY", platform=get_platform_label(platform_key, user_id), link=link)
        )
        failed = []
        for uid_str in users:
            try:
                await context.bot.send_message(chat_id=int(uid_str), text=notification_text)
            except Exception:
                failed.append(uid_str)
        success_count = len(users) - len(failed)
        summary_message = t(user_id, "TASK_SEND_ALL_SUMMARY", sent=success_count, failed=len(failed))
        await query.edit_message_text(
            summary_message,
            reply_markup=build_main_keyboard(user_id),
        )
    elif data.startswith("TASK_PLATFORM_"):
        platform_key = data.replace("TASK_PLATFORM_", "")
        status = load_task_status().get(platform_key, DEFAULT_TASK_STATUS[platform_key])
        task_message = format_platform_task_message(platform_key, user_id)
        buttons = [[InlineKeyboardButton(t(user_id, "BUTTON_TASK_BACK"), callback_data="DAILY_TASKS")]]
        if status.get("active") and status.get("link"):
            buttons.insert(0, [InlineKeyboardButton(t(user_id, "BUTTON_TASK_OPEN_LINK"), url=status.get("link"))])
            buttons.insert(1, [InlineKeyboardButton(t(user_id, "BUTTON_TASK_MARK_OPENED"), callback_data=f"LINK_OPENED_{platform_key}")])
            buttons.insert(2, [InlineKeyboardButton(t(user_id, "BUTTON_TASK_COMPLETE"), callback_data=f"COMPLETE_PLATFORM_{platform_key}")])
        await query.edit_message_text(
            task_message,
            reply_markup=InlineKeyboardMarkup(buttons),
        )
    elif data == "MANAGE_TASKS":
        if not is_admin(user_id):
            await query.edit_message_text(
                t(user_id, "NO_ACCESS"),
                reply_markup=build_main_keyboard(user_id),
            )
            return
        await query.edit_message_text(
            format_admin_task_status_message(user_id),
            reply_markup=build_admin_task_management_keyboard(user_id),
        )
    elif data == "ADMIN_SET_TASK_LINK":
        if not is_admin(user_id):
            await query.edit_message_text(
                t(user_id, "NO_ACCESS"),
                reply_markup=build_main_keyboard(user_id),
            )
            return
        await query.edit_message_text(
            t(user_id, "ADMIN_SET_TASK_HELP"),
            reply_markup=InlineKeyboardMarkup([
                [InlineKeyboardButton(t(user_id, "BUTTON_BACK_TO_MANAGE_TASKS"), callback_data="MANAGE_TASKS")],
                [InlineKeyboardButton(t(user_id, "BUTTON_TASK_BACK"), callback_data="DAILY_TASKS")],
            ]),
        )
    elif data == "ADMIN_CLEAR_TASK":
        if not is_admin(user_id):
            await query.edit_message_text(
                t(user_id, "NO_ACCESS"),
                reply_markup=build_main_keyboard(user_id),
            )
            return
        await query.edit_message_text(
            t(user_id, "ADMIN_CLEAR_TASK_HELP"),
            reply_markup=InlineKeyboardMarkup([
                [InlineKeyboardButton(t(user_id, "BUTTON_BACK_TO_MANAGE_TASKS"), callback_data="MANAGE_TASKS")],
                [InlineKeyboardButton(t(user_id, "BUTTON_TASK_BACK"), callback_data="DAILY_TASKS")],
            ]),
        )
    elif data == "ADMIN_BROADCAST":
        if not is_admin(user_id):
            await query.edit_message_text(
                t(user_id, "NO_ACCESS"),
                reply_markup=build_main_keyboard(user_id),
            )
            return
        pending_broadcast_messages[user_id] = None
        await query.edit_message_text(
            t(user_id, "ADMIN_BROADCAST_HELP"),
            reply_markup=build_admin_broadcast_keyboard(user_id),
        )
    elif data == "ADMIN_BROADCAST_SEND":
        if not is_admin(user_id):
            await query.edit_message_text(
                t(user_id, "NO_ACCESS"),
                reply_markup=build_main_keyboard(user_id),
            )
            return
        message = pending_broadcast_messages.get(user_id)
        if not message:
            await query.edit_message_text(
                t(user_id, "ADMIN_BROADCAST_NO_CONTENT"),
                reply_markup=build_admin_broadcast_keyboard(user_id),
            )
            return
        users = load_user_ids()
        if not users:
            await query.edit_message_text(
                t(user_id, "NO_USERS"),
                reply_markup=build_main_keyboard(user_id),
            )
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
        summary_message = t(user_id, "ADMIN_BROADCAST_SENT", sent=success_count, failed=len(failed))
        pending_broadcast_messages.pop(user_id, None)
        await query.edit_message_text(
            summary_message,
            reply_markup=build_main_keyboard(user_id),
        )
    elif data == "ADMIN_BROADCAST_CANCEL":
        if not is_admin(user_id):
            await query.edit_message_text(
                t(user_id, "NO_ACCESS"),
                reply_markup=build_main_keyboard(user_id),
            )
            return
        pending_broadcast_messages.pop(user_id, None)
        await query.edit_message_text(
            t(user_id, "ADMIN_BROADCAST_CANCELLED"),
            reply_markup=build_admin_task_management_keyboard(user_id),
        )
    elif data.startswith("LINK_OPENED_"):
        platform_key = data.replace("LINK_OPENED_", "")
        status = load_task_status().get(platform_key, DEFAULT_TASK_STATUS[platform_key])
        link = status.get("link", "")
        if status.get("active") and link:
            if user_id is None:
                await query.edit_message_text(
                    t(user_id, "START_FIRST"),
                    reply_markup=build_main_keyboard(user_id),
                )
                return
            if has_completed_link(user_id, link):
                await query.edit_message_text(
                    t(user_id, "TASK_ALREADY_COMPLETED", icon="✅", label=get_platform_label(platform_key, user_id), link=link),
                    reply_markup=build_main_keyboard(user_id),
                )
                return
            mark_link_opened(user_id, link)
            await query.edit_message_text(
                t(user_id, "TASK_LINK_UPDATED"),
                reply_markup=InlineKeyboardMarkup([
                    [InlineKeyboardButton(t(user_id, "BUTTON_TASK_COMPLETE"), callback_data=f"COMPLETE_PLATFORM_{platform_key}")],
                    [InlineKeyboardButton(t(user_id, "BUTTON_TASK_BACK"), callback_data="DAILY_TASKS")],
                ]),
            )
    elif data.startswith("COMPLETE_PLATFORM_"):
        platform_key = data.replace("COMPLETE_PLATFORM_", "")
        status = load_task_status().get(platform_key, DEFAULT_TASK_STATUS[platform_key])
        link = status.get("link", "")
        if status.get("active") and link:
            if user_id is None:
                await query.edit_message_text(
                    t(user_id, "START_FIRST"),
                    reply_markup=build_main_keyboard(user_id),
                )
                return
            if has_completed_link(user_id, link):
                await query.edit_message_text(
                    t(user_id, "TASK_ALREADY_COMPLETED", icon="⚠️", label=get_platform_label(platform_key, user_id), link=link),
                    reply_markup=build_main_keyboard(user_id),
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
            await query.edit_message_text(
                t(user_id, "TASK_CONFIRMED", platform=get_platform_label(platform_key, user_id), balance=balance),
                reply_markup=build_main_keyboard(user_id),
            )
        else:
            await query.edit_message_text(
                t(user_id, "TASK_NOT_ACTIVE"),
                reply_markup=InlineKeyboardMarkup([
                    [InlineKeyboardButton(t(user_id, "BUTTON_TASK_BACK"), callback_data="DAILY_TASKS")],
                ]),
            )
    elif data == "SHOW_HISTORY":
        await query.edit_message_text(
            t(user_id, "SHOW_HISTORY_PROMPT"),
            reply_markup=build_history_filter_keyboard(user_id),
        )
    elif data == "HISTORY_FILTER_all":
        history_text = format_user_history(user_id) if user_id is not None else t(user_id, "HISTORY_NO_RECORDS")
        await query.edit_message_text(
            history_text,
            reply_markup=build_history_filter_keyboard(user_id),
        )
    elif data == "HISTORY_FILTER_invite":
        history_text = format_user_history(user_id, "invite") if user_id is not None else t(user_id, "HISTORY_NO_RECORDS")
        await query.edit_message_text(
            history_text,
            reply_markup=build_history_filter_keyboard(user_id),
        )
    elif data == "HISTORY_FILTER_daily":
        history_text = format_user_history(user_id, "daily") if user_id is not None else t(user_id, "HISTORY_NO_RECORDS")
        await query.edit_message_text(
            history_text,
            reply_markup=build_history_filter_keyboard(user_id),
        )
    elif data == "HISTORY_FILTER_manual":
        history_text = format_user_history(user_id, "manual") if user_id is not None else t(user_id, "HISTORY_NO_RECORDS")
        await query.edit_message_text(
            history_text,
            reply_markup=build_history_filter_keyboard(user_id),
        )
    elif data == "VIEW_BALANCE":
        if is_admin(user_id):
            await query.edit_message_text(
                t(user_id, "BALANCE_REPORT_HEADER")
                + "\n"
                + format_user_summary(user_id, show_balance=True),
                reply_markup=InlineKeyboardMarkup([
                    [InlineKeyboardButton(t(user_id, "BUTTON_BACK_TO_SCORE"), callback_data="SCORE")],
                    [InlineKeyboardButton(t(user_id, "BUTTON_BACK_TO_MENU"), callback_data="BACK_TO_MENU")],
                ]),
            )
        else:
            balance = get_user_balance(user_id) if user_id is not None else 0
            await query.edit_message_text(
                t(user_id, "BALANCE_YOUR", balance=balance)
                + "\n\n"
                + t(user_id, "BALANCE_INCREASE_INSTRUCTION"),
                reply_markup=InlineKeyboardMarkup([
                    [InlineKeyboardButton(t(user_id, "BUTTON_BACK_TO_SCORE"), callback_data="SCORE")],
                    [InlineKeyboardButton(t(user_id, "BUTTON_BACK_TO_MENU"), callback_data="BACK_TO_MENU")],
                ]),
            )
    elif data == "DAILY_TASKS_COMPLETE":
        await query.edit_message_text(
            t(user_id, "DAILY_TASKS_COMPLETE"),
            reply_markup=InlineKeyboardMarkup([
                [InlineKeyboardButton(t(user_id, "BUTTON_TASK_BACK"), callback_data="DAILY_TASKS")],
            ]),
        )
    elif data == "MONTHLY_TOTAL":
        total = calculate_period_total(user_id, 30) if user_id is not None else 0
        await query.edit_message_text(
            t(user_id, "MONTHLY_TOTAL", total=total),
            reply_markup=InlineKeyboardMarkup([
                [InlineKeyboardButton(t(user_id, "BUTTON_BACK_TO_SCORE"), callback_data="SCORE")],
                [InlineKeyboardButton(t(user_id, "BUTTON_BACK_TO_MENU"), callback_data="BACK_TO_MENU")],
            ]),
        )
    elif data == "WEEKLY_TOTAL":
        total = calculate_period_total(user_id, 7) if user_id is not None else 0
        await query.edit_message_text(
            t(user_id, "WEEKLY_TOTAL", total=total),
            reply_markup=InlineKeyboardMarkup([
                [InlineKeyboardButton(t(user_id, "BUTTON_BACK_TO_SCORE"), callback_data="SCORE")],
                [InlineKeyboardButton(t(user_id, "BUTTON_BACK_TO_MENU"), callback_data="BACK_TO_MENU")],
            ]),
        )
    elif data == "MOST_EARNED":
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
        await query.edit_message_text(
            message,
            reply_markup=InlineKeyboardMarkup([
                [InlineKeyboardButton(t(user_id, "BUTTON_BACK_TO_SCORE"), callback_data="SCORE")],
                [InlineKeyboardButton(t(user_id, "BUTTON_BACK_TO_MENU"), callback_data="BACK_TO_MENU")],
            ]),
        )
    elif data == "TODAY_REWARD":
        total = get_today_total(user_id) if user_id is not None else 0
        await query.edit_message_text(
            t(user_id, "TODAY_REWARD", total=total),
            reply_markup=InlineKeyboardMarkup([
                [InlineKeyboardButton(t(user_id, "BUTTON_BACK_TO_SCORE"), callback_data="SCORE")],
                [InlineKeyboardButton(t(user_id, "BUTTON_BACK_TO_MENU"), callback_data="BACK_TO_MENU")],
            ]),
        )
    elif data == "BACK_TO_MENU":
        await query.edit_message_text(
            t(user_id, "BACK_TO_MENU_TEXT"),
            reply_markup=build_main_keyboard(user_id),
        )
    elif data == "PROFILE":
        profile_text = format_user_profile(user_id) if user_id is not None else t(user_id, "PROFILE_NOT_REGISTERED")
        await query.edit_message_text(
            profile_text,
            reply_markup=InlineKeyboardMarkup([
                [InlineKeyboardButton(t(user_id, "BUTTON_BACK_TO_MENU"), callback_data="BACK_TO_MENU")],
                [InlineKeyboardButton(t(user_id, "BUTTON_INVITE_LINK"), callback_data="INVITE_LINK")],
            ]),
        )
    elif data == "SEND_INVITE_LINK":
        code = get_or_create_user_code(user_id) if user_id is not None else "SMR-??????"
        invite_link = f"https://t.me/{BOT_USERNAME}?start={code}"
        if user_id is not None and query.message:
            await query.message.reply_text(
                t(user_id, "INVITE_LINK_PREPARE") + "\n" + invite_link
            )
            await query.edit_message_text(
                t(user_id, "INVITE_LINK_SENT"),
                reply_markup=InlineKeyboardMarkup([
                    [InlineKeyboardButton(t(user_id, "BUTTON_BACK_TO_MENU"), callback_data="BACK_TO_MENU")],
                ]),
            )
        else:
            await query.edit_message_text(
                t(user_id, "START_FIRST"),
                reply_markup=build_main_keyboard(user_id),
            )
    elif data == "USER_INFO":
        user_id = update.effective_user.id if update.effective_user else None
        if not is_admin(user_id):
            await query.edit_message_text(
                t(user_id, "NO_ACCESS"),
                reply_markup=build_main_keyboard(user_id),
            )
            return

        await query.edit_message_text(
            t(user_id, "USER_INFO_TITLE") + format_user_summary(user_id),
            reply_markup=build_main_keyboard(user_id),
        )
    elif data == "VIEW_ALL_BALANCES":
        if not is_admin(user_id):
            await query.edit_message_text(
                t(user_id, "NO_ACCESS"),
                reply_markup=build_main_keyboard(user_id),
            )
            return
        users = load_user_ids()
        total_balance = sum(user.get("balance", 0) for user in users.values())
        await query.edit_message_text(
            t(user_id, "TOTAL_USER_BALANCES", total=total_balance, count=len(users)),
            reply_markup=build_main_keyboard(user_id),
        )
    else:
        await query.edit_message_text(
            t(user_id, "MESSAGE_RECEIVED"),
            reply_markup=build_main_keyboard(user_id),
        )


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
                reply_markup=InlineKeyboardMarkup([
                    [InlineKeyboardButton(t(user_id, "BUTTON_BACK_TO_MENU"), callback_data="BACK_TO_MENU")],
                ]),
            )
            return
        set_task_for_platform(platform, link)
        pending_add_task.pop(user_id, None)
        await update.message.reply_text(
            t(user_id, "TASK_ADDED_SUCCESS", platform=get_platform_label(platform, user_id), link=link),
            reply_markup=build_task_added_keyboard(user_id, platform),
        )
        return

    await update.message.reply_text(
        t(user_id, "ECHO_PROMPT"),
        reply_markup=build_main_keyboard(user_id),
    )
