"""
ربات NetboxVPN برای پیام‌رسان بله
API بله با Telegram سازگار است — از python-telegram-bot با base_url سفارشی استفاده می‌کنیم

نصب:
    pip install python-telegram-bot==20.7 requests

راه‌اندازی:
    1. توکن ربات را از @BotFather در بله بگیرید
    2. مقدار BOT_TOKEN و API_BASE_URL را تنظیم کنید
    3. python bot.py
"""

import logging
import requests
from telegram import (
    Update, InlineKeyboardButton, InlineKeyboardMarkup,
    ReplyKeyboardMarkup, KeyboardButton,
)
from telegram.ext import (
    Application, CommandHandler, MessageHandler, CallbackQueryHandler,
    ConversationHandler, ContextTypes, filters,
)

# ── تنظیمات ──────────────────────────────────────────────────────────────────
BOT_TOKEN = "YOUR_BALE_BOT_TOKEN"          # توکن ربات بله
BALE_BASE_URL = "https://tapi.bale.ai/"    # آدرس API بله
API_BASE = "https://apl.jasemhooti1.ir/api"  # بک‌اند شما

logging.basicConfig(
    format="%(asctime)s - %(name)s - %(levelname)s - %(message)s",
    level=logging.INFO,
)
logger = logging.getLogger(__name__)

# وضعیت مکالمه
STATE_LOGIN_USERNAME, STATE_LOGIN_PASSWORD = range(2)
STATE_TICKET_SUBJECT, STATE_TICKET_BODY = range(10, 12)

# ── کمکی ─────────────────────────────────────────────────────────────────────

def api(endpoint: str, method="GET", token: str = None, **kwargs):
    headers = {"Content-Type": "application/json", "Accept": "application/json"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    url = f"{API_BASE}{endpoint}"
    try:
        if method == "GET":
            r = requests.get(url, headers=headers, timeout=15, **kwargs)
        else:
            r = requests.post(url, headers=headers, timeout=15, **kwargs)
        return r.json() if r.ok else None
    except Exception as e:
        logger.error(f"API error: {e}")
        return None


def fmt_bytes(b: int) -> str:
    if b <= 0: return "0 B"
    if b < 1024**2: return f"{b/1024:.1f} KB"
    if b < 1024**3: return f"{b/1024**2:.1f} MB"
    return f"{b/1024**3:.2f} GB"


def main_menu(is_logged_in=False):
    if is_logged_in:
        kb = [
            [KeyboardButton("📊 اطلاعات حساب"), KeyboardButton("🌐 سرورها")],
            [KeyboardButton("💳 خرید اشتراک"), KeyboardButton("👛 کیف پول")],
            [KeyboardButton("🎫 تیکت پشتیبانی"), KeyboardButton("📰 اخبار")],
            [KeyboardButton("🚨 اشتراک اضطراری"), KeyboardButton("🚪 خروج")],
        ]
    else:
        kb = [
            [KeyboardButton("🔑 ورود به حساب")],
            [KeyboardButton("👤 ورود مهمان")],
        ]
    return ReplyKeyboardMarkup(kb, resize_keyboard=True)


# ── هندلرها ──────────────────────────────────────────────────────────────────

async def start(update: Update, ctx: ContextTypes.DEFAULT_TYPE):
    token = ctx.user_data.get("token")
    await update.message.reply_text(
        "🌐 *به NetboxVPN خوش آمدید*\n\nاز منوی زیر انتخاب کنید:",
        parse_mode="Markdown",
        reply_markup=main_menu(is_logged_in=bool(token)),
    )


async def handle_message(update: Update, ctx: ContextTypes.DEFAULT_TYPE):
    text = update.message.text
    token = ctx.user_data.get("token")

    if text == "🔑 ورود به حساب":
        await update.message.reply_text("نام کاربری خود را وارد کنید:")
        return STATE_LOGIN_USERNAME

    if text == "👤 ورود مهمان":
        device_id = f"bale_{update.effective_user.id}"
        result = api("/auth/guest", "POST", json={"device_id": device_id, "device_name": "Bale Bot"})
        if result and "token" in result.get("data", {}):
            ctx.user_data["token"] = result["data"]["token"]
            ctx.user_data["user"] = result["data"]["user"]
            await update.message.reply_text("✅ ورود مهمان موفق بود.", reply_markup=main_menu(True))
        else:
            await update.message.reply_text("❌ خطا در ورود مهمان. دوباره تلاش کنید.")
        return ConversationHandler.END

    if text == "📊 اطلاعات حساب":
        if not token:
            await update.message.reply_text("❗ ابتدا وارد شوید.", reply_markup=main_menu(False))
            return
        info = api("/user/info", token=token)
        if not info:
            await update.message.reply_text("❌ خطا در دریافت اطلاعات.")
            return
        remaining = info.get("data_limit", 0) - info.get("used_traffic", 0)
        msg = (
            f"👤 *{info.get('username')}*\n\n"
            f"📦 حجم کل: `{fmt_bytes(info.get('data_limit', 0))}`\n"
            f"📉 مصرف شده: `{fmt_bytes(info.get('used_traffic', 0))}`\n"
            f"✅ باقیمانده: `{fmt_bytes(remaining)}`\n"
            f"📅 انقضا: `{info.get('expire_date', '—')}`\n"
            f"🔵 وضعیت: {'فعال ✅' if info.get('is_active') else 'غیرفعال ❌'}"
        )
        await update.message.reply_text(msg, parse_mode="Markdown")

    elif text == "🌐 سرورها":
        if not token:
            await update.message.reply_text("❗ ابتدا وارد شوید.")
            return
        servers = api("/servers", token=token)
        if not servers:
            await update.message.reply_text("❌ خطا در دریافت سرورها.")
            return
        msg = "🌐 *سرورهای موجود:*\n\n"
        for s in servers[:10]:
            msg += f"• {s.get('name', '?')} — {s.get('country', '')}\n"
        await update.message.reply_text(msg, parse_mode="Markdown")

    elif text == "💳 خرید اشتراک":
        if not token:
            await update.message.reply_text("❗ ابتدا وارد شوید.")
            return
        plans = api("/plans", token=token)
        if not plans:
            await update.message.reply_text("❌ خطا در دریافت پلن‌ها.")
            return
        kb = []
        for p in plans:
            label = f"{p['name']} — {p.get('price', 0):,} تومان"
            kb.append([InlineKeyboardButton(label, callback_data=f"plan_{p['id']}")])
        await update.message.reply_text(
            "💳 *پلن مورد نظر را انتخاب کنید:*",
            parse_mode="Markdown",
            reply_markup=InlineKeyboardMarkup(kb),
        )

    elif text == "👛 کیف پول":
        if not token:
            await update.message.reply_text("❗ ابتدا وارد شوید.")
            return
        wallet = api("/wallet", token=token)
        if not wallet:
            await update.message.reply_text("❌ خطا در دریافت کیف پول.")
            return
        balance = wallet.get("balance", 0)
        await update.message.reply_text(
            f"👛 *کیف پول شما*\n\n💰 موجودی: `{balance:,} تومان`",
            parse_mode="Markdown",
        )

    elif text == "🎫 تیکت پشتیبانی":
        if not token:
            await update.message.reply_text("❗ ابتدا وارد شوید.")
            return
        await update.message.reply_text(
            "موضوع تیکت را وارد کنید:",
        )
        return STATE_TICKET_SUBJECT

    elif text == "📰 اخبار":
        news = api("/news")
        if not news:
            await update.message.reply_text("خبری موجود نیست.")
            return
        for n in news[:5]:
            await update.message.reply_text(
                f"📰 *{n.get('title', '')}*\n\n{n.get('body', '')}",
                parse_mode="Markdown",
            )

    elif text == "🚨 اشتراک اضطراری":
        if not token:
            await update.message.reply_text("❗ ابتدا وارد شوید.")
            return
        em = api("/plans/emergency", token=token)
        if not em or not em.get("active"):
            await update.message.reply_text("اشتراک اضطراری در حال حاضر فعال نیست.")
            return
        price = em.get("price", 0)
        data = em.get("data_limit", 0)
        kb = InlineKeyboardMarkup([[
            InlineKeyboardButton("✅ فعال‌سازی", callback_data="buy_emergency"),
            InlineKeyboardButton("❌ انصراف", callback_data="cancel"),
        ]])
        await update.message.reply_text(
            f"🚨 *اشتراک اضطراری*\n\n"
            f"📦 حجم: `{fmt_bytes(data)}`\n"
            f"💰 قیمت: `{'رایگان' if price == 0 else f'{price:,} تومان'}`\n\n"
            f"آیا می‌خواهید فعال‌سازی کنید؟",
            parse_mode="Markdown",
            reply_markup=kb,
        )

    elif text == "🚪 خروج":
        ctx.user_data.clear()
        await update.message.reply_text("✅ از حساب خارج شدید.", reply_markup=main_menu(False))


async def callback_handler(update: Update, ctx: ContextTypes.DEFAULT_TYPE):
    query = update.callback_query
    await query.answer()
    data = query.data
    token = ctx.user_data.get("token")

    if data.startswith("plan_"):
        plan_id = int(data.split("_")[1])
        if not token:
            await query.edit_message_text("❗ ابتدا وارد شوید.")
            return
        result = api(f"/wallet/purchase/{plan_id}", "POST", token=token)
        if result and "message" in result:
            await query.edit_message_text(f"✅ {result['message']}")
        else:
            await query.edit_message_text("❌ خطا در خرید. موجودی کیف پول خود را بررسی کنید.")

    elif data == "buy_emergency":
        if not token:
            await query.edit_message_text("❗ ابتدا وارد شوید.")
            return
        result = api("/plans/emergency/purchase", "POST", token=token)
        if result and result.get("success"):
            await query.edit_message_text(f"✅ {result.get('message', 'اشتراک اضطراری فعال شد')}")
        else:
            err = result.get("message", "خطا") if result else "خطا در اتصال"
            await query.edit_message_text(f"❌ {err}")

    elif data == "cancel":
        await query.edit_message_text("❌ لغو شد.")


# ── مکالمه ورود ──────────────────────────────────────────────────────────────

async def login_username(update: Update, ctx: ContextTypes.DEFAULT_TYPE):
    ctx.user_data["login_username"] = update.message.text.strip()
    await update.message.reply_text("رمز عبور را وارد کنید:")
    return STATE_LOGIN_PASSWORD


async def login_password(update: Update, ctx: ContextTypes.DEFAULT_TYPE):
    username = ctx.user_data.pop("login_username", "")
    password = update.message.text.strip()
    result = api("/auth/login", "POST", json={"username": username, "password": password})
    if result and "token" in result.get("data", {}):
        ctx.user_data["token"] = result["data"]["token"]
        ctx.user_data["user"] = result["data"]["user"]
        await update.message.reply_text(
            f"✅ ورود موفق — خوش آمدید {username}!",
            reply_markup=main_menu(True),
        )
    else:
        msg = result.get("detail", "نام کاربری یا رمز اشتباه است") if result else "خطا در اتصال"
        await update.message.reply_text(f"❌ {msg}", reply_markup=main_menu(False))
    return ConversationHandler.END


# ── تیکت ─────────────────────────────────────────────────────────────────────

async def ticket_subject(update: Update, ctx: ContextTypes.DEFAULT_TYPE):
    ctx.user_data["ticket_subject"] = update.message.text.strip()
    await update.message.reply_text("متن تیکت را بنویسید:")
    return STATE_TICKET_BODY


async def ticket_body(update: Update, ctx: ContextTypes.DEFAULT_TYPE):
    subject = ctx.user_data.pop("ticket_subject", "")
    body = update.message.text.strip()
    token = ctx.user_data.get("token")
    result = api("/tickets", "POST", token=token, json={"subject": subject, "body": body})
    if result:
        await update.message.reply_text("✅ تیکت با موفقیت ثبت شد. پشتیبانی به زودی پاسخ می‌دهد.")
    else:
        await update.message.reply_text("❌ خطا در ثبت تیکت.")
    return ConversationHandler.END


async def cancel(update: Update, ctx: ContextTypes.DEFAULT_TYPE):
    await update.message.reply_text("❌ لغو شد.", reply_markup=main_menu(bool(ctx.user_data.get("token"))))
    return ConversationHandler.END


# ── main ─────────────────────────────────────────────────────────────────────

def main():
    app = (
        Application.builder()
        .token(BOT_TOKEN)
        .base_url(BALE_BASE_URL)
        .build()
    )

    login_conv = ConversationHandler(
        entry_points=[MessageHandler(filters.Regex("^🔑 ورود به حساب$"), handle_message)],
        states={
            STATE_LOGIN_USERNAME: [MessageHandler(filters.TEXT & ~filters.COMMAND, login_username)],
            STATE_LOGIN_PASSWORD: [MessageHandler(filters.TEXT & ~filters.COMMAND, login_password)],
        },
        fallbacks=[CommandHandler("cancel", cancel)],
    )

    ticket_conv = ConversationHandler(
        entry_points=[MessageHandler(filters.Regex("^🎫 تیکت پشتیبانی$"), handle_message)],
        states={
            STATE_TICKET_SUBJECT: [MessageHandler(filters.TEXT & ~filters.COMMAND, ticket_subject)],
            STATE_TICKET_BODY: [MessageHandler(filters.TEXT & ~filters.COMMAND, ticket_body)],
        },
        fallbacks=[CommandHandler("cancel", cancel)],
    )

    app.add_handler(CommandHandler("start", start))
    app.add_handler(login_conv)
    app.add_handler(ticket_conv)
    app.add_handler(CallbackQueryHandler(callback_handler))
    app.add_handler(MessageHandler(filters.TEXT & ~filters.COMMAND, handle_message))

    logger.info("ربات بله NetboxVPN شروع به کار کرد...")
    app.run_polling(allowed_updates=Update.ALL_TYPES)


if __name__ == "__main__":
    main()
