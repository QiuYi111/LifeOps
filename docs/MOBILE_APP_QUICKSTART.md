# 🚀 LifeOps Mobile App - Quick Start Guide

## 📱 Overview

This guide will help you transform LifeOps from a GitOps/Feishu system into a real mobile app with CalDAV sync capabilities.

## 🎯 What We've Built

### 1. **Flutter Mobile App** (`mobile_app/`)
- ✅ Material 3 UI with dark/light mode
- ✅ SQLite database with Drift ORM
- ✅ Priority-based task management (P0-P3)
- ✅ Add/Edit/Delete tasks
- ✅ Day/Week/Month calendar views
- ✅ Conflict resolution based on Constitution

### 2. **Node.js Backend** (`mobile_app/backend/`)
- ✅ REST API for CalDAV sync
- ✅ OAuth2 authentication (Google, Microsoft)
- ✅ Two-way sync with CalDAV servers
- ✅ Conflict detection and resolution
- ✅ Comprehensive logging

### 3. **Migration Tool** (`scripts/migrate_to_caldav.py`)
- ✅ Convert existing `schedule.json` to iCalendar format
- ✅ Import into any CalDAV server

## 📦 Installation Steps

### Step 1: Install Prerequisites

#### Install Flutter SDK
```bash
# macOS
brew install flutter

# Verify installation
flutter doctor
```

#### Install Node.js
```bash
# macOS
brew install node

# Verify installation
node --version  # Should be >= 18.0.0
npm --version
```

### Step 2: Setup Backend

```bash
cd mobile_app/backend

# Install dependencies
npm install

# Copy environment file
cp .env.example .env

# Edit .env with your OAuth2 credentials
nano .env
```

#### Get Google Calendar OAuth2 Credentials

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create a new project or select existing
3. Navigate to: **APIs & Services** → **Credentials**
4. Click **Create Credentials** → **OAuth client ID**
5. Application type: **Web application**
6. Authorized redirect URIs:
   ```
   http://localhost:3000/api/auth/google/callback
   ```
7. Copy Client ID and Client Secret to `.env`

#### Start Backend Server

```bash
npm run dev
```

Backend will run on `http://localhost:3000`

### Step 3: Setup Mobile App

```bash
cd mobile_app

# Install Flutter dependencies
flutter pub get

# Run on connected device/emulator
flutter run
```

## 🔄 Migrate Existing Data

### Option 1: Export to CalDAV Server

```bash
cd /Users/jingyi/LifeOps
python3 scripts/migrate_to_caldav.py
```

This creates `lifeops_export.ics` which you can import into:
- Google Calendar
- Apple iCloud
- Microsoft Outlook
- Nextcloud
- Any CalDAV server

### Option 2: Import Directly in App

1. Open LifeOps mobile app
2. Go to **Settings** → **Import Data**
3. Select `schedule.json`
4. Tasks will be imported into local database

## 🔗 Connect to CalDAV Server

### Google Calendar

1. Open app → **Settings** → **Add Calendar**
2. Select **Google Calendar**
3. Tap **Connect**
4. Sign in with Google account
5. Grant calendar permissions
6. Select calendars to sync

### Apple iCloud

1. Open app → **Settings** → **Add Calendar**
2. Select **Apple iCloud**
3. Enter email and **app-specific password**
4. Tap **Connect**

To generate app-specific password:
1. Go to [appleid.apple.com](https://appleid.apple.com)
2. Sign in → **Sign-In and Security**
3. Generate app-specific password for LifeOps

### Microsoft Outlook

1. Open app → **Settings** → **Add Calendar**
2. Select **Microsoft Outlook**
3. Tap **Connect**
4. Sign in with Microsoft account
5. Grant calendar permissions

### Generic CalDAV (Nextcloud, Radicale, etc.)

1. Open app → **Settings** → **Add Calendar**
2. Select **Custom CalDAV**
3. Enter server URL, username, password
4. Tap **Connect**

## 📊 Sync Algorithm

The app uses a **Constitution-based conflict resolution** strategy:

### Priority Rules

1. **P0 (Survival)**: Local always wins (immutable)
2. **P1 (Deep Work)**: Preserve integrity (no fragmentation)
3. **P2/P3 (Collaboration/Shallow)**: Most recent modification wins

### Sync Flow

```
1. Pull remote changes (since lastSync)
2. Push local changes
3. Detect conflicts (same event, different ETags)
4. Resolve conflicts based on rules
5. Update sync timestamp
```

## 🎨 Priority System

| Priority | Color | Name | Rule |
|----------|-------|------|------|
| P0 | 🔴 Red | Survival | Cannot be moved, shortened, or overlapped |
| P1 | 🟡 Yellow | Deep Work | Cannot be fragmented, holds ground vs P2/P3 |
| P2 | 🔵 Blue | Collaboration | Flexible, can reschedule for P0/P1 |
| P3 | 🟢 Green | Shallow Work | Dispensable, first to be sacrificed |

## 🧪 Testing

### Test Backend Sync

```bash
# Test CalDAV connection
curl -X POST http://localhost:3000/api/sync/test-connection \
  -H "Content-Type: application/json" \
  -d '{
    "serverUrl": "https://apidata.googleusercontent.com/caldav/v2/",
    "username": "your_email@gmail.com",
    "token": "your_access_token"
  }'
```

### Test Mobile App

```bash
# Run unit tests
flutter test

# Run integration tests
flutter test integration_test/

# Build APK (Android)
flutter build apk

# Build IPA (iOS)
flutter build ios
```

## 📱 App Features

### 1. Quick Add

Natural language parsing:
- "P1 Deep work 2pm-5pm tomorrow"
- "P0 Lunch 12pm-1pm"
- "Meeting P2 3pm-4pm Friday"

### 2. Smart Notifications

- P0/P1: Non-dismissable reminders
- P2/P3: Flexible reminders
- Travel time alerts

### 3. Calendar Views

- **Day View**: Detailed task list
- **Week View**: Weekly overview
- **Month View**: Monthly planning
- **Agenda View**: Filtered by priority

### 4. Offline Support

- All data stored locally
- Background sync when connected
- Conflict resolution queue

## 🚀 Deployment

### Android (Play Store)

```bash
# Build release APK
flutter build apk --release

# Or build App Bundle
flutter build appbundle --release
```

Upload to [Google Play Console](https://play.google.com/console)

### iOS (App Store)

```bash
# Build release IPA
flutter build ios --release

# Archive and upload
open ios/Runner.xcworkspace
```

Upload via [Xcode](https://developer.apple.com/xcode/)

### Backend Deployment

#### Deploy to Railway

```bash
# Install Railway CLI
npm install -g railway

# Login and deploy
railway login
railway init
railway up
```

#### Deploy to Render

1. Connect GitHub repo to [Render](https://render.com)
2. Create new Web Service
3. Auto-deploy on push to `main`

## 📚 File Structure

```
mobile_app/
├── lib/
│   ├── main.dart                 # App entry point
│   ├── models/
│   │   └── database.dart         # Drift database schema
│   ├── providers/
│   │   └── task_provider.dart    # Riverpod state management
│   ├── screens/
│   │   ├── home/
│   │   │   ├── home_screen.dart  # Main home screen
│   │   │   └── widgets/
│   │   │       └── task_card.dart
│   │   ├── calendar/
│   │   └── settings/
│   └── services/
│       └── caldav_sync.dart      # CalDAV sync engine
├── backend/
│   ├── src/
│   │   ├── index.ts              # Express server
│   │   ├── routes/
│   │   │   ├── sync.ts           # Sync endpoints
│   │   │   └── auth.ts           # OAuth2 endpoints
│   │   ├── services/
│   │   │   └── caldav.ts         # CalDAV client wrapper
│   │   └── utils/
│   │       └── logger.ts         # Winston logger
│   ├── package.json
│   └── tsconfig.json
└── pubspec.yaml                   # Flutter dependencies
```

## 🔧 Troubleshooting

### Backend Won't Start

```bash
# Check if port 3000 is in use
lsof -i :3000

# Kill process
kill -9 <PID>

# Use different port
PORT=3001 npm run dev
```

### Flutter Build Errors

```bash
# Clean and rebuild
flutter clean
flutter pub get
flutter run
```

### CalDAV Sync Fails

1. Check backend logs: `tail -f backend/logs/combined.log`
2. Verify OAuth2 credentials in `.env`
3. Test connection with `/api/sync/test-connection`
4. Check server URL and credentials

## 📖 Resources

- [Flutter Documentation](https://flutter.dev/docs)
- [Drift Database](https://drift.simonbinder.eu/)
- [CalDAV RFC4791](https://datatracker.ietf.org/doc/html/rfc4791)
- [iCalendar RFC5545](https://datatracker.ietf.org/doc/html/rfc5545)
- [tsdav Library](https://github.com/natelindev/tsdav)

## 🤝 Contributing

We welcome contributions! Please see [CONTRIBUTING.md](../CONTRIBUTING.md) for guidelines.

## 📄 License

MIT License - See [LICENSE](../LICENSE) for details

---

**Built with ❤️ by the LifeOps team**

Sources:
- [Flutter vs React Native 2025](https://browserstack.com/guide/flutter-vs-react-native)
- [tsdav CalDAV Client](https://github.com/natelindev/tsdav)
- [python-caldav](https://github.com/python-caldav/caldav)
- [Two-Way Calendar Sync Guide](http://oreateai.com/blog/a-complete-guide-to-achieving-twoway-synchronization-between-apple-calendar-and-reminders-using-shortcuts/bafa13b64525abc6c43f324d532ac97c)
