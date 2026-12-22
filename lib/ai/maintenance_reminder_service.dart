
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MaintenanceReminder {
  final String id;
  final String vehicleId;
  final String title;
  final String description;
  final DateTime reminderDate;
  final int? targetOdometer;
  final String status;
  final DateTime? createdAt;

  const MaintenanceReminder({
    this.id = '',
    this.vehicleId = '',
    required this.title,
    required this.description,
    required this.reminderDate,
    this.targetOdometer,
    this.status = 'pending',
    this.createdAt,
  });

  bool get isDue {
    return status == 'pending' &&
        !reminderDate.isAfter(DateTime.now());
  }

  bool isDueByMileage(int currentOdometer) {
    return status == 'pending' &&
        targetOdometer != null &&
        currentOdometer >= targetOdometer!;
  }

  Map<String, dynamic> toMap() {
    return {
      'vehicleId': vehicleId,
      'title': title,
      'body': description,
      'dueAt': Timestamp.fromDate(reminderDate),
      'mileageTarget': targetOdometer,
      'status': status,
      'createdAt': createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
    };
  }

  factory MaintenanceReminder.fromMap(
    Map<String, dynamic> map, {
    String id = '',
  }) {
    final rawDate = map['dueAt'] ?? map['reminderDate'];

    DateTime parsedDate;

    if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else if (rawDate is DateTime) {
      parsedDate = rawDate;
    } else if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    } else {
      parsedDate = DateTime.now();
    }

    final rawCreatedAt = map['createdAt'];
    DateTime? parsedCreatedAt;

    if (rawCreatedAt is Timestamp) {
      parsedCreatedAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is DateTime) {
      parsedCreatedAt = rawCreatedAt;
    }

    final rawMileage =
        map['mileageTarget'] ?? map['targetOdometer'];

    final int? parsedMileage =
        rawMileage is num ? rawMileage.toInt() : null;

    return MaintenanceReminder(
      id: id,
      vehicleId: map['vehicleId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      description:
          (map['body'] ?? map['description']) as String? ?? '',
      reminderDate: parsedDate,
      targetOdometer: parsedMileage,
      status: map['status'] as String? ?? 'pending',
      createdAt: parsedCreatedAt,
    );
  }
}

class MaintenanceReminderService {
  final FirebaseFirestore? _database;
  final FirebaseAuth? _firebaseAuth;

  FirebaseFirestore get _db =>
      _database ?? FirebaseFirestore.instance;

  FirebaseAuth get _auth =>
      _firebaseAuth ?? FirebaseAuth.instance;

  MaintenanceReminderService({
    FirebaseFirestore? db,
    FirebaseAuth? auth,
  })  : _database = db,
        _firebaseAuth = auth;

  String get _uid {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError(
        'User must be signed in to manage reminders.',
      );
    }

    return user.uid;
  }

  CollectionReference<Map<String, dynamic>>
      get _remindersCollection {
    return _db
        .collection('users')
        .doc(_uid)
        .collection('reminders');
  }

  void _validateReminder(MaintenanceReminder reminder) {
    if (reminder.title.trim().isEmpty ||
        reminder.description.trim().isEmpty) {
      throw ArgumentError(
        'Reminder title and description cannot be empty.',
      );
    }

    if (reminder.targetOdometer != null &&
        reminder.targetOdometer! < 0) {
      throw ArgumentError(
        'Target odometer cannot be negative.',
      );
    }

    if (reminder.reminderDate.year < 2000) {
      throw ArgumentError('Invalid reminder date.');
    }
  }

  MaintenanceReminder createReminder({
    required String title,
    required String description,
    required DateTime reminderDate,
    int? targetOdometer,
    String vehicleId = '',
  }) {
    final reminder = MaintenanceReminder(
      vehicleId: vehicleId,
      title: title.trim(),
      description: description.trim(),
      reminderDate: reminderDate,
      targetOdometer: targetOdometer,
    );

    _validateReminder(reminder);

    return reminder;
  }

  Future<void> saveReminder({
    required String vehicleId,
    required MaintenanceReminder reminder,
  }) async {
    final savedReminder = MaintenanceReminder(
      vehicleId: vehicleId,
      title: reminder.title,
      description: reminder.description,
      reminderDate: reminder.reminderDate,
      targetOdometer: reminder.targetOdometer,
      status: 'pending',
    );

    _validateReminder(savedReminder);

    if (vehicleId.trim().isEmpty) {
      throw ArgumentError('A vehicle must be selected.');
    }

    await _remindersCollection.add(savedReminder.toMap());
  }

  Stream<List<MaintenanceReminder>> watchReminders({
    String? vehicleId,
  }) {
    Query<Map<String, dynamic>> query =
        _remindersCollection.orderBy('dueAt');

    if (vehicleId != null && vehicleId.isNotEmpty) {
      query = query.where('vehicleId', isEqualTo: vehicleId);
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return MaintenanceReminder.fromMap(
          doc.data(),
          id: doc.id,
        );
      }).toList();
    });
  }

  Future<List<MaintenanceReminder>> getReminders({
    String? vehicleId,
  }) async {
    Query<Map<String, dynamic>> query =
        _remindersCollection.orderBy('dueAt');

    if (vehicleId != null && vehicleId.isNotEmpty) {
      query = query.where('vehicleId', isEqualTo: vehicleId);
    }

    final snapshot = await query.get();

    return snapshot.docs.map((doc) {
      return MaintenanceReminder.fromMap(
        doc.data(),
        id: doc.id,
      );
    }).toList();
  }

  List<MaintenanceReminder> getDueReminders(
    List<MaintenanceReminder> reminders,
  ) {
    return reminders.where((reminder) => reminder.isDue).toList();
  }

  List<MaintenanceReminder> getMileageDueReminders({
    required List<MaintenanceReminder> reminders,
    required int currentOdometer,
  }) {
    return reminders.where((reminder) {
      return reminder.isDueByMileage(currentOdometer);
    }).toList();
  }

  Future<void> updateReminder({
    required String reminderId,
    required String vehicleId,
    required MaintenanceReminder reminder,
  }) async {
    if (reminderId.trim().isEmpty ||
        vehicleId.trim().isEmpty) {
      throw ArgumentError(
        'Reminder ID and vehicle ID are required.',
      );
    }

    _validateReminder(reminder);

    await _remindersCollection.doc(reminderId).update({
      'vehicleId': vehicleId,
      'title': reminder.title.trim(),
      'body': reminder.description.trim(),
      'dueAt': Timestamp.fromDate(reminder.reminderDate),
      'mileageTarget': reminder.targetOdometer,
    });
  }

  Future<void> deleteReminder(String reminderId) async {
    if (reminderId.trim().isEmpty) {
      throw ArgumentError('Reminder ID is required.');
    }

    await _remindersCollection.doc(reminderId).delete();
  }
}
