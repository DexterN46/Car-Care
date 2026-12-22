# CarCare
Smart vehicle maintenance and assistance — Flutter & Firebase.

Member 1 foundation: real Firebase Authentication, owner/mechanic role workflow,
shared UI and navigation, profile/settings, live Firestore dashboard, private
Storage, offline Android cache, security rules and scheduled FCM reminders.

Read [Member 1 handoff](docs/MEMBER1_HANDOFF.md) for the data contract, feature
integration instructions, Firebase setup, security assumptions and acceptance
tests. Member 2, 3 and 4 routes are intentionally not implemented here.

Run `flutter pub get`, configure Firebase for Android and web using
`flutterfire configure`, then `flutter analyze`, `flutter test` and
`flutter run`. Deployment is a separate explicitly approved operation.

## Documentation
- [Schema and permissions](docs/SCHEMA.md)
- [Integration contracts](docs/MEMBER1_HANDOFF.md)
- [Requirements matrix](docs/REQUIREMENTS_MATRIX.md)
- [Actual test report](docs/TEST_REPORT.md)
- [Course alignment](docs/COURSE_ALIGNMENT.md)
- [Arabic student discussion guide](docs/STUDENT_GUIDE_AR.md)

The real project generates firebase_options.dart during installation.
No production deployment, billing change, remote push or actual APK is included.
