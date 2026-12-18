import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final auth = FirebaseAuth.instance;
  final db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> profile(String uid) =>
      db.collection('users').doc(uid);

  // A transaction avoids overwriting a profile or its approved role.
  Future<void> ensureProfile(
    User user, {
    String? name,
    String requestedRole = 'owner',
  }) async {
    await db.runTransaction((tx) async {
      final ref = profile(user.uid);
      if (!(await tx.get(ref)).exists) {
        final display = name ?? user.displayName ?? 'Driver';
        tx.set(ref, {
          'email': user.email ?? '',
          'name': display.length >= 2 && display.length <= 80
              ? display
              : 'Driver',
          'role': 'owner',
          'requestedRole': requestedRole == 'mechanic' ? 'mechanic' : 'owner',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  Future<void> signIn(String email, String password) async {
    await auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    // AuthGate observes the profile. Only create it if it is genuinely missing.
  }

  Future<void> register(
    String name,
    String email,
    String password,
    String role,
  ) async {
    final credential = await auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user!;
    await user.updateDisplayName(name.trim());
    await ensureProfile(user, name: name.trim(), requestedRole: role);
  }

  Future<void> reset(String email) =>
      auth.sendPasswordResetEmail(email: email.trim());

  Future<void> updateName(String name) async {
    final user = auth.currentUser!;
    await profile(user.uid).update({'name': name.trim()});
  }

  Future<void> requestMechanicApproval() async {
    final user = auth.currentUser!;
    await profile(user.uid).update({'requestedRole': 'mechanic'});
  }
}
