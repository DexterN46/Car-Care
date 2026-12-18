# CarCare — Core & Firebase handoff

## Scope and architecture
Member 1 owns the app shell, Theme/Provider, Auth, profile/settings, shared Storage,
Firestore and Storage rules, Dashboard and notification infrastructure.
M2, M3 and M4 still own their feature screens, domain models, calculations and tests.
Do not treat unconnected team routes as completed features.

Flutter UI → Provider → Auth/Storage/Firestore services → Firebase.
FCM: M4 creates a due reminder → scheduled Admin SDK function claims a lease →
FCM sends Android notification → Firestore records processing state. No server
credential or private key is embedded in Dart. The function uses its deployed
service identity.

## Shared data contract (must agree before the other members code)
UID is Firebase Auth UID. All timestamps are Firestore Timestamp (UTC); use FieldValue.serverTimestamp() for create timestamps checked by rules.
Use user-scoped collections, not globally queryable vehicle collections.
Security rules protect ownership using paths. Document IDs are Firestore auto IDs
or safe app-generated IDs. Use set with merge only for summary partial updates.

| Path | Writer | Fields |
|---|---|---|
| users/{uid} | M1 | email string, name string, role owner/mechanic, requestedRole owner/mechanic, createdAt timestamp, optional photoPath |
| users/{uid}/vehicles/{vehicleId} | M2 | brand, model, year, mileage numeric, photoPath nullable string |
| users/{uid}/maintenance/{recordId} | M2 | vehicleId, serviceType, date, cost, mileage, nextService, invoicePath |
| users/{uid}/fuel_records/{recordId} | M2 | vehicleId, liters, price, date, odometer, fullTank bool |
| users/{uid}/dashboard/summary | M2/M4 | monthlyExpenses numeric EGP (M2), healthScore numeric 0–100 and nextService string (M4); each module merges only its fields |
| users/{uid}/reminders/{id} | M4 | vehicleId, title (1–80 chars), body (max 240), dueAt Timestamp, optional mileageTarget >=0, status pending, createdAt Timestamp |
| users/{uid}/devices/{token} | M1 | token, updatedAt serverTimestamp |
| mechanics/{uid} | trusted administrator | displayName, specialty, city; never private email or token |
| chats/{chatId} | M3 | ownerId, mechanicId, participants [ownerUID, mechanicUID], createdAt serverTimestamp |
| chats/{chatId}/messages/{messageId} | M3 | senderId, text (max 4000), imagePath (empty if no image), createdAt serverTimestamp |
| chats/{chatId}/messages/{messageId}/receipts/{uid} | M3 | readAt serverTimestamp |
| calls | M3 plus M1 | not permitted until SDK and signaling contract are reviewed |

### M2 integration
Authenticated user ID: FirebaseAuth.instance.currentUser!.uid.
Use users/{uid}/vehicles and the two sibling records collections. When M2 calculates
the monthly aggregate, update dashboard/summary using merge: true. Do not overwrite
M4 fields. The Dashboard also streams the next three pending reminders. The Dashboard displays one vehicle (currently first available record);
M2 may later add the selectedVehicleId contract. Use consistent EGP cost units.
StorageService().uploadUserImage('vehicles', vehicleId, bytes, mime) returns path;
'invoices' uses maintenance record ID. Save path in Firestore, not a public
download URL. Render through StorageService().readImage(path) and Image.memory.
Deletion requires separately deleting the record and file as appropriate.

### M3 integration
An account applying as mechanic starts with owner role and requestedRole=mechanic.
The admin verifies it and sets role=mechanic in Firestore through a trusted
administrative session, then publishes the mechanics/{uid} directory entry.
Clients cannot promote themselves. Keep private user records separate from the
directory. Initiate a chat as an owner with an approved mechanic; participants
are fixed. List conversations using array-contains current UID. Chat image bytes:
StorageService().uploadImage('chats/chatId/senderUid/fileId', bytes, mime).
Receipts belong only to the reader. No public image download URLs. Calls/token
issuance remains a team dependency until an SDK, server-side secret management,
and membership checks are integrated. Never put calling SDK secrets in the app.

### M4 integration
Write reminder fields specified above with status='pending'; dueAt must be a
Firestore Timestamp. The function owns status, attempts, claimId, leaseUntil,
deliveredCount and processedAt. A pending reminder can be edited before its
first delivery attempt; for rescheduling after an attempt create a replacement
reminder rather than resetting protected server fields. Never supply device
tokens in a reminder. M4 should write the prediction/health summary with merge.
FCM is date-based; if a mileage threshold becomes due, M4 must update/create a
date-due reminder after recalculation. Health score is maintenance adherence,
not a mechanical diagnosis.

### Route integration
Register modules in main before runApp:
    AppRoutes.modules[AppRoutes.vehicles] = (_) => const VehicleListScreen();
Other keys: maintenance, maps, scanner, reminders, mechanics, chats.
M1 provides AppRoutes.open(context, route). Unregistered routes show an honest
not-connected message. Bottom navigation owns Home/Profile/Settings; feature
screens are reached from Dashboard cards. Expand NavigationBar by agreement.
Account data comes from Firestore snapshot stream and Dashboard summary is live.

## Security & reliability
- Default-deny rules; only the owner sees private records. Mechanic role does
  not grant access to a customer's private vehicle, expense or reminder data.
- Chat is restricted to its participants. Shared vehicle data with consent and
  calling rules are not enabled until M3's exact design is reviewed.
- Image MIME metadata and size <= 5 MiB are checked client-side and by rules.
  This is not content inspection or an antivirus scanner. Store images only.
- Tokens are stored per account/device and removed when notification opt-in is
  disabled or online sign-out finishes. If notification cleanup fails, sign-out
  reports failure so it can be retried. Sign out online on shared devices.
- Android Firestore persistent cache is enabled. Cached records and pending writes
  are labeled on the Dashboard. Web uses default memory cache; no persistent
  cross-session web caching is promised. First login and first load need internet.
  Device cache is not a separate access-control boundary; use trusted devices.
- Function batches due reminders; leases reduce overlapping execution. FCM
  success means accepted by FCM, not proof of actual device display. It is not
  exactly-once delivery: a crash after sending and before marking sent may repeat
  an alert. Partial multicast successes are marked sent (no per-device retries).
  Failed permanent registration tokens are cleaned up. No device => no_device.
  Scheduler checks up to 100 records per run; suitable for university demo scale.
- Storage is private: avoid getDownloadURL for private content. Storage rules
  that consult Firestore may need the service permission requested by Firebase.
- No production data, server service-account JSON, billing credentials or signing
  keystore should be committed. Firebase client config identifiers are not server keys.

## Verification checklist before handoff
| Test | Expected |
|---|---|
| flutter analyze / flutter test | clean / tests pass |
| Node syntax and unit tests | pass |
| local rule emulator tests | permitted own access; deny others/role edits |
| Register valid account | Firebase Auth account and Firestore user created |
| Bad input / wrong password | validation / actionable error |
| Sign out / sign in / restart | session gate follows real auth state |
| Forgot password | email reset link received for real account |
| Request mechanic role | pending, still owner until admin approval |
| Approve role administratively | mechanic home after snapshot refresh |
| Profile name and photo | persisted, image readable only in scope |
| Theme | light/dark/system retained locally |
| Dashboard | empty without records; reads real M2/M4 records later |
| Offline | existing dashboard cache visible; pending write syncs after reconnect |
| Android FCM | opt in, token in users/UID/devices; notification visibly received |
| Background FCM | app sent to background, generic notification displayed |
| Logout | current token removed and sign-in screen visible |
| GitHub | clean PR to develop after review |

### Independent FCM smoke test after deployment
Use a test account belonging to your own development project, not real users.
Enable notifications on an Android device with Google Play services and confirm
its device record exists. In Firebase Console as project administrator create
users/{testUid}/reminders/{testReminderId} with:
vehicleId: "demo-car" (string); title: "Demo service"; body: "Test reminder";
dueAt: current/past Timestamp; createdAt: current Timestamp; status: "pending".
Mark the record as test in your demo notes. Wait for the scheduled invocation
(usually within five minutes after indexes finish building), and verify visible
Android notification plus status sent/deliveredCount. Remove the test record
afterward. Foreground displays a snackbar; background uses the OS notification.
If FCM deployment or billing is unavailable, report it as NOT live-verified.

### Build and integration
Run flutter build apk --debug after Android testing. Use release signing only
according to team submission requirements, never share private signing keys.
Review git status, add intended files including pubspec.lock and functions lock,
commit on feature/core-firebase, push it, and open a PR targeting develop.
The final integrated APK and all other modules are not covered by this overlay.

## Authoring environment results
Node syntax and five pure reminder unit tests passed; offline npm resolution failed because dependencies are not cached. Flutter analyzer/tests,
Firebase emulator rules tests, cloud deployments and physical device tests
are not yet executed here. A real Firebase project/configuration is generated
on the user's machine by FlutterFire; no placeholder configuration or mock
authentication is included.


## GitHub handoff (after actual local checks)
Suggested commit: feat(core): integrate auth, dashboard, private Storage and FCM foundation
Suggested PR title: Member 1: Core & Firebase foundation
Target develop from feature/core-firebase; never directly main.
Review git diff and intended untracked files before staging. Include the generated
pubspec.lock and functions/package-lock.json; the latter is generated by npm
install, not fabricated here. Keep Firebase client configuration consistent with
team project, but never commit service-account keys, signing keys or credentials.
The next members merge the reviewed foundation and register their routes.
Open a second team integration PR for combined modules, then build the final APK.

See SCHEMA.md, COURSE_ALIGNMENT.md, REQUIREMENTS_MATRIX.md, TEST_REPORT.md and
STUDENT_GUIDE_AR.md for additional handoff notes.

## Minimal integration examples for teammate modules (not screens)
After login, in Member 2's own service:
```dart
final uid = FirebaseAuth.instance.currentUser!.uid;
final summary = FirebaseFirestore.instance.collection('users').doc(uid)
    .collection('dashboard').doc('summary');
await summary.set({'monthlyExpenses': monthlyTotal}, SetOptions(merge: true));
```
Member 4 writes only own summary fields and creates reminders:
```dart
await summary.set({'healthScore': score, 'nextService': nextServiceText},
    SetOptions(merge: true));
await FirebaseFirestore.instance.collection('users').doc(uid)
    .collection('reminders').add({
  'vehicleId': vehicleId,
  'title': title,
  'body': body,
  'dueAt': Timestamp.fromDate(dueDate),
  'status': 'pending',
  'createdAt': FieldValue.serverTimestamp(),
});
```
Replace variables with real M2/M4 calculation results; examples are illustrative,
not simulated dashboard data. M4 may include the optional mileageTarget field.
The scope and security rules are authoritative.
