# Firebase Setup Guide for SmartDoc AI

## ✅ What's Been Done
1. ✅ Created `android/app/google-services.json` (template)
2. ✅ Created `ios/Runner/GoogleService-Info.plist` (template)
3. ✅ Created `lib/firebase_options.dart` (auto-generated config)
4. ✅ Updated `lib/main.dart` to initialize Firebase on app startup

## 📋 Next Steps: Add Your Real Firebase Credentials

### Step 1: Create Firebase Project (If you don't have one)
1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click **"Create a project"**
3. Name: `smartdoc-ai` (or your choice)
4. Enable Google Analytics ✓

### Step 2: Register Android App
1. In Firebase Console, click **"Add app"** → **Android**
2. **Package name**: `com.smartdoc.ai`
3. Download `google-services.json`
4. Replace the template file at: `android/app/google-services.json`

### Step 3: Register iOS App  
1. In Firebase Console, click **"Add app"** → **iOS**
2. **Bundle ID**: `com.smartdoc.ai`
3. Download `GoogleService-Info.plist`
4. Replace the template file at: `ios/Runner/GoogleService-Info.plist`

### Step 4: Update firebase_options.dart (AUTOMATED)
Run this command to auto-generate with real credentials:
```bash
# Install FlutterFire CLI
flutter pub global activate flutterfire_cli

# Configure Firebase (auto-fills firebase_options.dart)
flutterfire configure
```

**Or** manually replace the placeholders in `lib/firebase_options.dart`:
- `YOUR_PROJECT_ID` → Your Firebase Project ID
- `YOUR_GCM_SENDER_ID` → Your Sender ID (from google-services.json)
- `YOUR_API_KEY` → Your API Key
- Other placeholders with corresponding values from Firebase Console

### Step 5: Build & Test
```bash
flutter pub get
flutter run
```

## 📁 File Structure
```
smartdoc-ai/
├── android/
│   └── app/
│       └── google-services.json          ← Add real credentials here
├── ios/
│   └── Runner/
│       └── GoogleService-Info.plist      ← Add real credentials here
├── lib/
│   ├── firebase_options.dart             ← Auto-configured by FlutterFire CLI
│   └── main.dart                         ← ✅ Firebase initialized
└── pubspec.yaml                          ← ✅ Firebase deps already added
```

## 🔧 What Firebase Analytics Does
- Tracks app opens, crashes, and user events
- Provides real-time dashboards
- Helps understand user behavior
- Data appears in Firebase Console → Analytics dashboard

## ⚠️ Important Notes
- **DO NOT commit real credentials** to version control
- Add these files to `.gitignore`:
  ```
  android/app/google-services.json
  ios/Runner/GoogleService-Info.plist
  ```
- Keep template versions in `.gitignore` as reference
- Each team member needs their own Firebase project credentials

## 🚀 Verify Setup
After completing steps above:
1. Run: `flutter clean && flutter pub get`
2. Run: `flutter run -v` (verbose to see Firebase init logs)
3. Open Firebase Console → Analytics tab
4. You should see real-time analytics data within seconds

## 📞 Troubleshooting

**Error: "com.google.android.gms:play-services-base" not found**
- Your `google-services.json` likely has placeholder values
- Go back to Step 2, download real file from Firebase

**Error: "Firebase not initialized on iOS"**
- Ensure `GoogleService-Info.plist` is in Xcode build
- Run: `cd ios && pod install && cd ..`

**No analytics appearing**
- Verify Firebase init succeeded (check logs)
- Wait 30+ seconds (analytics batches events)
- Check Firebase Console → Analytics → Realtime

## ✨ Next Steps After Firebase Setup
- Configure Crashlytics for error tracking
- Set up Remote Config for feature flags
- Add custom events to your AnalyticsService
