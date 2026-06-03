Release build automation and instructions

This repository includes CI workflows to build release artifacts for Android and a template for iOS.

Android (CI):
- There's a GitHub Actions workflow at `.github/workflows/android_build.yml` which:
  - generates a keystore (using `scripts/generate_keystore.sh`) unless you provide secrets
  - runs `flutter build appbundle --release`
  - uploads the resulting `app-release.aab` and the signing files as artifacts

To run locally (release APK):
```bash
cd flutter_app
flutter pub get
flutter build apk --release
# output: build/app/outputs/flutter-apk/app-release.apk
```

To run locally on Windows using the helper script:
```powershell
cd .\scripts
.\build_android_release.ps1
```

iOS:
- Building an IPA requires macOS and Apple Developer credentials.
- A template workflow is available at `.github/workflows/ios_build.yml`.
- You must provide App Store Connect signing secrets for the workflow.

If you want, I can help you set up the Apple signing secrets and finalize the iOS build settings.
