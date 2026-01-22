# 🚀 LifeOps Mobile App - Deployment Guide

Complete guide for deploying LifeOps to the Google Play Store and Apple App Store.

## 📋 Prerequisites

1. **Google Play Console Account** - For Android distribution
2. **Apple Developer Account** - For iOS distribution ($99/year)
3. **OAuth2 Credentials** - Google Cloud Console & Azure Portal

## 🎨 App Icons & Assets

### Generate App Icons

```bash
./scripts/generate_app_icons.sh
```

Or manually create:
- **Source**: 1024x1024 PNG at `mobile_app/assets/app_icon_source.png`
- **Background**: LifeOps blue (#2196F3)
- **Foreground**: White "L" logo with "LifeOps" text

### Screenshot Requirements

| Platform | Sizes Needed | Format |
|----------|--------------|--------|
| Android | Phone (6.5" & 5.5"), Tablet | PNG or JPG |
| iOS      | 6.7", 6.5", 5.5" iPhone + iPad Pro | PNG |

Generate screenshots using:
- Device frame simulators
- Screenshot maker tools
- Figma/Sketch mockups

---

## 🤖 Android Deployment (Play Store)

### 1. Setup Project

```bash
cd mobile_app
flutter pub get
flutter build appbundle --release
```

Output: `build/app/outputs/bundle/release/app-release.aab`

### 2. Configure Signing

Create `mobile_app/android/key.properties`:

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=YOUR_KEY_ALIAS
storeFile=/path/to/your/keystore.jks
```

**IMPORTANT**: Add `key.properties` to `.gitignore`!

Update `android/app/build.gradle` to read from `key.properties`.

### 3. Generate Keystore

```bash
keytool -genkey -v -keystore ~/lifeops_keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias lifeops
```

### 4. Upload to Play Console

1. Go to [Google Play Console](https://play.google.com/console)
2. Create new app
3. Fill in store listing:
   - **Name**: LifeOps
   - **Short description**: Priority-based time management with CalDAV sync
   - **Full description**: [See marketing copy below]
   - **Screenshots**: Upload at least 2
4. Upload AAB file
5. Complete content questionnaire
6. Submit for review

### Play Store Listing

**Title**: LifeOps - Priority Calendar

**Short Description**:
Smart time management with CalDAV sync. P0-P3 priorities protect your deep work.

**Full Description**:
```
LifeOps is a priority-based calendar app that ensures what matters most never gets compromised.

🎯 PRIORITY-BASED SCHEDULING
• P0 (Red): Survival tasks - Sleep, Meals, Health. Cannot be moved.
• P1 (Yellow): Deep Work - Coding, Writing, Core creative work. Cannot be fragmented.
• P2 (Blue): Collaboration - Meetings, Syncs, Interviews. Flexible.
• P3 (Green): Shallow Work - Chores, Errands, Emails. Dispensable.

🔄 CALDAV TWO-WAY SYNC
• Google Calendar
• Apple iCloud
• Microsoft Outlook
• Nextcloud, Radicale, and any RFC4791-compliant server

✨ KEY FEATURES
• Offline-first: Access your schedule anywhere
• Background sync: Automatic updates every 15 minutes
• Conflict resolution: P0/P1 tasks are constitutionally protected
• Beautiful UI: Material 3 design with dark mode

💡 PERFECT FOR
• Developers protecting deep work time
• Freelancers managing client commitments
• Students balancing study and life
• Anyone who values their time

Based on the proven LifeOps system used by thousands of productive people worldwide.
```

---

## 🍎 iOS Deployment (App Store)

### 1. Setup Project

Requires macOS with Xcode:

```bash
cd mobile_app
flutter pub get
flutter build ios --release
```

### 2. Configure Xcode

1. Open `ios/Runner.xcworkspace` in Xcode
2. Select "Runner" target
3. **Signing & Capabilities**:
   - Select your Team
   - Enable "Automatically manage signing"
4. **General**:
   - Bundle Identifier: `com.lifeops.lifeops.mobile`
   - Version: 1.0.0
   - Build: 1

### 3. Add Capabilities

In Xcode → Signing & Capabilities → + Capability:

- **Background Modes**
  - ✅ Background fetch
  - ✅ Background processing
- **Push Notifications**

### 4. Configure OAuth2

#### Google Calendar

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create OAuth 2.0 Client ID (iOS)
3. Bundle ID: `com.lifeops.lifeops.mobile`
4. Update `lib/services/oauth2_service.dart`:
   ```dart
   clientId: 'YOUR_ACTUAL_GOOGLE_CLIENT_ID'
   ```

#### Microsoft Outlook

1. Go to [Azure Portal](https://portal.azure.com/)
2. Register iOS app
3. Redirect URI: `msauth.com.lifeops.lifeops.mobile://auth`
4. Update `oauth2_service.dart` with client ID

### 5. Archive & Upload

```bash
open ios/Runner.xcworkspace
```

In Xcode:
1. Product → Archive
2. Wait for build
3. Distribute App → App Store Connect
4. Upload

### 6. App Store Connect

1. Go to [App Store Connect](https://appstoreconnect.apple.com)
2. Create new app
3. Fill in app information:
   - **Name**: LifeOps
   - **Primary Language**: English
   - **Bundle ID**: `com.lifeops.lifeops.mobile`
   - **SKU**: LIFEOPS001
4. Upload build from Xcode
5. Complete app information:
   - **Category**: Productivity
   - **Age Rating**: 4+ (for calendar access)
   - **Screenshots**: Upload for all device sizes
6. Submit for review

---

## 🔐 OAuth2 Setup Guide

### Google Calendar

1. **Create Project**:
   ```
   https://console.cloud.google.com/projectcreate
   ```

2. **Enable Calendar API**:
   ```
   https://console.cloud.google.com/apis/library/calendar-json.googleapis.com
   ```

3. **Create OAuth Client IDs**:

   **Android**:
   - Package name: `com.lifeops.lifeops_mobile`
   - SHA-1: Get from keystore
     ```bash
     keytool -list -v -keystore ~/lifeops_keystore.jks
     ```

   **iOS**:
   - Bundle ID: `com.lifeops.lifeops.mobile`
   - Team ID: Your Apple Team ID

4. **Update Code**:
   Edit `lib/services/oauth2_service.dart`:
   ```dart
   'google': OAuth2Config(
     clientId: 'YOUR_ANDROID_CLIENT_ID', // or iOS
     redirectUri: 'com.lifeops.lifeops.mobile:/oauth2callback',
     // ... rest of config
   ),
   ```

### Microsoft Outlook

1. **Register App**:
   ```
   https://portal.azure.com/#blade/Microsoft_AAD_RegisteredApps/ApplicationsListBlade
   ```

2. **Add Redirect URIs**:
   - Android: `com.lifeops.lifeops.mobile:/oauth2callback`
   - iOS: `msauth.com.lifeops.lifeops.mobile://auth`

3. **Copy Client ID** and update `oauth2_service.dart`

---

## 📊 Versioning

Use semantic versioning: `MAJOR.MINOR.PATCH`

- **MAJOR**: Breaking changes
- **MINOR**: New features
- **PATCH**: Bug fixes

Example releases:
- `1.0.0`: Initial release
- `1.1.0`: Add OAuth2 support
- `1.1.1`: Fix sync bug

Update in:
- `pubspec.yaml`: `version: 1.0.0+1`
- iOS: Xcode build settings
- Android: `build.gradle` `versionCode` and `versionName`

---

## 🧪 Testing Before Release

### Pre-Release Checklist

- [ ] Test on Android (multiple screen sizes)
- [ ] Test on iOS (iPhone and iPad if supported)
- [ ] Verify OAuth2 flows (Google & Microsoft)
- [ ] Verify basic auth (Nextcloud, Radicale)
- [ ] Test two-way sync
- [ ] Test background sync
- [ ] Test offline mode
- [ ] Verify all CRUD operations
- [ ] Check error handling
- [ ] Verify dark/light mode
- [ ] Test on slow networks

### Beta Testing

**Android**: Play Console → Internal Test → Closed Test → Open Test

**iOS**: TestFlight (up to 10,000 testers)

---

## 📈 Post-Launch

### Monitor Analytics

- **Crashlytics**: Set up Firebase Crashlytics
- **Analytics**: Google Analytics for Firebase / App Store Connect
- **Performance**: Monitor sync success rates

### User Feedback

- Respond to reviews
- Track feature requests
- Monitor crash reports
- A/B test new features

---

## 🔄 Updates & Maintenance

### Release Process

1. Test thoroughly
2. Bump version in `pubspec.yaml`
3. Build and test release artifacts
4. Deploy to Play Console / App Store Connect
5. Add release notes
6. Submit for review
7. Monitor first week after release

### Rollback Plan

If critical bug found:
- **Android**: Publish new version immediately (faster than rollback)
- **iOS**: Request expedited review for hotfix

---

## 📞 Support

For deployment issues:
- GitHub Issues: https://github.com/yourusername/lifeops/issues
- Documentation: https://docs.lifeops.app

---

**Good luck with your release! 🚀**
