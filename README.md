# SocialMediaRewards Telegram Bot

این پروژه یک ربات تلگرام برای مدیریت پاداش‌های اجتماعی (SocialMediaRewards) است که با استفاده از `python-telegram-bot` نوشته شده است.

## امکانات

- ثبت کاربران با شناسه اختصاصی
- امکان دعوت دوستان توسط لینک رفرال
- پنل امتیازات و سابقه کاربران
- وظایف روزانه برای پلتفرم‌های مختلف
- مدیریت لینک‌های وظایف از طریق دستورات ادمین
- پشتیبانی چند زبانه (فارسی/دری، انگلیسی، اردو)

## پیش‌نیازها

- Python 3.11 یا جدیدتر
- محیط مجازی پایتون

## نصب

1. ترمینال را در پوشه پروژه باز کنید:

```powershell
cd c:\Users\fsuhb\OneDrive\Desktop\SocialMediaRewards
```

2. یک محیط مجازی بسازید و فعال کنید:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
```

3. وابستگی‌ها را نصب کنید:

```powershell
pip install -r requirements.txt
```

4. یک فایل `.env` بر اساس `.env.example` بسازید و مقادیر مورد نیاز را اضافه کنید.

## پیکربندی

فایل `.env.example` شامل موارد زیر است:

```env
BOT_TOKEN=your-telegram-bot-token
BOT_USERNAME=SocialMediaRewards_bot
API_KEY=your-api-key
ADMIN_IDS=
USE_WEBHOOK=false
WEBHOOK_URL=https://yourdomain.example
WEBHOOK_PORT=8443
WEBHOOK_PATH=/telegram-webhook
```

- `BOT_TOKEN`: توکن ربات تلگرام
- `BOT_USERNAME`: نام کاربری ربات بدون @
- `API_KEY`: کلید امنیتی برای دسترسی به API موبایل
- `ADMIN_IDS`: شناسه‌های ادمین جدا شده با کاما
- `USE_WEBHOOK`: اگر می‌خواهید webhook فعال شود، مقدار آن را `true` قرار دهید
- `WEBHOOK_URL`: آدرس HTTPS عمومی برای webhook
- `WEBHOOK_PORT`: پورت webhook
- `WEBHOOK_PATH`: مسیر webhook

## اجرای ربات

```powershell
python main.py
```

## دستورات اصلی

- `/start` - نمایش صفحه شروع و ثبت کاربر
- `/help` - نمایش راهنمای ربات
- `/profile` - مشاهده پروفایل و وضعیت کاربر
- `/score` - مشاهده پنل امتیازات
- `/settask <platform> <link>` - فعال یا به‌روزرسانی لینک پلتفرم (فقط ادمین)
- `/cleartask <platform>` - غیرفعال کردن پلتفرم (فقط ادمین)

## نکات مهم

- ذخیره‌سازی اصلی این پروژه اکنون یک فایل SQLite به نام `smr.db` است.
- اگر فایل‌های قدیمی `user_ids.json` یا `task_status.json` وجود داشته باشند، برنامه به صورت خودکار از آن‌ها پشتیبانی یا داده‌ها را مهاجرت می‌کند، ولی این فایل‌ها دیگر به عنوان بخشی از کد منبع نگه‌داری نمی‌شوند.
- فایل‌های داده محلی `smr.db`, `user_ids.json` و `task_status.json` در `.gitignore` قرار دارند و نباید در گیت ثبت شوند.
- برای لینک‌های دعوت، `BOT_USERNAME` باید صحیح تنظیم شده باشد.

## بررسی صحت کد

برای بررسی نحوی کد از این دستور استفاده کنید:

```powershell
python -m py_compile main.py
```

## تست واحد

برای اجرای تست‌ها:

```powershell
pytest
```

## اپ موبایل حرفه‌ای

این پروژه اکنون شامل یک backend موبایل و یک رابط کاربری وب حرفه‌ای (PWA) است.

### راه‌اندازی backend موبایل

1. در محیط مجازی پایتون فعال شوید.
2. وابستگی‌ها را نصب کنید:

```powershell
pip install -r requirements.txt
```

3. سرور API را اجرا کنید:

```powershell
# اگر uvicorn در محیط مجازی نصب شده است، از این دستور استفاده کنید:
.\.venv\Scripts\python.exe -m uvicorn mobile_api:app --reload --host 0.0.0.0 --port 8000
```

یا از اسکریپت راه‌انداز استفاده کنید:

```powershell
.\start_backend.ps1
```

4. اپ وب از `http://127.0.0.1:8000/` در همان دستگاه قابل دسترسی است.

> برای اجرای اپ موبایل روی دستگاه فیزیکی، backend باید روی همه اینترفیس‌ها (`0.0.0.0`) اجرا شود.
> اگر دستگاه روی همان شبکه محلی نیست یا اتصال شبکه ناپایدار است، از فوروارد USB استفاده کنید:
>
> ```powershell
> .\run_mobile_usb.ps1
> ```

## دسترسی از دستگاه‌های دیگر در شبکه (Troubleshooting)

اگر از موبایل یا دستگاه دیگری در همان شبکه محلی می‌خواهید به API دسترسی داشته باشید، نکات زیر را دنبال کنید تا از خطاهایی مثل "Connection timed out" جلوگیری شود:

- هنگام توسعه سرور را روی همه اینترفیس‌ها اجرا کنید (به جای 127.0.0.1):

```powershell
cd C:\Users\fsuhb\OneDrive\Desktop\SocialMediaRewards
.\.venv\Scripts\python.exe -m uvicorn mobile_api:app --reload --host 0.0.0.0 --port 8000
```

- اگر از دستگاه Android متصل با USB استفاده می‌کنید (یا می‌خواهید از شبیه‌ساز استفاده کنید) از `adb reverse` استفاده کنید تا `127.0.0.1:8000` روی دستگاه به میزبان متصل شود:

```powershell
.\run_mobile_usb.ps1
```

- برای بررسی سریع از موبایل یا دستگاه دیگر در همان شبکه امتحان کنید:

```bash
curl http://<YOUR_PC_IP>:8000/api/v1/status
# یا در مرورگر موبایل: http://<YOUR_PC_IP>:8000/api/v1/status
```

- اگر فایروال ویندوز مانع است، می‌توانید پورت را باز کنید (PowerShell با دسترسی Administrator):

```powershell
New-NetFirewallRule -DisplayName "SMR API 8000" -Direction Inbound -LocalPort 8000 -Protocol TCP -Action Allow
```

این نکات باید مشکل "Connection timed out" که ناشی از گوش نکردن سرور روی آدرس LAN یا بسته بودن پورت باشد را رفع کنند.

## Release v0.1.0 (2026-06-16)

This release includes a small but important connectivity improvement for mobile development:

- API: Added connection logging to help diagnose network issues when devices/emulators cannot reach the backend.
- Fallback: Mobile client now attempts `:8001` as a fallback when `:8000` is unreachable (useful for emulators and alternate dev ports).
- Scripts: `start_backend.ps1` now reads the `PORT` environment variable so you can run the backend on alternate ports (example: `PORT=8001`).

If you upgraded from an older local copy, run the backend on the desired port and point the mobile client accordingly or use USB reverse forwarding for Android emulators.

## Webhook تلگرام (اختیاری)

اگر می‌خواهید از polling استفاده نکنید و مشکل `409 Conflict` را کاهش دهید، می‌توانید ربات را با webhook اجرا کنید. برای این کار:

1. `WEBHOOK_URL` را در `.env` تنظیم کنید.
2. مقدار `USE_WEBHOOK=true` را فعال کنید.
3. اگر نیاز به URL عمومی HTTPS دارید، می‌توانید `ngrok` را نصب کنید:

```powershell
.\install_ngrok.ps1
```

4. سپس از `WEBHOOK_URL=https://<your-ngrok-id>.ngrok-free.app` و `WEBHOOK_PATH=/telegram-webhook` استفاده کنید.

> توجه: webhook فقط زمانی کار می‌کند که `WEBHOOK_URL` یک آدرس HTTPS معتبر باشد.

## اجرای دائمی و خودبازیابی (Keep backend and bot always running)

برای اینکه `mobile_api` و ربات تلگرام بصورت دائمی در پس‌زمینه اجرا شوند و در صورت کرش یا ری‌بوت سیستم دوباره بالا بیایند، چند اسکریپت PowerShell حرفه‌ای اضافه شده‌اند:

- `run_backend_forever.ps1` — اجرای `uvicorn mobile_api:app` روی `0.0.0.0:8000` و ری‌استارت خودکار در صورت خروج غیرمنتظره. لاگ‌ها در `backend_forever.log` ذخیره می‌شوند.
- `run_bot_forever.ps1` — اجرای `python main.py` همراه با ری‌استارت خودکار در صورت خطا. لاگ‌ها در `bot_forever.log` ذخیره می‌شوند.
- `start_clean.ps1` — پاک کردن نمونه‌های قدیمی `main.py` و `uvicorn` که از این پروژه اجرا شده‌اند، سپس راه‌اندازی backend و bot runners به صورت تمیز.
- `install_startup_task.ps1` — تلاش برای ایجاد Scheduled Task ویندوز `SMR Backend` و در صورت نداشتن دسترسی admin، ایجاد میانبر در پوشه Startup کاربر.
- `install_bot_startup_task.ps1` — تلاش برای ایجاد Scheduled Task ویندوز `SMR Bot` و در صورت نداشتن دسترسی admin، ایجاد میانبر در پوشه Startup کاربر.
- `start_all.ps1` — اجرای هم‌زمان بک‌اند و ربات در دو پنجره PowerShell جداگانه برای توسعه و تست سریع.
- `remove_startup_tasks.ps1` — حذف Scheduled Taskها و همچنین میانبرهای fallback موجود در پوشه Startup کاربر.

مراحل نصب و راه‌اندازی (اجرا با دسترسی ادمین برای نصب تسک‌ها):

```powershell
# به پوشه پروژه بروید
cd C:\Users\fsuhb\OneDrive\Desktop\SocialMediaRewards

# virtualenv را ایجاد یا فعال کنید
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt

# اجرای سریع backend و bot برای تست
.\.venv\Scripts\python.exe -m uvicorn mobile_api:app --reload --host 0.0.0.0 --port 8000
.\.venv\Scripts\python.exe main.py

# اجرای هر دو سرویس در پنجره‌های جدید با ری‌استارت خودکار
.\start_all.ps1

# راه‌اندازی تمیز، با حذف نمونه‌های قدیمی و اجرای هر دو سرویس
.\start_clean.ps1

# نصب هم‌زمان تسک‌های راه‌اندازی برای بک‌اند و ربات
Start-Process powershell -Verb runAs -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','.\install_startup_tasks.ps1'
```

> اگر گزینه `Run as administrator` در راست‌کلیک ظاهر نمی‌شود، PowerShell را از منوی Start باز کنید: دکمه ویندوز را بزنید، `powershell` را تایپ کنید، سپس روی `Windows PowerShell` راست‌کلیک و `Run as administrator` را انتخاب کنید.

> اگر باز هم با `Access is denied` مواجه شدید، تسک‌های سطح سیستم ساخته نمی‌شوند و اسکریپت به صورت خودکار میانبرهای `run_backend_forever.bat` و `run_bot_forever.bat` را در پوشه Startup کاربر ایجاد می‌کند.

> راه ساده‌تر: از فایل `run_elevated_install.bat` در پوشه پروژه استفاده کنید. روی آن راست‌کلیک کنید و `Run as administrator` را انتخاب کنید.

برای حذف تسک‌ها:

```powershell
.\remove_startup_tasks.ps1
```

این روش برای استفاده روی ویندوز و اجرای حرفه‌ای پروژه مناسب است. اگر می‌خواهید راه‌اندازی سرور لینوکس یا سرویس ویندوز (`nssm`) نیز داشته باشید، می‌توانم آن را هم اضافه کنم.

## انتشار وب‌اپ روی Vercel

برای انتشار سریع `web_app` روی Vercel (حساب رایگان)، مراحل زیر را انجام دهید:

1. در GitHub ریپوی خود را push کنید (یا یک مخزن جدید بسازید و push کنید).
2. در Vercel وارد شوید و پروژه جدید بسازید که از مخزن GitHub شما استفاده کند. اگر می‌خواهید از GitHub Actions برای دیپلوی استفاده کنید، کلیدهای زیر را در Settings -> Secrets ریپو اضافه کنید:
	- `VERCEL_TOKEN` — توکن API شخصی Vercel
	- `VERCEL_ORG_ID` — شناسه سازمان در Vercel
	- `VERCEL_PROJECT_ID` — شناسه پروژه در Vercel

3. فایل `vercel.json` در ریشه پروژه قرار دارد که مسیر `web_app` را به عنوان منبع استاتیک استفاده می‌کند.

4. پس از تنظیم Secrets، هر push به شاخه `main` باعث اجرای workflow `Deploy Web to Vercel` خواهد شد.

اگر ترجیح می‌دهید من برایتان عملیات دیپلوی را اجرا یا کمک کنم تا secrets را آماده کنید، بگویید تا راهنمایی گام‌به‌گام بدهم.

1. پس از اجرای سرور، مرورگر خود را باز کنید و آدرس زیر را وارد کنید:

```text
http://127.0.0.1:8000/
```

2. این صفحه یک رابط کاربری مدرن، واکنش‌گرا و PWA برای مدیریت وظایف، مشاهده پروفایل و سابقه کاربر ارائه می‌دهد.

3. به محض باز شدن صفحه، می‌توانید شناسه کاربری خود را وارد کنید و پروفایل خود را بارگذاری کنید.

4. اپ وب به عنوان PWA نصب‌پذیر است و روی دستگاه‌های موبایل و دسکتاپ عملکرد خوبی دارد.

### دانلود و نصب روی موبایل

- اگر می‌خواهید اپ را روی موبایل واقعی اجرا کنید، باید آدرس کامپیوتر خود را در همان شبکه خانگی پیدا کنید.
- روی ویندوز در PowerShell این دستور را اجرا کنید:

```powershell
ipconfig
```

- در بخش `Wireless LAN adapter` یا `Ethernet adapter`، آدرس `IPv4 Address` را پیدا کنید.
- سپس روی موبایل در مرورگر آدرس زیر را باز کنید:

```text
http://<PC_IP>:8000/
```

مثال:

```text
http://192.168.1.15:8000/
```

- پس از باز شدن صفحه در موبایل، از گزینه مرورگر `Add to Home screen` یا `Install app` استفاده کنید تا اپ مانند یک برنامه نصب شود.

### اسکلت اپ فلاتر

اگر می‌خواهید نسخه موبایل native را نیز بسازید، پوشه `flutter_app` شامل اسکلت اولیه است.

1. در پوشه `flutter_app` بروید:

```powershell
cd flutter_app
```

2. اگر هنوز پوشه‌های native ایجاد نشده‌اند، ابتدا پروژه فلاتر را بسازید:

```powershell
flutter create .
```

3. وابستگی‌های فلاتر را نصب کنید:

```powershell
flutter pub get
```

4. اپ را اجرا کنید (Android emulator یا دستگاه متصل شده):

```powershell
flutter run
```

5. برای انتشار روی Google Play پس از آماده‌سازی:

```powershell
flutter build appbundle
```

> آدرس API در فایل `flutter_app/lib/services/api_service.dart` به `http://10.0.2.2:8000/api/v1` تنظیم شده است تا روی شبیه‌ساز اندروید کار کند.
