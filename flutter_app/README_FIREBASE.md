راهنمای سریع پیکربندی Firebase برای این پروژه Flutter

این پروژه از Firebase Authentication (Google + Email/Password) استفاده می‌کند.
زیر گام‌ها را انجام دهید تا اپ روی دستگاه/شبیه‌ساز شما کار کند:

1) نصب FlutterFire CLI (یک‌بار):

   dart pub global activate flutterfire_cli

   اطمینان حاصل کنید مسیر `~/.pub-cache/bin` در PATH شما هست تا دستور `flutterfire` در دسترس باشد.

2) پیکربندی پروژه Firebase با FlutterFire (تعامل‌پذیر):

   از داخل پوشه `flutter_app` اجرا کنید:

```powershell
flutterfire configure
```

   - هنگام درخواست، وارد حساب Google خود شوید و پروژه Firebase موردنظر را انتخاب کنید.
   - خروجی گزینه‌ها به‌طور پیش‌فرض در `lib/firebase_options.dart` نوشته می‌شود.

3) آپلود فایل‌های پلتفرم

   - اندروید: پس از پیکربندی، فایل `google-services.json` را در `android/app/` قرار دهید.
   - iOS: فایل `GoogleService-Info.plist` را در `ios/Runner/` قرار دهید.

4) SHA-1 برای Google Sign-In (اندروید)

   اگر قصد دارید Google Sign-In روی اندروید را فعال کنید، SHA-1 اپ را به Firebase Console اضافه کنید:

```powershell
# debug keystore
keytool -list -v -keystore %USERPROFILE%\.android\debug.keystore -alias androiddebugkey -storepass android -keypass android
```

   برای release keystore از مسیر و اطلاعات keystore خود استفاده کنید.

5) فعال‌سازی روش ورود

   در Firebase Console > Authentication > Sign-in method، Google و Email/Password را فعال کنید.

6) اجرا و تست

   - پس از اتمام پیکربندی، در پوشه `flutter_app`:

```powershell
flutter pub get
flutter run
```

7) نکات عیب‌یابی

   - اگر `flutterfire configure` نتوانست اجرا شود، خروجی خطا را کپی کنید و به من بدهید تا کمک کنم.
   - اگر نمی‌خواهید `flutterfire` را اجرا کنید، می‌توانید مقادیر واقعی `FirebaseOptions` را دستی در `lib/firebase_options.dart` جایگزین کنید و فایل‌های `google-services.json` / `GoogleService-Info.plist` را آپلود کنید.

اگر مایلید، من می‌توانم:
- راهنمای اجرا را خودکار کنم (اسکریپت اجرا اضافه کنم)، یا
- اگر فایل‌های `google-services.json` و `GoogleService-Info.plist` را آپلود کنید، آن‌ها را در مکان صحیح قرار دهم و `lib/firebase_options.dart` را پر کنم.
