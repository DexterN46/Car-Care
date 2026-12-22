# Course alignment — Member 1

The source uses the course's own building blocks, not a second Flutter project.
The supplied lecture PDFs were text-extracted and reviewed by topic; the
separate code reference covers examples for the first UI lectures.

| Supplied course file | Course concept | CarCare use |
|---|---|---|
| Lec1&2 | Cross-platform Flutter, declarative UI, architecture, privacy, APK | Existing Android/web project, separation of UI, models, providers, services; private records and safe handoff |
| Lec03 | MaterialApp, Scaffold, StatelessWidget, StatefulWidget, setState, const, hot reload | Bootstrap, AuthScreen, HomeShell, SplashScreen, button and form widgets |
| Lec04 | Row, Column, Padding, SizedBox, Wrap, SafeArea, responsive constraints | Dashboard metrics adapt to width, auth constrained and scrollable, bottom navigation, card layout |
| Lec05 | ListView, ListTile, dropdown choices, list state | Dashboard, reminder tiles, settings, account type selector |
| Lec06 (lecture titled Navigation & Forms) | Navigator.push, MaterialPageRoute, Form, GlobalKey, TextFormField, validator, controllers | Auth and profile forms, module routing, identity-scoped navigator |
| Lec07 (State Management) | Local vs shared state, ChangeNotifier, MultiProvider, watch/read, notifyListeners | AuthProvider, ThemeProvider; setState for form fields, menu selection, upload progress |
| Lec09 (Storage & APIs) | async/await, FutureBuilder, SharedPreferencesAsync, typed data, error/empty/loading | Persistent theme and notification preference, asynchronous profile image fetch, UserModel |
| Lec10 (Firebase) | FlutterFire CLI, initializeApp, FirebaseAuth, UID, Cloud Firestore documents, timestamps, snapshots, queries and rules | Actual FlutterFire setup, auth lifecycle, Firestore dashboard, role rules, server timestamps |
| Lec11 (AI-assisted development) | Review actual code, avoid fabricated evidence, run tests, human review, scoped changes | Reuse the starter overlay, explicit test statuses, no invented Firebase project, teammate boundaries |
| Flutter Lectures Code Reference & Line-by-Line Trace | Entry point, widget tree, state and reusable layouts | main, AppTheme, ProfileScreen, shared widgets and responsive Dashboard |

SQLite and HTTP/REST belong to other project requirements, not this member.
Storage, FCM, scheduled functions and offline cache extend the Firebase lecture
because they are explicit bonus requirements. Admin approval and strict rules
are required security boundaries rather than unnecessary complexity.
