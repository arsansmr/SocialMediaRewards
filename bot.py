import asyncio
import logging
from logging.handlers import RotatingFileHandler

from telegram.error import Conflict
from telegram.ext import ApplicationBuilder, CallbackQueryHandler, CommandHandler, MessageHandler, ContextTypes, filters

from config import BOT_TOKEN, LOG_FILE
from handlers import (
    button_handler,
    clear_task_command,
    echo,
    help_command,
    profile_command,
    score_command,
    set_task_command,
    start,
)


async def application_error_handler(update: object, context: ContextTypes.DEFAULT_TYPE) -> None:
    error = context.error
    if isinstance(error, Conflict):
        logger.error(
            "Conflict detected in error handler: another getUpdates request is active. "
            "Please stop the other instance or wait for it to finish.",
            exc_info=error,
        )
        try:
            await context.application.stop()
        except Exception as stop_error:
            logger.error("Failed to stop application after conflict: %s", stop_error)
    else:
        logger.exception("Unhandled application error: %s", error)

logger = logging.getLogger(__name__)


def configure_logging() -> None:
    logging.basicConfig(
        format="%(asctime)s - %(name)s - %(levelname)s - %(message)s",
        level=logging.INFO,
    )
    file_handler = RotatingFileHandler(
        LOG_FILE,
        maxBytes=1024 * 1024,
        backupCount=3,
        encoding="utf-8",
    )
    file_handler.setFormatter(
        logging.Formatter("%(asctime)s - %(name)s - %(levelname)s - %(message)s")
    )
    logger.addHandler(file_handler)


def main() -> None:
    configure_logging()
    if not BOT_TOKEN:
        logger.error("Bot token not found. Please set BOT_TOKEN in .env.")
        return

    app = ApplicationBuilder().token(BOT_TOKEN).build()
    app.add_error_handler(application_error_handler)
    app.add_handler(CommandHandler("start", start))
    app.add_handler(CommandHandler("help", help_command))
    app.add_handler(CommandHandler("profile", profile_command))
    app.add_handler(CommandHandler("score", score_command))
    app.add_handler(CommandHandler("settask", set_task_command))
    app.add_handler(CommandHandler("cleartask", clear_task_command))
    app.add_handler(CallbackQueryHandler(button_handler))
    app.add_handler(MessageHandler(filters.ALL & ~filters.COMMAND, echo))

    try:
        # Create new event loop for async operations
        loop = asyncio.new_event_loop()
        asyncio.set_event_loop(loop)
        
        try:
            loop.run_until_complete(app.bot.delete_webhook(drop_pending_updates=True))
            logger.info("Webhook cleared successfully")
        except Exception as error:
            logger.warning("Could not clear webhook before polling: %s", error)

        # Check webhook info
        try:
            webhook_info = loop.run_until_complete(app.bot.get_webhook_info())
            if webhook_info.url:
                logger.warning("Webhook is still active: %s", webhook_info.url)
            else:
                logger.info("No active webhook detected")
        except Exception as error:
            logger.warning("Could not check webhook info: %s", error)

        logger.info("Bot is running...")
        try:
            app.run_polling(drop_pending_updates=True)
        except Conflict as error:
            logger.error(
                "Conflict detected: another getUpdates request or bot instance is running. "
                "Stop the other instance or clear the active webhook and restart. Error: %s",
                error,
            )
        except KeyboardInterrupt:
            logger.info("Bot stopped by user.")
        except Exception as error:
            logger.exception("Unhandled exception while polling: %s", error)
        finally:
            try:
                app.stop()
            except Exception:
                pass
    except Exception as error:
        logger.exception("Critical error in main function: %s", error)
    finally:
        try:
            loop.close()
        except:
            pass
