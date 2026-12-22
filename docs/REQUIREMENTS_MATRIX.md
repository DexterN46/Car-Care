# Member 1 completion matrix

Implementation: source written/reviewed, not equivalent to live verification.
PASS = actually executed successfully; NOT RUN = not executed; BLOCKED = external
dependency. All entries refer to Member 1 only.

| ID | Original requirement / bonus | Files | Implementation | Test status | Dependency / notes |
|---|---|---|---|---|---|
| M1-01 | One shared Flutter project / modular structure | lib, Install-CarCare.ps1 | Source overlay | BLOCKED | Existing project on Windows; no second project created |
| M1-02 | Firebase configuration Android/web | main.dart, installer, Firebase config | Actual bootstrap, generated options required | BLOCKED | Real project ID, FlutterFire, account permission |
| M1-03 | Shared light/dark theme and preferences | core/app_theme.dart, app_colors.dart, theme_provider.dart | Implemented | NOT RUN | Flutter SDK needed |
| M1-04 | Shared widgets responsive layout | shared_widgets.dart, all screens | Implemented | NOT RUN | Flutter widget/layout tests needed |
| M1-05 | Splash and initialization failures | main.dart, splash_screen.dart | Implemented | NOT RUN | SDK; no fake configuration |
| M1-06 | Login and session restoration | auth_screen.dart, auth_provider.dart, auth_service.dart, main.dart | Implemented | BLOCKED | Auth enabled, real device |
| M1-07 | Register, role request, validation, confirmation | same auth files, user_model.dart | Implemented | BLOCKED | Auth + Firestore rules |
| M1-08 | Password recovery and logout | auth files, settings_screen.dart | Implemented | BLOCKED | Real reset email/device cleanup |
| M1-09 | Owner/mechanic authorization | firestore.rules, storage.rules, profile_screen.dart | Implemented; approved by trusted admin | NOT RUN | Emulator and admin approval workflow |
| M1-10 | Provider shared auth/theme state | providers/, main.dart | Implemented | NOT RUN | SDK |
| M1-11 | Dashboard vehicle/mileage/expenses | dashboard_screen.dart, schema | Implemented reading actual data | BLOCKED | M2 supplies data |
| M1-12 | Dashboard score, service and reminders | dashboard_screen.dart, schema | Implemented reading actual data | BLOCKED | M4 supplies data |
| M1-13 | Navigation and routes to team modules | home_shell.dart, app_routes.dart, main.dart | Implemented; module hooks only | BLOCKED | M2/M3/M4 screens not supplied |
| M1-14 | Profile display/edit and image | profile_screen.dart, auth_service.dart, storage_service.dart | Implemented | BLOCKED | Storage bucket, permissions |
| M1-15 | Settings / theme / notification toggles | settings_screen.dart, providers, notification_service.dart | Implemented | NOT RUN | Device and SDK |
| M1-16 | Shared Firestore architecture | firestore.rules, firestore.indexes.json, docs/SCHEMA.md | Implemented/contract documented | NOT RUN | Emulator/teammate confirmation |
| M1-17 | Storage shared profile/car/invoice/chat images | storage_service.dart, storage.rules | Implemented with progress, path and metadata validation | BLOCKED | Bucket and real device |
| M1-18 | Firestore Security Rules | firestore.rules, functions/rules.test.js | Default-deny implemented | NOT RUN | Local Emulator Suite dependencies |
| M1-19 | Storage Security Rules | storage.rules, functions/rules.test.js | Implemented | NOT RUN | Local emulator; cross-service permissions |
| M1-20 | Advanced: offline cache/pending write status | main.dart, dashboard_screen.dart | Android persistence and labels | NOT RUN | Device offline/reconnect test |
| M1-21 | Advanced: FCM registration/refresh/preference | notification_service.dart, settings_screen.dart, home_shell.dart | Android implemented | BLOCKED | Compatible Android, permissions and deployed Firebase |
| M1-22 | Advanced: remote foreground/background alerts | home_shell.dart, functions/index.js | Foreground snackbar; OS notification payload | BLOCKED | Real FCM delivery |
| M1-23 | Advanced: scheduled Cloud Functions | functions/index.js, reminder_logic.js | Implemented claims/leases, retries, expiration cleanup | PASS for pure logic + JS syntax; BLOCKED live | Node deps; billing approval; no exactly-once claim |
| M1-24 | Shared M2 contracts | docs/SCHEMA.md, MEMBER1_HANDOFF.md, app_routes.dart | Documented | BLOCKED | M2 implementation |
| M1-25 | Shared M3 contracts incl. chat storage | same, rules, services | Documented/implemented boundary | BLOCKED | M3 calling SDK and token/signaling contract missing; calls remain denied |
| M1-26 | M4 reminder/FCM and summary contract | same, functions | Implemented/documented | BLOCKED | M4 prediction and reminder UI |
| M1-27 | Unit / widget / defensive tests | test/widget_test.dart, functions tests | Test source provided | PASS Node pure tests; others NOT RUN | Flutter, emulator deps |
| M1-28 | GitHub integration lead, PR, APK | installer, verification and docs | Handoff prepared | BLOCKED | Repo, local Windows, teammate code; no remote push or merge |
| M1-29 | Requirements, course alignment, study notes | docs/ | Written | Reviewed | Student must verify and understand |
| M1-30 | Safe Windows install and deployment | Install-/Verify-/Deploy-CarCare.ps1 | Written | NOT RUN | PowerShell not installed in authoring environment |

## Decisions
Maintain starting team schema; expense totals derived from M2 records.
Use one auth form with three logical screen modes to share validators.
Owner/Mechanic requests start as owner until trusted admin approval.
Android FCM only, web auth/Firestore intended; no persistent web cache.
Keep lock-screen notification generic to avoid exposing private details.
FCM accepted count is not actual displayed notification count.
Final integrated app and APK are a separate deliverable after all branches merge.
