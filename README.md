# MediCare HMS

Flutter app with Supabase Auth and Supabase-hosted data. The old local SQLite
server is not used by the app.

## Run locally

```powershell
flutter pub get
flutter run
```

## Deploy the web app to Vercel

Install the Vercel CLI and log in once:

```powershell
npm install --global vercel
vercel login
```

Then run from the project directory:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\deploy_vercel.ps1
```

The script builds Flutter Web locally and deploys the static output to Vercel.
The app continues to use Supabase as its backend.

## Build an Android APK

```powershell
flutter build apk --release
```

The APK is written to
`build\app\outputs\flutter-apk\app-release.apk`. This project currently uses
the Android debug signing key for release builds, which is suitable for direct
testing/sideloading but not for publishing to Google Play.
