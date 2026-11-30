# CampusFix

University issue reporting and complaint management app, built for the
CypherNex Advanced Flutter Internship. Android and iOS, Flutter and Firebase.

Students report campus problems with a photo and a map pin. Admins review,
prioritise and route them. Department staff do the work and upload proof.
Students follow progress on a timeline and rate the result.

## Features

| Role | What they can do |
|---|---|
| Student | Sign up with a university email, submit complaints (category, building, room, photos, map pin), save offline drafts, follow a live timeline, rate the work, request a recheck |
| Admin | See every complaint, verify or reject, set priority, assign or reroute departments, combine duplicate reports, manage categories and staff accounts, view analytics and overdue tickets |
| Department staff | Work queue for their department, accept work, add progress notes, upload completion photos, resolve |

Also: push notifications (needs a Cloud Function), offline-first behaviour,
role based security rules.

## Architecture

MVVM with Provider and a repository layer.

```
lib/
  core/        theme, constants, utils, reusable widgets
  models/      entities and domain rules (workflow, duplicates, SLA, analytics)
  data/
    repositories/  abstract interfaces and Firebase / SQLite implementations
    services/      image picking and upload, push notifications
    local/         SQLite (sqflite) database
  viewmodels/  ChangeNotifier classes, no widgets, no Firebase
  views/       screens grouped by role (auth, student, admin, staff, shared)
```

Views talk to ViewModels, ViewModels talk to repository interfaces, and only the
repository implementations touch Firebase. State management is Provider only.

## Data model

```mermaid
erDiagram
    users ||--o{ complaints : "studentId"
    departments ||--o{ complaint_categories : "defaultDepartmentId"
    departments ||--o{ users : "departmentId (staff)"
    departments ||--o{ complaints : "assignedDepartmentId"
    complaint_categories ||--o{ complaints : "categoryId"
    complaints ||--o{ complaint_status_history : "complaintId"
    complaints ||--o| feedback : "id = complaintId"
    complaints ||--o{ complaints : "parentComplaintId"

    users {
        string userId PK
        string fullName
        string email
        string registrationNumber
        string role "student | admin | staff"
        string departmentId "staff only"
        array fcmTokens
        timestamp createdAt
    }
    complaints {
        string complaintId PK "CF2026XXXXXX"
        string studentId FK
        string title
        string description
        string categoryId FK
        string building
        string roomNumber
        number latitude
        number longitude
        array imageUrls
        array resolutionImageUrls
        string assignedDepartmentId FK
        string priority "Low | Medium | High | Critical"
        string status
        number recheckCount
        string parentComplaintId FK "duplicate reports"
        array linkedComplaintIds "main ticket"
        timestamp createdAt
    }
    complaint_status_history {
        string historyId PK
        string complaintId FK
        string previousStatus
        string newStatus
        string updatedBy FK
        string remarks
        timestamp timestamp
    }
    feedback {
        string feedbackId PK "= complaintId"
        string complaintId FK
        string studentId FK
        number rating "1 to 5"
        string message
        timestamp createdAt
    }
    complaint_categories {
        string id PK
        string name
        string defaultDepartmentId FK
        number sortOrder
        bool isActive
    }
    departments {
        string id PK
        string name
    }
    buildings {
        string id PK
        string name
        number sortOrder
    }
```

Additions to the SRS schema: `departments`, `buildings`, `description`,
`resolutionImageUrls`, `recheckCount`, the duplicate link fields and
`fcmTokens`. Local SQLite tables: `drafts`, `session`, `geocode_cache`.

## Status flow

```
Pending -> Under Review -> Assigned -> In Progress -> Resolved
   |             |                                       |
   +-> Rejected <+                       recheck (once) -+-> Under Review
```

Admin makes the moves up to Assigned and Rejected, staff make In Progress and
Resolved, and the student can send a Resolved complaint back once.

## Setup

1. Install Flutter and the Firebase CLI. Log in with `firebase login`.
2. Create the project and add the packages:
   ```
   flutter create campusfix --org com.cyphernex --platforms android,ios
   cd campusfix
   flutter pub add firebase_core firebase_auth cloud_firestore firebase_storage firebase_messaging provider sqflite path path_provider image_picker flutter_map latlong2 http
   ```
3. Copy `lib/`, `test/`, `rules-tests/`, `functions/`, `docs/`, `firebase.json`,
   `firestore.rules` and `storage.rules` into the project.
4. Connect Firebase: `dart pub global activate flutterfire_cli`, then
   `flutterfire configure`. This creates `lib/firebase_options.dart`.
5. In the Firebase console: enable Email/Password sign in, create the Firestore
   database, enable Storage, and publish `firestore.rules` and `storage.rules`.
6. Android: set `minSdk` to 23 or higher and add the `POST_NOTIFICATIONS`
   permission. iOS: add the camera and photo library texts to `Info.plist`,
   enable Push Notifications and Background Modes (Remote notifications), and
   upload an APNs key in Firebase.
7. Set the real campus coordinates and email domain in
   `lib/core/constants/app_config.dart`. If you change the domain, change it in
   `firestore.rules` too.
8. Create the first admin by hand: add a user in Authentication, then create
   `users/<uid>` in Firestore with `fullName`, `email`, `registrationNumber`
   (empty), `role: admin`, `departmentId: null` and `createdAt`.
9. Sign in as the admin and tap "Load default reference data" in the control
   center. Edit the category and building names to the real ones.

## Running

```
flutter run
flutter analyze
flutter test
```

Release builds:

```
flutter build apk --release
flutter build ipa --release
```

## Security tests

```
cd rules-tests && npm install && cd ..
firebase emulators:exec --only firestore "npm --prefix rules-tests test"
```

See `docs/SECURITY_AUDIT.md` for the access table and open risks.

## Push notifications

The app registers devices and shows messages. Delivery is done by the Cloud
Function in `functions/`, which needs the Blaze plan:

```
cd functions && npm install && cd ..
firebase deploy --only functions
```

Set `REGION` in `functions/index.js` to your Firestore location first. Without
the function the app works fully, it just receives no pushes.

## Offline behaviour

- Complaints without photos submitted offline are kept by Firestore and sent
  when the connection returns. The card shows "Waiting to send".
- Photos need a connection. The form can be saved as a draft first.
- Drafts live in SQLite with their photos and stay after sign out.
- The last loaded complaints stay readable offline.

## Decisions to confirm with the supervisor

The SRS leaves these open. Each is implemented as written here.

1. Complaint categories, departments and building list (placeholders are seeded).
2. Allowed email domain (`test.edu`) and whether email verification is required.
3. Description is optional, room is required, up to 3 photos, Medium default priority.
4. Status moves for admin and staff (see Status flow). Staff cannot reject.
5. Completion photos are optional when resolving (Firebase Storage needs the Blaze plan).
6. One feedback and one recheck per complaint, recheck only before rating.
7. Duplicate rule: same category, building and room within 48 hours, open
   complaints only. A combined report follows its main ticket.
8. Overdue targets by priority: Critical 24 h, High 48 h, Medium 72 h, Low 120 h.
9. Push events: new complaint and recheck (admins), updates (the student),
   assignment (department staff).
10. Drafts stay on the device after sign out.

## Known limitations

- Staff accounts cannot be disabled from the app (Firebase Admin SDK needed).
- Departments and buildings are edited in the Firestore console.
- No email verification.
- Push delivery needs a deployed Cloud Function.

## Final package checklist

- [ ] Release APK and iOS build
- [ ] This repository with conventional commit messages
- [ ] `firestore.rules`, `storage.rules` and passing rules tests
- [ ] Screenshots of all three roles
- [ ] Demo video of the student, admin and staff panels
- [ ] Completed `docs/TEST_PLAN.md`
