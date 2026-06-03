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

## شخصی‌سازی آدرس API

اگر از شبیه‌ساز اندروید استفاده می‌کنید، آدرس backend در `lib/services/api_service.dart` روی `http://10.0.2.2:8000/api/v1` تنظیم شده است.

اگر از دستگاه واقعی یا iOS استفاده می‌کنید، آدرس را به `http://<LOCAL_IP>:8000/api/v1` تغییر دهید.
