# LifeOps Mobile App - Architecture Design

## 📱 Tech Stack Decision

### **Mobile Framework: Flutter**
**Why Flutter in 2025:**
- ✅ Superior performance with custom rendering engine
- ✅ Better UI consistency across iOS/Android
- ✅ Hot reload for rapid development
- ✅ Mature ecosystem (170k+ developers)
- ✅ Built-in state management (Riverpod/Bloc)
- ✅ Excellent offline-first support (SQLite + Drift)

### **Backend: Node.js + TypeScript**
**Why:**
- ✅ Native CalDAV library support ([tsdav](https://github.com/natelindev/tsdav))
- ✅ Type safety across full stack
- ✅ Easy deployment (Vercel/Railway/Render)
- ✅ OAuth2 helpers built-in for Google/Apple/Microsoft

### **CalDAV Client: tsdav**
**Features:**
- WebDAV, CalDAV, CardDAV support
- Works in browser & Node.js
- OAuth2 & Basic Auth
- Well-documented JSON API

---

## 🏗️ System Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     Mobile App (Flutter)                    │
├─────────────────────────────────────────────────────────────┤
│  UI Layer          │  State Management   │  Services       │
│  - Material 3      │  - Riverpod         │  - Local DB     │
│  - iOS/Android     │  - Notifiers        │  - CalDAV Sync  │
│  - Adaptive        │  - AsyncValue       │  - Notifications│
└─────────────────────────────────────────────────────────────┘
                              ↓↑
┌─────────────────────────────────────────────────────────────┐
│                   Backend API (Node.js)                     │
├─────────────────────────────────────────────────────────────┤
│  REST API          │  CalDAV Layer        │  Auth           │
│  - GraphQL/REST    │  - tsdav client      │  - OAuth2       │
│  - Websocket       │  - Sync engine       │  - JWT          │
│  - Rate limiting   │  - Conflict resolve  │  - Refresh tokens│
└─────────────────────────────────────────────────────────────┘
                              ↓↑
┌─────────────────────────────────────────────────────────────┐
│                    CalDAV Servers                           │
├─────────────────────────────────────────────────────────────┤
│  Google Calendar  │  Apple iCloud  │  Outlook  │  Nextcloud  │
│  Radicale         │  SabreDAV      │  Baikal   │  Any RFC4791│
└─────────────────────────────────────────────────────────────┘
```

---

## 📊 Data Model

### **Local Storage (SQLite - Drift)**

```dart
// Table: tasks
@DataClassName('Task')
class Tasks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  TextColumn get priority => text()(); // P0, P1, P2, P3
  DateTimeColumn get startTime => dateTime()();
  DateTimeColumn get endTime => dateTime()();
  TextColumn get status => text()(); // pending, done, cancelled
  TextColumn get recurrence => text().nullable()(); // RFC5545 RRULE
  TextColumn get caldavUri => text().nullable()(); // Remote event URI
  TextColumn get caldavEtag => text().nullable()(); // For sync conflict detection
  DateTimeColumn get lastModified => dateTime()();
  DateTimeColumn get syncedAt => dateTime().nullable()();
  BoolColumn get deleted => boolean().withDefault(Constant(false))();
}

// Table: calendars
@DataClassName('Calendar'
class Calendars extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get provider => text()(); // google, apple, outlook, nextcloud
  TextColumn get displayName => text().nullable()();
  TextColumn get color => text().nullable()();
  TextColumn get caldavUrl => text()(); // CalDAV endpoint
  TextColumn get username => text().nullable()(); // For Basic Auth
  TextColumn get accessToken => text().nullable()(); // For OAuth2
  TextColumn get refreshToken => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(Constant(true))();
  DateTimeColumn get lastSync => dateTime().nullable()();
}

// Table: sync_logs
@DataClassName('SyncLog'
class SyncLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get calendarId => integer().references(Calendars, #id)();
  TextColumn get direction => text()(); // push, pull, two_way
  TextColumn get status => text()(); // success, error, partial
  IntColumn get eventsProcessed => integer()();
  TextColumn get errorMessage => text().nullable()();
  DateTimeColumn get timestamp => dateTime()();
}
```

---

## 🔄 Two-Way Sync Engine

### **Sync Strategy**

```typescript
interface SyncConfig {
  conflictResolution: 'local_wins' | 'remote_wins' | 'manual';
  syncInterval: number; // seconds
  retryAttempts: number;
}

class CalDAVSyncEngine {
  async sync(calendarId: number): Promise<SyncResult> {
    // 1. Pull remote changes (since lastSync)
    const remoteEvents = await fetchRemoteEvents(calendar);

    // 2. Push local changes
    const localChanges = await getLocalChanges(calendar);

    // 3. Detect conflicts (same event, different ETags)
    const conflicts = detectConflicts(remoteEvents, localChanges);

    // 4. Resolve conflicts based on Constitution rules
    const resolved = await resolveConflicts(conflicts);

    // 5. Apply updates
    await applyRemoteChanges(remoteEvents);
    await pushLocalChanges(localChanges);

    // 6. Update sync tokens
    await updateSyncTimestamp(calendarId);

    return { success: true, eventsProcessed: ... };
  }
}
```

### **Conflict Resolution (Constitution-Based)**

```typescript
function resolveConflict(local: Task, remote: CalDAVEvent): Task {
  // Rule 1: P0 tasks are immutable
  if (local.priority === 'P0') {
    return local; // Local always wins
  }

  // Rule 2: P1 tasks cannot be fragmented
  if (local.priority === 'P1' && isFragmented(remote)) {
    return local; // Preserve P1 integrity
  }

  // Rule 3: If modified locally within 1 hour, local wins
  const timeSinceLocalModify = Date.now() - local.lastModified;
  if (timeSinceLocalModify < 3600000) {
    return local;
  }

  // Rule 4: Remote wins for P2/P3 if no recent local changes
  return remote;
}
```

---

## 🔐 Authentication Flow

### **OAuth2 Providers**

```typescript
// Google Calendar
const googleAuth = {
  authUrl: 'https://accounts.google.com/o/oauth2/v2/auth',
  tokenUrl: 'https://oauth2.googleapis.com/token',
  scopes: ['https://www.googleapis.com/auth/calendar'],
  redirectUrl: 'lifeops://oauth-callback',
};

// Apple iCloud (Basic Auth via app-specific password)
const appleAuth = {
  caldavUrl: 'https://caldav.icloud.com',
  requiresAppPassword: true,
};

// Microsoft Outlook
const outlookAuth = {
  authUrl: 'https://login.microsoftonline.com/common/oauth2/v2.0/authorize',
  tokenUrl: 'https://login.microsoftonline.com/common/oauth2/v2.0/token',
  scopes: ['https://outlook.office.com/Calendars.ReadWrite'],
};

// Generic CalDAV (Nextcloud, Radicale, etc.)
const genericAuth = {
  supportsBasicAuth: true,
  supportsOAuth2: true,
  discoveryUrl: '/.well-known/caldav',
};
```

---

## 📱 Key Features

### **1. Priority-Based Scheduling**
- Drag-and-drop task priority assignment
- Color-coded by priority (P0: Red, P1: Yellow, P2: Blue, P3: Green)
- Automatic conflict detection based on Constitution

### **2. Offline-First Architecture**
- All data stored locally in SQLite
- Background sync when network available
- Conflict resolution queue

### **3. Smart Notifications**
- P0/P1 reminders (non-dismissable)
- P2/P3 flexible reminders
- Travel time alerts (if location data available)

### **4. Calendar Views**
- Day/Week/Month views
- Agenda view with priority filtering
- Unified view across all CalDAV calendars

### **5. Quick Add**
- Natural language parsing
  - "P1 Deep work 2pm-5pm tomorrow"
  - "P0 Lunch 12pm-1pm"
- Auto-detect priority and time from text

---

## 🚀 Implementation Roadmap

### **Phase 1: MVP (4-6 weeks)**
- [x] Flutter app with local SQLite storage
- [x] CRUD operations for tasks
- [x] Priority-based conflict detection
- [x] Basic UI (Material 3)

### **Phase 2: CalDAV Integration (3-4 weeks)**
- [ ] Node.js backend with tsdav
- [ ] Google Calendar OAuth2
- [ ] Two-way sync engine
- [ ] Conflict resolution UI

### **Phase 3: Multi-Provider Support (2-3 weeks)**
- [ ] Apple iCloud (app-specific password)
- [ ] Microsoft Outlook OAuth2
- [ ] Generic CalDAV (Nextcloud, Radicale)

### **Phase 4: Polish & Deploy (2-3 weeks)**
- [ ] Background sync (WorkManager on Android, BGTaskScheduler on iOS)
- [ ] Push notifications
- [ ] App Store & Play Store submission
- [ ] Documentation & user guides

---

## 🛠️ File Structure

```
lib/
├── main.dart
├── models/
│   ├── task.dart
│   ├── calendar.dart
│   └── sync_log.dart
├── providers/
│   ├── database.dart (Drift)
│   ├── task_provider.dart (Riverpod)
│   ├── calendar_provider.dart
│   └── sync_provider.dart
├── screens/
│   ├── home/
│   │   ├── home_screen.dart
│   │   └── widgets/task_card.dart
│   ├── calendar/
│   │   ├── calendar_screen.dart
│   │   └── widgets/calendar_view.dart
│   └── settings/
│       ├── settings_screen.dart
│       └── widgets/calendar_connection.dart
├── services/
│   ├── local_database.dart
│   ├── caldav_sync.dart
│   ├── oauth2_service.dart
│   └── notification_service.dart
└── utils/
    ├── priority_conflict_resolver.dart
    └── natural_language_parser.dart

backend/
├── src/
│   ├── index.ts
│   ├── routes/
│   │   ├── sync.ts
│   │   └── auth.ts
│   ├── services/
│   │   ├── caldav.ts (tsdav client)
│   │   └── oauth.ts
│   └── db/
│       └── client.ts (PostgreSQL/Supabase)
├── package.json
└── tsconfig.json
```

---

## 📦 Dependencies

### **Flutter (pubspec.yaml)**
```yaml
dependencies:
  flutter:
    sdk: flutter

  # State Management
  flutter_riverpod: ^2.5.0
  riverpod_annotation: ^2.3.0

  # Database
  drift: ^2.18.0
  sqlite3: ^2.4.0
  path_provider: ^2.1.0
  path: ^1.9.0

  # HTTP & Auth
  http: ^1.2.0
  url_launcher: ^6.3.0
  flutter_secure_storage: ^9.2.0

  # UI
  table_calendar: ^3.1.0
  flutter_colorpicker: ^1.1.0

  # Utils
  intl: ^0.19.0
  uuid: ^4.4.0

  # Background Tasks
  workmanager: ^0.5.0
  flutter_local_notifications: ^17.2.0
```

### **Backend (package.json)**
```json
{
  "dependencies": {
    "tsdav": "^3.0.0",
    "express": "^4.19.0",
    "cors": "^2.8.5",
    "dotenv": "^16.4.0",
    "axios": "^1.7.0",
    "google-auth-library": "^9.10.0",
    "jsonwebtoken": "^9.0.2",
    "pg": "^8.12.0"
  },
  "devDependencies": {
    "@types/node": "^20.14.0",
    "typescript": "^5.5.0",
    "ts-node": "^10.9.2"
  }
}
```

---

## 🎯 Next Steps

1. **Initialize Flutter project**
   ```bash
   flutter create lifeops_mobile
   cd lifeops_mobile
   ```

2. **Setup backend**
   ```bash
   mkdir backend && cd backend
   npm init -y
   npm install tsdav express typescript
   ```

3. **Migrate existing data**
   - Export current schedule.json
   - Convert to iCalendar format
   - Import into CalDAV server

4. **Test CalDAV connectivity**
   - Start with free Radicale server
   - Test with Google Calendar
   - Verify two-way sync

---

## 📚 References

- [RFC 5545 - iCalendar](https://datatracker.ietf.org/doc/html/rfc5545)
- [RFC 4791 - CalDAV](https://datatracker.ietf.org/doc/html/rfc4791)
- [tsdav Documentation](https://github.com/natelindev/tsdav)
- [python-caldav](https://github.com/python-caldav/caldav)
- [Flutter Architecture Samples](https://github.com/brianegan/flutter_architecture_samples)
- [Drift Database](https://drift.simonbinder.eu/)

Sources:
- [Flutter vs React Native in 2025](https://dasroot.net/posts/2025/12/flutter-vs-react-native-in-2025-a/)
- [CalDAV Python Library](https://github.com/python-caldav/caldav)
- [tsdav TypeScript CalDAV Client](https://github.com/natelindev/tsdav)
- [Two-Way Calendar Sync Guide](http://oreateai.com/blog/a-complete-guide-to-achieving-twoway-synchronization-between-apple-calendar-and-reminders-using-shortcuts/bafa13b64525abc6c43f324d532ac97c)
- [React Native vs Flutter 2025](https://www.browserstack.com/guide/flutter-vs-react-native)
