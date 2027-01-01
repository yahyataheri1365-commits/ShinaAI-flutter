# ShinaAI: Flutter source

This is the app's Flutter project. The android/ and ios/ folders are made by Flutter on your computer:

```
flutter create --platforms android,ios --org com.oryqen --project-name app_runtime .
node tools/setup-android.mjs        # package name, app name, permissions
flutter pub get
flutter build apk --release         # Direct install APK
flutter build appbundle --release   # Google Play Store AAB
```

iPhone (needs a Mac with Xcode): `cd ios && pod install && cd ..`, then `flutter build ipa`.
The screens live in assets/app.json; lib/ is the runtime that draws them.
