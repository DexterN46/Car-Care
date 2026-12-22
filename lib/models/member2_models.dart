// === MEMBER 2 (Vehicle & Maintenance) START ===
import 'package:cloud_firestore/cloud_firestore.dart';

class VehicleModel {
  final String id;
  final String ownerUid;
  final String brand;
  final String model;
  final int year;
  final int odometerKm;
  final String? photoPath;

  const VehicleModel({
    required this.id,
    required this.ownerUid,
    required this.brand,
    required this.model,
    required this.year,
    required this.odometerKm,
    this.photoPath,
  });

  VehicleModel copyWith({
    String? id,
    String? ownerUid,
    String? brand,
    String? model,
    int? year,
    int? odometerKm,
    String? photoPath,
    bool clearPhotoPath = false,
  }) {
    return VehicleModel(
      id: id ?? this.id,
      ownerUid: ownerUid ?? this.ownerUid,
      brand: brand ?? this.brand,
      model: model ?? this.model,
      year: year ?? this.year,
      odometerKm: odometerKm ?? this.odometerKm,
      photoPath: clearPhotoPath ? null : (photoPath ?? this.photoPath),
    );
  }

  factory VehicleModel.fromFirestore(String id, Map<String, dynamic> data) {
    final rawUid = data['uid'] ?? data['ownerUid'];
    return VehicleModel(
      id: id,
      ownerUid: rawUid is String ? rawUid : '',
      brand: data['brand'] is String ? data['brand'] as String : '',
      model: data['model'] is String ? data['model'] as String : '',
      year: (data['year'] as num?)?.toInt() ?? 0,
      odometerKm: (data['odometerKm'] as num?)?.toInt() ?? 0,
      photoPath: data['photoPath'] is String ? data['photoPath'] as String : null,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'uid': ownerUid,
        'brand': brand,
        'model': model,
        'year': year,
        'odometerKm': odometerKm,
        if (photoPath != null) 'photoPath': photoPath,
      };
}

class MaintenanceRecordModel {
  final String id;
  final String ownerUid;
  final String vehicleId;
  final String serviceType;
  final double cost;
  final int odometerKm;
  final int? nextServiceKm;
  final DateTime date;
  final String? invoicePhotoPath;

  const MaintenanceRecordModel({
    required this.id,
    required this.ownerUid,
    required this.vehicleId,
    required this.serviceType,
    required this.cost,
    required this.odometerKm,
    this.nextServiceKm,
    required this.date,
    this.invoicePhotoPath,
  });

  MaintenanceRecordModel copyWith({
    String? id,
    String? ownerUid,
    String? vehicleId,
    String? serviceType,
    double? cost,
    int? odometerKm,
    int? nextServiceKm,
    bool clearNextServiceKm = false,
    DateTime? date,
    String? invoicePhotoPath,
    bool clearInvoicePhotoPath = false,
  }) {
    return MaintenanceRecordModel(
      id: id ?? this.id,
      ownerUid: ownerUid ?? this.ownerUid,
      vehicleId: vehicleId ?? this.vehicleId,
      serviceType: serviceType ?? this.serviceType,
      cost: cost ?? this.cost,
      odometerKm: odometerKm ?? this.odometerKm,
      nextServiceKm:
          clearNextServiceKm ? null : (nextServiceKm ?? this.nextServiceKm),
      date: date ?? this.date,
      invoicePhotoPath: clearInvoicePhotoPath
          ? null
          : (invoicePhotoPath ?? this.invoicePhotoPath),
    );
  }

  factory MaintenanceRecordModel.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    final rawUid = data['uid'] ?? data['ownerUid'];
    final ts = data['date'];
    return MaintenanceRecordModel(
      id: id,
      ownerUid: rawUid is String ? rawUid : '',
      vehicleId: data['vehicleId'] is String ? data['vehicleId'] as String : '',
      serviceType:
          data['serviceType'] is String ? data['serviceType'] as String : '',
      cost: (data['cost'] as num?)?.toDouble() ?? 0,
      odometerKm: (data['odometerKm'] as num?)?.toInt() ?? 0,
      nextServiceKm: (data['nextServiceKm'] as num?)?.toInt(),
      date: ts is Timestamp ? ts.toDate() : DateTime.now(),
      invoicePhotoPath: data['invoicePhotoPath'] is String
          ? data['invoicePhotoPath'] as String
          : null,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'uid': ownerUid,
        'vehicleId': vehicleId,
        'serviceType': serviceType,
        'cost': cost,
        'odometerKm': odometerKm,
        if (nextServiceKm != null) 'nextServiceKm': nextServiceKm,
        'date': Timestamp.fromDate(date),
        if (invoicePhotoPath != null) 'invoicePhotoPath': invoicePhotoPath,
      };
}

class FuelRecordModel {
  final String id;
  final String ownerUid;
  final String vehicleId;
  final double liters;
  final double totalCost;
  final int odometerKm;
  final bool fullTank;
  final DateTime date;

  const FuelRecordModel({
    required this.id,
    required this.ownerUid,
    required this.vehicleId,
    required this.liters,
    required this.totalCost,
    required this.odometerKm,
    required this.fullTank,
    required this.date,
  });

  FuelRecordModel copyWith({
    String? id,
    String? ownerUid,
    String? vehicleId,
    double? liters,
    double? totalCost,
    int? odometerKm,
    bool? fullTank,
    DateTime? date,
  }) {
    return FuelRecordModel(
      id: id ?? this.id,
      ownerUid: ownerUid ?? this.ownerUid,
      vehicleId: vehicleId ?? this.vehicleId,
      liters: liters ?? this.liters,
      totalCost: totalCost ?? this.totalCost,
      odometerKm: odometerKm ?? this.odometerKm,
      fullTank: fullTank ?? this.fullTank,
      date: date ?? this.date,
    );
  }

  factory FuelRecordModel.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    final rawUid = data['uid'] ?? data['ownerUid'];
    final ts = data['date'];
    return FuelRecordModel(
      id: id,
      ownerUid: rawUid is String ? rawUid : '',
      vehicleId: data['vehicleId'] is String ? data['vehicleId'] as String : '',
      liters: (data['liters'] as num?)?.toDouble() ?? 0,
      totalCost: (data['totalCost'] as num?)?.toDouble() ?? 0,
      odometerKm: (data['odometerKm'] as num?)?.toInt() ?? 0,
      fullTank: data['fullTank'] == true,
      date: ts is Timestamp ? ts.toDate() : DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'uid': ownerUid,
        'vehicleId': vehicleId,
        'liters': liters,
        'totalCost': totalCost,
        'odometerKm': odometerKm,
        'fullTank': fullTank,
        'date': Timestamp.fromDate(date),
      };
}

/// Computes L/100 km across consecutive full-tank records sorted by odometer.
double? calculateFuelConsumptionLPer100Km(List<FuelRecordModel> records) {
  final fullTanks = records.where((r) => r.fullTank).toList()
    ..sort((a, b) => a.odometerKm.compareTo(b.odometerKm));
  if (fullTanks.length < 2) return null;

  final prev = fullTanks[fullTanks.length - 2];
  final curr = fullTanks.last;
  final distance = curr.odometerKm - prev.odometerKm;
  if (distance <= 0) return null;

  return (curr.liters / distance) * 100.0;
}
// === MEMBER 2 (Vehicle & Maintenance) END ===