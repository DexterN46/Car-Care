import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/member2_models.dart';
import 'storage_service.dart';

class Member2Services {
  final FirebaseFirestore _db;
  final StorageService _storage;

  Member2Services({
    FirebaseFirestore? db,
    StorageService? storage,
  })  : _db = db ?? FirebaseFirestore.instance,
        _storage = storage ?? StorageService();

  CollectionReference _vehiclesCol(String uid) =>
      _db.collection('users').doc(uid).collection('vehicles');

  CollectionReference _maintenanceCol(String uid) =>
      _db.collection('users').doc(uid).collection('maintenance');

  CollectionReference _fuelCol(String uid) =>
      _db.collection('users').doc(uid).collection('fuel_records');

  Stream<List<VehicleModel>> watchVehicles(String uid) {
  return _vehiclesCol(uid).snapshots().map(
        (snap) => snap.docs
            .map((d) => VehicleModel.fromFirestore(
                  d.id,
                  d.data() as Map<String, dynamic>,
                ))
            .toList(),
      );
}

  Future<String> addVehicle(
    String uid,
    VehicleModel vehicle, {
    Uint8List? photoBytes,
    String? photoMime,
    String? photoId,
  }) async {
    final doc = _vehiclesCol(uid).doc();
    String? uploadedPath = vehicle.photoPath;

    if (photoBytes != null && photoMime != null) {
      uploadedPath = await _storage.uploadUserImage(
        'vehicles',
        photoId ?? doc.id,
        photoBytes,
        photoMime,
      );
    }

    final payload = vehicle.copyWith(ownerUid: uid).toFirestore();
    if (uploadedPath != null) payload['photoPath'] = uploadedPath;

    await doc.set(payload);
    return doc.id;
  }

  Future<void> updateVehicle(
    String uid,
    String vehicleId,
    Map<String, dynamic> patch,
  ) async {
    await _vehiclesCol(uid).doc(vehicleId).update(patch);
  }

  Future<void> deleteVehicle(
    String uid,
    String vehicleId, {
    String? photoPath,
    bool deleteRelatedRecords = true,
  }) async {
    final batch = _db.batch();
    batch.delete(_vehiclesCol(uid).doc(vehicleId));

    if (deleteRelatedRecords) {
      final maintSnap = await _maintenanceCol(uid)
          .where('vehicleId', isEqualTo: vehicleId)
          .get();
      for (final doc in maintSnap.docs) {
        batch.delete(doc.reference);
      }

      final fuelSnap = await _fuelCol(uid)
          .where('vehicleId', isEqualTo: vehicleId)
          .get();
      for (final doc in fuelSnap.docs) {
        batch.delete(doc.reference);
      }
    }

    await batch.commit();

    if (photoPath != null && photoPath.isNotEmpty) {
      try {
        await _storage.deleteImage(photoPath);
      } catch (_) {}
    }
  }

  Future<void> updateMileage(
    String uid,
    String vehicleId,
    int newOdometerKm,
  ) async {
    if (newOdometerKm < 0) {
      throw ArgumentError('Odometer cannot be negative.');
    }

    await _vehiclesCol(uid).doc(vehicleId).update({
      'odometerKm': newOdometerKm,
      'mileageUpdatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<MaintenanceRecordModel>> watchMaintenance(
    String uid, {
    String? vehicleId,
  }) {
    Query q = _maintenanceCol(uid);
    if (vehicleId != null) {
      q = q.where('vehicleId', isEqualTo: vehicleId);
    }

   return q.snapshots().map(
      (snap) => snap.docs
          .map((d) => MaintenanceRecordModel.fromFirestore(
                d.id,
                d.data() as Map<String, dynamic>,
              ))
          .toList(),
    );
  }

  Future<String> addMaintenance(
    String uid,
    MaintenanceRecordModel record, {
    Uint8List? invoiceBytes,
    String? invoiceMime,
    String? invoiceId,
  }) async {
    final doc = _maintenanceCol(uid).doc();
    String? uploadedPath = record.invoicePhotoPath;

    if (invoiceBytes != null && invoiceMime != null) {
      uploadedPath = await _storage.uploadUserImage(
        'invoices',
        invoiceId ?? doc.id,
        invoiceBytes,
        invoiceMime,
      );
    }

    final payload = record.copyWith(ownerUid: uid).toFirestore();
    if (uploadedPath != null) payload['invoicePhotoPath'] = uploadedPath;

    await doc.set(payload);
    return doc.id;
  }

  Future<void> updateMaintenance(
    String uid,
    String recordId,
    Map<String, dynamic> patch,
  ) async {
    await _maintenanceCol(uid).doc(recordId).update(patch);
  }

  Future<void> deleteMaintenance(String uid, String recordId) async {
    await _maintenanceCol(uid).doc(recordId).delete();
  }

  Stream<List<FuelRecordModel>> watchFuel(
    String uid, {
    String? vehicleId,
  }) {
    Query q = _fuelCol(uid);
    if (vehicleId != null) {
      q = q.where('vehicleId', isEqualTo: vehicleId);
    }

    return q.snapshots().map(
      (snap) => snap.docs
          .map((d) => FuelRecordModel.fromFirestore(
                d.id,
                d.data() as Map<String, dynamic>,
              ))
          .toList(),
    );
  }

  Future<String> addFuel(String uid, FuelRecordModel record) async {
    final doc = _fuelCol(uid).doc();
    await doc.set(record.copyWith(ownerUid: uid).toFirestore());
    return doc.id;
  }

  Future<void> updateFuel(
    String uid,
    String recordId,
    Map<String, dynamic> patch,
  ) async {
    await _fuelCol(uid).doc(recordId).update(patch);
  }

  Future<void> deleteFuel(String uid, String recordId) async {
    await _fuelCol(uid).doc(recordId).delete();
  }
}
