# CampusFix

**University issue reporting and complaint management app** for Android and iOS, built with Flutter and Firebase.

Students report campus problems (a broken fan, no water, a dead network point) with a photo and a map pin. Admins verify, prioritise and route each report to the right department. Department staff do the work and record progress. Everyone sees the same live timeline, from "submitted" to "resolved", and the student rates the result.

<p align="center">
  <img src="docs/screenshots/10-student-home.png" width="200" alt="Student home">
  <img src="docs/screenshots/20-admin-dashboard.png" width="200" alt="Admin dashboard">
  <img src="docs/screenshots/30-staff-queue.png" width="200" alt="Staff work queue">
</p>

---

## Table of contents

1. [Overview](#1-overview)
2. [Screenshots](#2-screenshots)
3. [Features](#3-features)
4. [How a complaint moves](#4-how-a-complaint-moves)
5. [Roles, sign in and access](#5-roles-sign-in-and-access)
6. [Tech stack](#6-tech-stack)
7. [Architecture](#7-architecture)
8. [Data model](#8-data-model)
9. [Security](#9-security)
10. [Getting started](#10-getting-started)
11. [Firebase plans: Spark and Blaze](#11-firebase-plans-spark-and-blaze)
12. [Push notifications](#12-push-notifications)
13. [Offline behaviour](#13-offline-behaviour)
14. [Design system](#14-design-system)
15. [Testing](#15-testing)
16. [Build and release](#16-build-and-release)
17. [Troubleshooting](#17-troubleshooting)
18. [Known limitations](#18-known-limitations)
19. [Contributing](#21-contributing)
20. [Author](#22-author)

---

## 1. Overview

### The problem

Campus problems are usually reported by word of mouth or scattered emails. Nobody can tell whether a report was received, who owns it, how far along it is, or whether the fix actually happened. The same problem is often reported several times.

### The solution

CampusFix gives every campus issue one record with one owner at a time:

- **Students** submit a structured report (category, building, room, photos, map pin) and follow it live.
- **Admins** verify each report, set its priority, route it to a department, combine duplicates and watch the numbers.
- **Department staff** see only their department's queue, accept work, add notes and mark it resolved.
- **Accountability** is built in: every change is written to a timeline, overdue tickets are flagged against priority-based targets, and students rate the outcome.

### Platforms

Android and iOS from one Flutter codebase. Backend: Firebase (Authentication, Cloud Firestore, Storage, Cloud Messaging). Local storage: SQLite.

---

## 2. Screenshots

> Replace the files in `docs/screenshots/` with your own screenshots, keeping the same file names. See [the appendix](#23-appendix-taking-the-screenshots) for the full list and a quick way to capture them.

### Everyone

| Splash | Sign in (Student) | Sign in (Admin / Staff) |
|:---:|:---:|:---:|
| <img src="docs/screenshots/01-splash.png" width="220"> | <img src="docs/screenshots/02-login-student.png" width="220"> | <img src="docs/screenshots/03-login-admin-staff.png" width="220"> |

| Create account | Reset password | Account |
|:---:|:---:|:---:|
| <img src="docs/screenshots/04-register.png" width="220"> | <img src="docs/screenshots/05-forgot-password.png" width="220"> | <img src="docs/screenshots/06-account.png" width="220"> |

### Student

| Home | My complaints | New complaint |
|:---:|:---:|:---:|
| <img src="docs/screenshots/10-student-home.png" width="220"> | <img src="docs/screenshots/11-student-complaints.png" width="220"> | <img src="docs/screenshots/12-new-complaint.png" width="220"> |

| Pin location | Drafts | Details and timeline |
|:---:|:---:|:---:|
| <img src="docs/screenshots/13-map-picker.png" width="220"> | <img src="docs/screenshots/14-drafts.png" width="220"> | <img src="docs/screenshots/15-complaint-details.png" width="220"> |

| Rate and recheck |
|:---:|
| <img src="docs/screenshots/16-rate-and-recheck.png" width="220"> |

### Admin

| Dashboard | Review and actions |
|:---:|:---:|:---:|
| <img src="docs/screenshots/20-admin-dashboard.png" width="220"> | <img src="docs/screenshots/21-admin-review.png" width="220"> 

| Analytics | Manage | Categories |
|:---:|:---:|:---:|
| <img src="docs/screenshots/23-analytics.png" width="220"> | <img src="docs/screenshots/24-manage.png" width="220"> | <img src="docs/screenshots/25-categories.png" width="220"> |

| Staff accounts | Add staff |
|:---:|:---:|
| <img src="docs/screenshots/26-staff-accounts.png" width="220"> | <img src="docs/screenshots/27-add-staff.png" width="220"> |

### Department staff

| Work queue | Work actions | Task history |
|:---:|:---:|:---:|
| <img src="docs/screenshots/30-staff-queue.png" width="220"> | <img src="docs/screenshots/31-staff-work.png" width="220"> | <img src="docs/screenshots/32-staff-history.png" width="220"> |

### Notifications

| In-app banner |
|:---:|
| <img src="docs/screenshots/40-notification-banner.jpg" width="220"> |

---

## 3. Features

### 3.1 For everyone

- **Role based sign in.** A Student / Admin / Staff switch on the sign in screen. After the password is accepted, the account's real role is checked against the chosen tab (see [section 5](#5-roles-sign-in-and-access)).
- **Student registration** with a university email domain check, plus forgot password by email.
- **Session restore.** Close and reopen the app and you stay signed in, in the right area.
- **Account page** with details that depend on the role (registration number for students, department for staff).
- **Live updates.** Counts, lists, badges and timelines update in real time from Firestore, with no pull to refresh.
- **Smooth, quiet motion** (short fades, counting numbers, pulsing placeholders) that switches off when the device asks to reduce motion.

### 3.2 Student

| Feature | What it does |
|---|---|
| **Home** | Greeting, animated total, tappable status tiles that filter the list, quick actions, search and the latest complaints. |
| **Submit a complaint** | Category, title, optional description, building, room number, up to 3 photos (camera or gallery) and an optional map pin. Each ticket gets a unique ID such as `DJ2026XXXXXX`. |
| **Map pin and address** | OpenStreetMap tiles. The pin is turned into a readable address with Nominatim (cached, and limited to one request per second). If the lookup fails, the coordinates are still saved. |
| **Offline drafts** | Save a half-finished complaint on the device, with its photos, and finish it later. Drafts survive an app restart. |
| **Offline submit** | A complaint without photos submitted while offline is kept on the device and sent when the connection returns. The card shows "Waiting to send". |
| **My complaints** | Every complaint, with search and status chips. |
| **Details and timeline** | Status, category, location, photos, assigned department, a timeline of every step with the next expected step greyed out, and an estimated resolution time. |
| **Rate the work** | After resolution: 1 to 5 stars and an optional comment. One rating per complaint. |
| **Request a recheck** | If the problem is still there, send the complaint back for review with a reason. Once per complaint, and only before rating. |
| **Delete** | A student can delete their own report while it is still Pending and not combined with another. |

### 3.3 Admin

| Feature | What it does |
|---|---|
| **Dashboard** | Every complaint in real time, with tiles for awaiting review, in progress, resolved and overdue, a duplicate banner, search and status filters. |
| **Review actions** | Start review, reject (with a written reason), assign a department (the category default is preselected), reroute, and change priority. Only the actions that fit the current status are shown. |
| **Duplicate detection** | Reports for the same category, building and room within 48 hours of each other are flagged as a potential duplicate. A side-by-side panel lets the admin combine them or separate them again. |
| **Combined reports** | A duplicate follows its main ticket: same status, priority and department, and it stays out of the staff queue. Each student still sees every step on their own report. |
| **Analytics** | Range selector (7 days, 30 days, all time), totals, resolution rate, average time to resolve, donut chart by status, 7 day trend, overdue tickets, categories, department workload and student satisfaction. |
| **Categories** | Add, edit, activate or deactivate, and delete (only when no complaint uses it) complaint categories, and choose each one's default department. |
| **Staff accounts** | Create staff accounts (the admin stays signed in), generate a temporary password, change a staff member's department, delete an account. |
| **Delete complaints** | An admin can delete any complaint in any status. Combined reports are separated, not deleted. |
| **Conflict safety** | If two admins change the same complaint, the second change is refused and the latest version is shown. |

### 3.4 Department staff

| Feature | What it does |
|---|---|
| **Work queue** | Only the department's open complaints, most urgent first, with tiles for new, in progress and overdue. |
| **Accept work** | Moves Assigned to In Progress. |
| **Progress notes** | Short notes that appear in the student's timeline. |
| **Resolve** | Marks the work done, with an optional note and up to 3 optional completion photos, and asks for confirmation first. |
| **Task history** | Resolved tasks of the department, with search. |
| **Isolation** | Staff cannot see or change another department's complaints. This is enforced by the Firestore rules, not just hidden in the interface. |

---

## 4. How a complaint moves

```
Pending -> Under Review -> Assigned -> In Progress -> Resolved
   |             |                                       |
   +-> Rejected <+                       recheck (once) -+-> Under Review
```

| Step | Who | What happens |
|---|---|---|
| Submitted | Student | Status Pending, priority Medium, no department. First timeline entry is written. |
| Under Review | Admin | The report is verified. |
| Assigned | Admin | A department is chosen. The category's default department is preselected. |
| In Progress | Staff | The department accepts the work. |
| Resolved | Staff | The work is done. The student can now rate it or request a recheck. |
| Rejected | Admin | Used before assignment, with a written reason the student can read. |

Every move writes one entry to the timeline (who, from which status, to which status, remarks, time).

### Priority and overdue

Priority is set by the admin: Low, Medium, High or Critical. A ticket is **overdue** when it is still open after the target for its priority, counted from submission:

| Priority | Target |
|---|---|
| Critical | 24 hours |
| High | 48 hours |
| Medium | 72 hours |
| Low | 120 hours |

The targets live in `lib/models/sla_policy.dart`.

### Duplicates

Two complaints are potential duplicates when they have the same category, the same building and room (ignoring letter case and spacing), were submitted within 48 hours of each other, and are both still open. Detection runs in the admin app, because students cannot read each other's complaints. Nothing is merged automatically: the admin decides.

---

## 5. Roles, sign in and access

### The role switch

The sign in screen has a **Student / Admin / Staff** switch above the email field.

- Pick the tab that matches your account, then sign in.
- **Role check.** After Firebase accepts the email and password, the app compares the account's role with the chosen tab. If they differ, the app signs the user out again and refuses.
- **No information leak.** A wrong password and a wrong tab show the *same* message ("Incorrect email or password. Check that the sign in type above matches your account."), so nobody can learn whether an account exists or what role it has.
- **Switching tabs clears** the email and password fields and any error.
- **Create account** appears only on the Student tab. Staff and admin accounts are created by an administrator.

### What each role can do

| Action | Student | Staff | Admin |
|---|:---:|:---:|:---:|
| Register themselves | Yes | No | No |
| Submit complaints | Yes | No | No |
| See complaints | Own only | Own department's open and resolved tasks | All |
| Verify, reject, set priority, assign, reroute | No | No | Yes |
| Accept, add notes, resolve | No | Own department only | No |
| Rate and request a recheck | Own complaint | No | No |
| Combine or separate duplicates | No | No | Yes |
| Delete a complaint | Own, Pending, not combined | No | Any |
| Manage categories and staff | No | No | Yes |
| Analytics | No | No | Yes |
| Notifications | Updates on their complaints | New assignments for the department | New complaints and recheck requests |

---

## 6. Tech stack

| Area | Choice |
|---|---|
| Framework | Flutter and Dart (use a recent stable Flutter; dropdowns use `initialValue`, which needs Flutter 3.33 or newer) |
| Architecture | MVVM with a repository layer |
| State management | Provider (`ChangeNotifier` view models) |
| Authentication | Firebase Authentication (email and password) |
| Database | Cloud Firestore |
| Files | Firebase Storage |
| Push | Firebase Cloud Messaging, with a Cloud Function (`functions/`) |
| Local database | SQLite (`sqflite`) for drafts, session values and the geocoding cache |
| Maps | OpenStreetMap through `flutter_map` |
| Geocoding | Nominatim (reverse geocoding) |
| Charts | Drawn in the app with `CustomPaint`, no chart package |

Packages:

```
firebase_core  firebase_auth  cloud_firestore  firebase_storage  firebase_messaging
provider  sqflite  path  path_provider  image_picker  flutter_map  latlong2  http
```

Dev tools: `flutter_launcher_icons` (app icon), `jest` and `@firebase/rules-unit-testing` (security rules tests).

---

## 7. Architecture

### Layers

```
View (screens and widgets)
   |  reads state, calls methods
ViewModel (ChangeNotifier, no widgets, no Firebase)
   |  calls interfaces
Repository interface (abstract class)
   |  implemented by
Firebase / SQLite implementation  ->  Firestore, Storage, Auth, FCM, sqflite, Nominatim
```

- **Views** only draw state and forward taps.
- **View models** hold loading, error and data state and contain no Firebase code.
- **Repository interfaces** describe what the app needs. Only the implementations touch Firebase, so a ViewModel can be tested with a fake repository.
- **Models** hold the entities and the pure business rules: the status workflow, duplicate detection, overdue targets and the analytics calculator.
- Business rules are enforced twice: in the app for good messages, and in the Firestore rules for real protection.

### Folder structure

```
lib/
  main.dart                  app start, providers, theme
  core/
    constants/               config, routes, Firestore paths
    theme/                   colors, theme, status colors, page transitions
    utils/                   validators, date and duration formatting, id generator
    widgets/                 reusable widgets: buttons, fields, cards, badges,
                             sections, charts, skeletons, dialogs, sheets
  models/                    entities, workflow rules, duplicate detector,
                             overdue policy, analytics calculator
  data/
    repositories/            interfaces and Firebase / SQLite implementations
    services/                image picking, image upload, push notifications
    local/                   SQLite database and geocode cache
    seed/                    starting categories, departments, buildings
  viewmodels/                one ViewModel per screen or feature
  views/
    auth/                    gate, sign in, register, reset password
    student/                 home, complaints, form, drafts, details, map
    admin/                   dashboard, review, analytics, manage
    staff/                   queue, history, work screen
    shared/                  account page, delete card, notification host
    splash/
test/                        unit tests for rules, view models and utilities
rules-tests/                 Firestore security rules tests (emulator)
functions/                   Cloud Function for push notifications
docs/                        audit, test plan, checklists, screenshots
firestore.rules  storage.rules  firebase.json
```

---

## 8. Data model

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
        string complaintId PK "DJ2026XXXXXX"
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

### Firebase Storage

| Path | Content |
|---|---|
| `complaint_images/{studentId}/{ticketId}/{n}.{ext}` | Photos attached by the student |
| `resolution_images/{ticketId}/{n}.{ext}` | Completion photos added by staff |

### On the device (SQLite and files)

| Name | Content |
|---|---|
| table `drafts` | Unsent complaints (as JSON) per student |
| table `session` | Small key and value pairs (for example the push topic) |
| table `geocode_cache` | Address lookups, kept 30 days |
| folder `draft_images/{draftId}/` | Photos of a draft, copied into app storage so the system cannot clear them |

The data model adds a few things to the original specification: `departments`, `buildings`, `description`, `resolutionImageUrls`, `recheckCount`, the duplicate link fields and `fcmTokens`.

---

## 9. Security

The app hides actions a role should not use, but **every rule is enforced by Firestore and Storage**, never by the app alone.

Highlights:

- A student reads and creates only their own records. A new complaint must be Pending, Medium priority and unassigned.
- Status moves are validated in the rules for admin, staff and the student's recheck. Nobody can skip steps or change a closed complaint.
- Staff can only read and update complaints assigned to their own department.
- Feedback and rechecks follow the limits above and cannot be edited afterwards.
- An admin can create staff profiles but never another admin from the app. Users can change only their notification tokens.
- Sign up requires the profile email to equal the signed in account's email and to be on the university domain.

The full access table, the weaknesses found and fixed, and the remaining risks (for example: email addresses are not verified) are in [`docs/SECURITY_AUDIT.md`](docs/SECURITY_AUDIT.md).

---

## 10. Getting started

### 10.1 Prerequisites

- Flutter (recent stable, 3.33 or newer) and an Android phone or emulator. An iPhone and a Mac for iOS builds.
- A Firebase project, and the [Firebase CLI](https://firebase.google.com/docs/cli) (`npm install -g firebase-tools`, then `firebase login`).
- Node.js 22 if you will deploy the push notification function or run the rules tests.

### 10.2 Create the project and add packages

```bash
flutter create campusfix --org com.cyphernex --platforms android,ios
cd campusfix
flutter pub add firebase_core firebase_auth cloud_firestore firebase_storage firebase_messaging provider sqflite path path_provider image_picker flutter_map latlong2 http
```

Copy `lib/`, `test/`, `rules-tests/`, `functions/`, `docs/`, `assets/`, `firebase.json`, `firestore.rules` and `storage.rules` into the project.

### 10.3 Connect Firebase

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

This creates `lib/firebase_options.dart`, which the app imports. In the Firebase console:

1. **Authentication**: enable the *Email/Password* sign in method.
2. **Firestore Database**: create a database.
3. **Rules**: publish `firestore.rules` (Firestore, Rules tab).
4. **Storage** (needs the Blaze plan, see [section 11](#11-firebase-plans-spark-and-blaze)): enable it and publish `storage.rules`.

### 10.4 Platform setup

**Android**

- In `android/app/build.gradle`, set `minSdk` to 23 or higher.
- In `AndroidManifest.xml`, add `<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>` and set `android:label="CampusFix"`.
- Make sure the release manifest has the INTERNET permission (the Firebase plugins normally add it).

**iOS**

- In `ios/Runner/Info.plist`, add `NSCameraUsageDescription` and `NSPhotoLibraryUsageDescription` with short reasons, for example "Attach photos to your complaint". Set `CFBundleDisplayName` to `CampusFix`.
- In Xcode, add the *Push Notifications* capability and *Background Modes* with *Remote notifications*, and upload an APNs key in Firebase (Project settings, Cloud Messaging).

### 10.5 Logo and app icon

Register the assets and generate the launcher icons. In short, add to `pubspec.yaml`:

```yaml
dev_dependencies:
  flutter_launcher_icons: ^0.14.4

flutter:
  assets:
    - assets/images/

flutter_launcher_icons:
  android: true
  ios: true
  image_path: "assets/icon/app_icon.png"
  remove_alpha_ios: true
  adaptive_icon_background: "#0B4192"
  adaptive_icon_foreground: "assets/icon/app_icon_foreground.png"
```

Then run `flutter pub get` and `dart run flutter_launcher_icons`.

### 10.6 Configure the app

Settings are in `lib/core/constants/app_config.dart`:

| Setting | Default | Meaning |
|---|---|---|
| `allowedEmailDomains` | `['test.edu']` | Domains allowed for student registration. **Also change it in `firestore.rules`.** |
| `minPasswordLength` | 8 | Minimum password length |
| `maxComplaintImages` | 3 | Photos per complaint |
| `maxResolutionImages` | 3 | Completion photos per resolution |
| `maxTitleLength` / `maxDescriptionLength` | 100 / 500 | Complaint text limits |
| `maxFeedbackLength` | 500 | Rating comment limit |
| `maxRechecks` | 1 | Rechecks per complaint |
| `campusLatitude`, `campusLongitude`, `defaultMapZoom` | Lahore, 16 | Where the map opens. **Set your real campus.** |
| `appPackageName`, `nominatimUserAgent` | `com.cyphernex.campusfix` | Identify the app to the map and address services |

Overdue targets are in `lib/models/sla_policy.dart`.

### 10.7 Create the first admin

There is no sign up for admins. Create one by hand:

1. Firebase console, *Authentication*, *Add user* (any email and password). Copy the user's **UID**.
2. Firestore, create the document `users/<UID>` with these fields:

| Field | Value |
|---|---|
| `fullName` | your name |
| `email` | the same email, lowercase |
| `registrationNumber` | empty string |
| `role` | `admin` |
| `departmentId` | null |
| `createdAt` | timestamp |

### 10.8 Load the starting data

Sign in as the admin (choose the **Admin** tab). If the project is empty, the dashboard shows **Load default reference data**. Tap it to create the starting departments, 12 categories and 7 building names. These are placeholders: rename them under *Manage*, or edit `lib/data/seed/reference_seed_data.dart` before loading.

### 10.9 Create staff and a student

- **Staff:** *Manage*, *Staff accounts*, *Add staff*. Share the temporary password shown once.
- **Student:** register from the Student tab with an email on the allowed domain.

### 10.10 Run

```bash
flutter pub get
flutter analyze
flutter run
```

---

## 11. Firebase plans: Spark and Blaze

Firebase's free **Spark** plan is enough to run most of the app. Two things need the pay-as-you-go **Blaze** plan (which still has a free monthly allowance, but needs billing details).

| Feature | Spark (free) | Blaze |
|---|:---:|:---:|
| Sign in, registration, password reset | Yes | Yes |
| Complaints, timelines, roles, analytics, all lists | Yes | Yes |
| Offline drafts and offline submit | Yes | Yes |
| Photos (complaint and completion photos) | No | Yes (Storage) |
| Push notifications while the app is closed | No | Yes (Cloud Function) |
| In-app banner while the app is open | Yes | Yes |

On Spark, complaints and resolutions work fine **without photos**. If a student attaches a photo, the upload fails with a clear message and they can remove it and submit again. Completion photos are optional for staff.

---

## 12. Push notifications

The app registers the device, asks for permission, saves the device token on the user's profile and subscribes to a topic by role (`admins` for admins, `dept_<id>` for staff). Messages that arrive while the app is open show as a banner with a **View** button. Tapping a notification opens the matching complaint for the user's role.

Sending is done by a Cloud Function (`functions/index.js`) that reacts to each new timeline entry:

| Event | Who is notified |
|---|---|
| New complaint | All admins |
| Recheck requested | All admins |
| Status change, note, or combine by someone else | The student who owns the complaint |
| Assigned or rerouted to a department | That department's staff |

Deploy it (Blaze plan):

```bash
cd functions && npm install && cd ..
firebase deploy --only functions
```

Set `REGION` at the top of `functions/index.js` to your Firestore location first. To test without the function, send a test message from *Firebase console, Cloud Messaging* to the device token (printed in the debug log) or to the topic `admins`, with a custom data pair `complaintId`.

---

## 13. Offline behaviour

- **Last loaded data stays readable** without internet.
- **Submitting without photos while offline** keeps the complaint on the device and sends it when the connection returns. The student sees "Saved on this device", and the card shows **Waiting to send** until the server confirms it.
- **Photos need a connection.** The form can be saved as a **draft** first and finished later.
- **Drafts** live in SQLite with their photos and stay after sign out and after a restart.
- **Admin and staff changes need a connection**, on purpose: they are checked against the latest state so two people cannot overwrite each other.
- The map shows an address when it can. Without internet the pin and its coordinates are still saved.

---

## 14. Design system

### Colors (60 / 30 / 10)

| Role | Colors |
|---|---|
| 60%: surfaces | Background `#F3F6FC`, cards `#FFFFFF` |
| 30%: navy and supporting blues | Navy `#0A2260`, navy light `#16398F`, soft blue `#E7EEFC`, border `#DCE4F2`, text `#0F1B33`, secondary text `#5B6880` |
| 10%: accent | Royal blue `#1B4DDB`, light blue `#7FA6FF` |

Status colors carry meaning only: Pending amber, Under Review indigo, Assigned teal, In Progress blue, Resolved green, Rejected red. Priority uses red, amber, blue and grey.

### Typography

System font, with this scale: display 32, heading 24, subheading 20, section title 16, body 14, supporting text 12. System text size is capped at 130% so layouts stay intact.

### Components

All reusable widgets are in `lib/core/widgets/`: buttons with press animation, text and dropdown fields, search field, complaint card, status and priority pills, section cards, charts (donut and line), skeleton placeholders, dialogs and bottom sheets, empty and error states, role selector, photo upload tiles, star rating.

Motion is short and optional: it turns off when the device asks to reduce motion.

---

## 15. Testing

```bash
flutter analyze        # static analysis
flutter test           # unit tests
```

The unit tests cover validators, ticket IDs, the status workflow, duplicate detection, overdue targets, the analytics calculator, the complaint list ViewModel and the role check at sign in.

### Security rules tests

They run against the Firestore emulator:

```bash
cd rules-tests && npm install && cd ..
firebase emulators:exec --only firestore "npm --prefix rules-tests test"
```

They cover sign up, student isolation, admin and staff status moves, feedback and recheck limits, duplicate linking, categories and deleting.

### Manual tests

[`docs/TEST_PLAN.md`](docs/TEST_PLAN.md) lists about 50 manual cases with expected results and columns to record the result and date. Test on a real Android phone and a real iPhone: camera, maps, notifications and offline behaviour behave differently on emulators.

---

## 16. Build and release

```bash
flutter build apk --release        # Android APK
flutter build appbundle --release  # Android App Bundle for the Play Store
flutter build ipa --release        # iOS (on a Mac)
```

Before releasing:

- [ ] Real campus coordinates and email domain set (and the domain in `firestore.rules`)
- [ ] Rules published, and the rules tests pass
- [ ] Real categories, departments and buildings loaded
- [ ] App icon and name set
- [ ] Release signing configured for Android
- [ ] Push function deployed (if you want closed-app notifications)

---

## 17. Troubleshooting

| Problem | Likely cause and fix |
|---|---|
| Build fails: `firebase_options.dart` not found | Run `flutterfire configure`. |
| Splash shows "Could not start" | Firebase is not configured or there is no internet. Check `firebase_options.dart` and try again. |
| "Missing or insufficient permissions" | The rules are not published, or the user has no profile document. Publish `firestore.rules`. |
| Sign in says the profile was not found | The user exists in Authentication but has no `users/<uid>` document (for example a deleted staff account). |
| Sign in says "Incorrect email or password" with the right password | The wrong tab is selected. Choose the tab that matches the account. |
| Photo upload fails | Storage is not enabled (it needs the Blaze plan), or the Storage rules are not published. Photos are optional. |
| No push messages | Permission denied, no APNs key (iOS), or the Cloud Function is not deployed. In-app banners still work. |
| Map is blank | No internet, or the tile server is blocked. The pin can still be placed. |
| Address says "unavailable" | Nominatim is busy or offline. The coordinates are saved anyway. |
| Camera or gallery crashes on iOS | Missing usage texts in `Info.plist`. |
| Logo does not appear | `assets/images/` is not listed in `pubspec.yaml`, or the app was only hot reloaded. Stop and run again. |
| Rules tests cannot connect | Run them through `firebase emulators:exec`, as shown above. |

---

## 18. Known limitations

- **No email verification.** Anyone can register with a university address they do not own. Recommended next step: send a verification email and require it in the rules.
- **Deleting a staff account** removes their profile and access, but their sign-in stays in Firebase Authentication. Remove it in the console to reuse the email address.
- **Students cannot delete their own account** from the app.
- **Departments and buildings** are edited in the Firestore console. There is no screen for them.
- **Push delivery needs a deployed Cloud Function** (Blaze plan).
- **Photos need Firebase Storage** (Blaze plan).
- **Combined reports** are updated by the admin and staff apps. A server function would make this stricter.
- **Category deletion** is checked by the app. The rules cannot look for complaints that still use a category.
- Charts are drawn by hand and are not interactive.

---

## 19. Contributing

- Follow the layers in [section 7](#7-architecture): no Firebase code in view models, no business logic in widgets.
- Use Provider for state. Do not add another state management package.
- Reuse the widgets in `lib/core/widgets/` before writing new ones.
- Run `flutter analyze` and `flutter test` before every commit.
- Use [conventional commit](https://www.conventionalcommits.org/) messages, for example:
  - `feat(admin): allow deleting any complaint`
  - `fix(auth): show one message for wrong password and wrong role`
  - `docs: add screenshots to the README`

---

## 20. Author

Built by **Shaukat Ullah**.
