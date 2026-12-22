import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid, email, name, role, requestedRole;
  final String? photoPath;
  final DateTime? createdAt;
  const UserModel({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    required this.requestedRole,
    this.photoPath,
    this.createdAt,
  });

  factory UserModel.fromJson(String uid, Map<String, dynamic> data) {
    return UserModel(
      uid: uid,
      email: data['email'] is String ? data['email'] as String : '',
      name: data['name'] is String ? data['name'] as String : 'Driver',
      role: data['role'] == 'mechanic' ? 'mechanic' : 'owner',
      requestedRole: data['requestedRole'] == 'mechanic' ? 'mechanic' : 'owner',
      photoPath: data['photoPath'] is String
          ? data['photoPath'] as String
          : null,
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : null,
    );
  }

  bool get isMechanic => role == 'mechanic';
  bool get mechanicPending => requestedRole == 'mechanic' && !isMechanic;
}
