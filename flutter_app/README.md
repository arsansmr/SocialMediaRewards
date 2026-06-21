# SocialMediaRewards Flutter Client

این پوشه حاوی اسکلت اولیه اپ موبایل فلاتر برای SocialMediaRewards است.

## پیش‌نیازها

- Flutter SDK
- Android emulator یا دستگاه اندروید

## نصب

1. وارد پوشه `flutter_app` شوید:

```powershell
cd flutter_app
```

2. اگر هنوز پوشه‌های native پروژه وجود ندارند، ابتدا پروژه فلاتر را بسازید:

```powershell
flutter create .
```

3. وابستگی‌ها را نصب کنید:

```powershell
flutter pub get
```

## اجرا

```powershell
flutter run
```

## ساخت برای انتشار

- برای اندروید:

```powershell
flutter build appbundle --release --dart-define=API_BASE_URL=http://<LOCAL_IP>:8000/api/v1
```

- برای ویندوز:

```powershell
flutter build windows --release
```

> توجه: ساخت با پلاگین‌ها روی ویندوز نیاز به پشتیبانی از symlink دارد. اگر خطای symlink دریافت کردید، باید "Developer Mode" را در تنظیمات ویندوز فعال کنید.

## اسکریپت‌های بسته‌بندی

- `flutter_app/scripts/build_windows_release.ps1` - ساخت نسخه‌ی ویندوز.
- `flutter_app/scripts/package_windows_release.ps1` - بسته‌بندی خروجی ویندوز در یک فایل ZIP در پوشه `release`.

برای ساخت و بسته‌بندی می‌توانید از این دو اسکریپت استفاده کنید:

```powershell
cd flutter_app\scripts
.\build_windows_release.ps1
.\package_windows_release.ps1
```

## شخصی‌سازی آدرس API

اگر `API_BASE_URL` تعریف نشده باشد، اپ به صورت پیش‌فرض از چند آدرس محلی برای Android استفاده می‌کند تا هم روی شبیه‌ساز و هم دستگاه واقعی بهتر کار کند.

برای اجرای روی دستگاه واقعی یا اگر backend روی یک آدرس شبکه محلی قرار دارد، backend باید با `--host 0.0.0.0` اجرا شود و بهتر است آدرس API را به صورت صریح تعریف کنید:

```powershell
flutter run --dart-define=API_BASE_URL=http://192.168.5.15:8000/api/v1
```

اگر دستگاه فیزیکی به شبکه‌ی محلی میزبان دسترسی مستقیم ندارد، روش پایدارتر این است که از USB reverse استفاده کنید:

```powershell
..\run_mobile_usb.ps1
```

این اسکریپت `adb reverse tcp:8000 tcp:8000` را تنظیم می‌کند و اپ را با `API_BASE_URL=http://127.0.0.1:8000/api/v1` اجرا می‌کند.

اگر API در دسترس نبود، اپ اکنون به صورت خودکار چند آدرس محلی دیگر را نیز امتحان می‌کند.

اگر روی iOS شبیه‌ساز اجرا می‌کنید، آدرس می‌تواند `http://127.0.0.1:8000/api/v1` باشد.
