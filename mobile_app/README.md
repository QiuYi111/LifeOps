# LifeOps Mobile App

A priority-based time management mobile app with CalDAV two-way synchronization.

## 🚀 Features

- **Priority-Based Scheduling**: P0 (Survival), P1 (Deep Work), P2 (Collaboration), P3 (Shallow)
- **Constitution-Based Rules**: P0 tasks are immutable, P1 tasks cannot be fragmented
- **CalDAV Two-Way Sync**: Works with Google Calendar, Apple iCloud, Outlook, Nextcloud, and any RFC4791-compliant server
- **Offline-First**: Local SQLite database with background sync
- **Conflict Resolution**: Smart resolution based on priority and modification time

## 📱 Tech Stack

### Mobile App (Flutter)
- **Flutter**: Cross-platform UI framework
- **Drift**: Type-safe SQLite database
- **Riverpod**: Reactive state management
- **Material 3**: Modern UI design

### Backend (Node.js + TypeScript)
- **Express**: REST API server
- **tsdav**: CalDAV client library
- **OAuth2**: Google and Microsoft authentication
- **Winston**: Logging

## 🏗️ Architecture

```
Mobile App (Flutter)
    ↓ (REST API)
Backend (Node.js + tsdav)
    ↓ (CalDAV)
CalDAV Servers (Google, Apple, Outlook, Nextcloud, etc.)
```

## 📦 Installation

### Prerequisites

- Flutter SDK (>=3.0.0)
- Node.js (>=18.0.0)
- npm or yarn

### 1. Clone the Repository

```bash
git clone https://github.com/yourusername/lifeops.git
cd lifeops/mobile_app
```

### 2. Setup Backend

```bash
cd backend
npm install
cp .env.example .env
# Edit .env with your OAuth2 credentials
npm run dev
```

The backend will start on `http://localhost:3000`.

### 3. Setup Mobile App

```bash
# Install Flutter dependencies
cd ..
flutter pub get

# Run the app
flutter run
```

## 🔐 OAuth2 Setup

### Google Calendar

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create a new project or select existing
3. Enable Google Calendar API
4. Create OAuth2 credentials (Web application)
5. Add `http://localhost:3000/api/auth/google/callback` to authorized redirect URIs
6. Copy Client ID and Client Secret to `.env`

### Microsoft Outlook

1. Go to [Azure Portal](https://portal.azure.com/)
2. Register a new application
3. Add `https://outlook.office.com/Calendars.ReadWrite` permission
4. Add `http://localhost:3000/api/auth/outlook/callback` to redirect URIs
5. Copy Client ID and Client Secret to `.env`

## 📡 API Endpoints

### Sync

- `POST /api/sync/test-connection` - Test CalDAV connection
- `POST /api/sync/perform` - Perform two-way sync
- `GET /api/sync/providers` - Get supported providers

### Auth

- `GET /api/auth/google/url` - Get Google OAuth URL
- `GET /api/auth/google/callback` - Google OAuth callback
- `GET /api/auth/outlook/url` - Get Outlook OAuth URL
- `GET /api/auth/outlook/callback` - Outlook OAuth callback
- `POST /api/auth/refresh` - Refresh access token

## 🗄️ Database Schema

### Tasks Table

```sql
CREATE TABLE tasks (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  description TEXT,
  priority TEXT NOT NULL, -- P0, P1, P2, P3
  start_time INTEGER NOT NULL,
  end_time INTEGER NOT NULL,
  status TEXT NOT NULL, -- pending, done, cancelled
  recurrence TEXT, -- RFC5545 RRULE
  caldav_uri TEXT,
  caldav_etag TEXT,
  last_modified INTEGER NOT NULL,
  synced_at INTEGER,
  deleted BOOLEAN DEFAULT 0
);
```

### Calendars Table

```sql
CREATE TABLE calendars (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  provider TEXT NOT NULL, -- google, apple, outlook, nextcloud
  display_name TEXT,
  color TEXT,
  caldav_url TEXT NOT NULL,
  username TEXT,
  access_token TEXT,
  refresh_token TEXT,
  is_active BOOLEAN DEFAULT 1,
  last_sync INTEGER
);
```

## 🔄 Sync Algorithm

1. **Pull Remote Changes**: Fetch events modified since `lastSync`
2. **Push Local Changes**: Upload new/modified/deleted tasks
3. **Conflict Detection**: Compare ETags and modification times
4. **Conflict Resolution**:
   - P0 tasks: Local always wins (immutable)
   - P1 tasks: Preserve integrity (no fragmentation)
   - P2/P3 tasks: Most recent modification wins
5. **Update Sync Token**: Store new `lastSync` timestamp

## 📱 Usage

1. **Add a Task**: Tap the + button, enter title, select priority, set time
2. **Sync**: Pull down or tap sync icon
3. **Connect Calendar**: Go to Settings > Add Calendar > Select provider

## 🎨 Priority System

- **P0 (Red)**: Survival - Sleep, Meals, Health emergencies (Cannot be moved)
- **P1 (Yellow)**: Deep Work - Coding, Writing, Core creative tasks (Cannot be fragmented)
- **P2 (Blue)**: Collaboration - Meetings, Syncs, Interviews (Flexible)
- **P3 (Green)**: Shallow Work - Chores, Errands, Emails (Dispensable)

## 🛠️ Development

### Run Tests

```bash
# Backend
cd backend
npm test

# Mobile
flutter test
```

### Build

```bash
# Android
flutter build apk

# iOS
flutter build ios
```

## 📄 License

MIT License - See LICENSE file for details

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add some amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📞 Support

- GitHub Issues: [https://github.com/yourusername/lifeops/issues](https://github.com/yourusername/lifeops/issues)
- Documentation: [https://docs.lifeops.app](https://docs.lifeops.app)

## 🙏 Acknowledgments

- [CalDAV RFC4791](https://datatracker.ietf.org/doc/html/rfc4791)
- [iCalendar RFC5545](https://datatracker.ietf.org/doc/html/rfc5545)
- [tsdav](https://github.com/natelindev/tsdav)
- [Flutter](https://flutter.dev)
- [Drift](https://drift.simonbinder.eu/)
