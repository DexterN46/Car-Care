import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/member2_models.dart';
import '../services/member2_services.dart';

class MonthlyExpensePoint {
  final DateTime month;
  final double maintenanceTotal;
  final double fuelTotal;

  const MonthlyExpensePoint({
    required this.month,
    required this.maintenanceTotal,
    required this.fuelTotal,
  });

  double get total => maintenanceTotal + fuelTotal;
}

class Member2Provider extends ChangeNotifier {
  final Member2Services _service;
  final FirebaseFirestore? _db;

  Member2Provider({Member2Services? service, FirebaseFirestore? db})
      : _service = service ?? Member2Services(db: db),
        _db = db;

  String? _uid;
  String? _selectedVehicleId;
  int _bindingVersion = 0;
  bool _maintenanceLoaded = false;
  bool _fuelLoaded = false;
  double? _lastSummaryTotal;
  bool _disposed = false;

  List<VehicleModel> vehicles = const [];
  List<MaintenanceRecordModel> maintenance = const [];
  List<FuelRecordModel> fuel = const [];

  bool loading = false;
  bool busy = false;
  String? error;

  StreamSubscription<List<VehicleModel>>? _vehiclesSub;
  StreamSubscription<List<MaintenanceRecordModel>>? _maintenanceSub;
  StreamSubscription<List<FuelRecordModel>>? _fuelSub;

  String? get uid => _uid;
  String? get selectedVehicleId => _selectedVehicleId;

  VehicleModel? get selectedVehicle {
    if (vehicles.isEmpty) return null;
    if (_selectedVehicleId == null) return vehicles.first;

    for (final v in vehicles) {
      if (v.id == _selectedVehicleId) return v;
    }

    return vehicles.first;
  }

  List<MaintenanceRecordModel> get selectedVehicleMaintenance {
    final v = selectedVehicle;

    if (v == null) return const [];

    return maintenance.where((m) => m.vehicleId == v.id).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  List<FuelRecordModel> get selectedVehicleFuel {
    final v = selectedVehicle;

    if (v == null) return const [];

    return fuel.where((f) => f.vehicleId == v.id).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  double? get selectedVehicleConsumptionLPer100Km =>
      calculateFuelConsumptionLPer100Km(selectedVehicleFuel);

  double currentMonthExpenses({
    DateTime? now,
    bool allVehicles = false,
  }) {
    final ref = now ?? DateTime.now();
    final vId = allVehicles ? null : selectedVehicle?.id;

    double sum = 0;

    for (final m in maintenance) {
      if (vId != null && m.vehicleId != vId) continue;

      if (m.date.year == ref.year && m.date.month == ref.month) {
        sum += m.cost;
      }
    }

    for (final f in fuel) {
      if (vId != null && f.vehicleId != vId) continue;

      if (f.date.year == ref.year && f.date.month == ref.month) {
        sum += f.totalCost;
      }
    }

    return sum;
  }

  List<MonthlyExpensePoint> monthlySeries({
    int monthsCount = 6,
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();
    final vId = selectedVehicle?.id;

    final months = List.generate(monthsCount, (i) {
      final offset = monthsCount - 1 - i;
      return DateTime(ref.year, ref.month - offset, 1);
    });

    return months.map((mDate) {
      double mSum = 0;

      for (final m in maintenance) {
        if (vId != null && m.vehicleId != vId) continue;

        if (m.date.year == mDate.year &&
            m.date.month == mDate.month) {
          mSum += m.cost;
        }
      }

      double fSum = 0;

      for (final f in fuel) {
        if (vId != null && f.vehicleId != vId) continue;

        if (f.date.year == mDate.year &&
            f.date.month == mDate.month) {
          fSum += f.totalCost;
        }
      }

      return MonthlyExpensePoint(
        month: mDate,
        maintenanceTotal: mSum,
        fuelTotal: fSum,
      );
    }).toList();
  }

  // Synchronize monthly expenses with the Dashboard.
  // Wait until both maintenance and fuel records are loaded.

  Future<void> _syncMonthlyExpenses(String uid, int version) async {
    if (_disposed ||
        version != _bindingVersion ||
        _uid != uid ||
        !_maintenanceLoaded ||
        !_fuelLoaded) {
      return;
    }

    final total = currentMonthExpenses(allVehicles: true);

    if (!total.isFinite || total < 0 || _lastSummaryTotal == total) {
      return;
    }

    _lastSummaryTotal = total;

    try {
      await (_db ?? FirebaseFirestore.instance)
          .collection('users')
          .doc(uid)
          .collection('dashboard')
          .doc('summary')
          .set(
        {'monthlyExpenses': total},
        SetOptions(merge: true),
      );
    } catch (e) {
      if (!_disposed &&
          version == _bindingVersion &&
          _lastSummaryTotal == total) {
        _lastSummaryTotal = null;
      }

      debugPrint('Could not sync monthly expenses: $e');
    }
  }

  Future<void> bindUser(String? uid) async {
    if (_disposed || _uid == uid) return;

    final version = ++_bindingVersion;

    _uid = uid;
    _selectedVehicleId = null;
    _maintenanceLoaded = false;
    _fuelLoaded = false;
    _lastSummaryTotal = null;

    error = null;

    // Clear previous account data.

    vehicles = const [];
    maintenance = const [];
    fuel = const [];

    loading = uid != null && uid.isNotEmpty;

    final cancellation = _cancelSubscriptions();

    notifyListeners();

    await cancellation;

    if (_disposed || version != _bindingVersion) return;
    if (uid == null || uid.isEmpty) return;

    _vehiclesSub = _service.watchVehicles(uid).listen(
      (items) {
        if (_disposed || version != _bindingVersion) return;

        vehicles = items;

        if (_selectedVehicleId == null && items.isNotEmpty) {
          _selectedVehicleId = items.first.id;
        } else if (_selectedVehicleId != null &&
            !items.any((v) => v.id == _selectedVehicleId)) {
          _selectedVehicleId =
              items.isNotEmpty ? items.first.id : null;
        }

        loading = false;

        notifyListeners();
      },
      onError: (Object _) {
        if (_disposed || version != _bindingVersion) return;

        error = 'تعذر تحميل بيانات العربيات.';
        loading = false;

        notifyListeners();
      },
    );

    _maintenanceSub = _service.watchMaintenance(uid).listen(
      (items) {
        if (_disposed || version != _bindingVersion) return;

        maintenance = items;
        _maintenanceLoaded = true;

        notifyListeners();

        unawaited(_syncMonthlyExpenses(uid, version));
      },
      onError: (Object _) {
        if (_disposed || version != _bindingVersion) return;

        _maintenanceLoaded = false;
        error = 'تعذر تحميل سجلات الصيانة.';

        notifyListeners();
      },
    );

    _fuelSub = _service.watchFuel(uid).listen(
      (items) {
        if (_disposed || version != _bindingVersion) return;

        fuel = items;
        _fuelLoaded = true;

        notifyListeners();

        unawaited(_syncMonthlyExpenses(uid, version));
      },
      onError: (Object _) {
        if (_disposed || version != _bindingVersion) return;

        _fuelLoaded = false;
        error = 'تعذر تحميل سجلات البنزين.';

        notifyListeners();
      },
    );
  }

  void selectVehicle(String vehicleId) {
    if (_selectedVehicleId == vehicleId) return;

    _selectedVehicleId = vehicleId;

    notifyListeners();
  }

  Future<bool> _runMutation(
    Future<void> Function() action,
  ) async {
    final currentUid = _uid;

    if (currentUid == null || currentUid.isEmpty) {
      error = 'يجب تسجيل الدخول أولاً.';

      notifyListeners();

      return false;
    }

    if (busy) return false;

    busy = true;
    error = null;

    notifyListeners();

    try {
      await action();
      return true;
    } catch (e) {
      error = e is ArgumentError
          ? e.message.toString()
          : 'فشلت العملية.';

      return false;
    } finally {
      busy = false;

      notifyListeners();
    }
  }

  Future<bool> addVehicle(
    VehicleModel vehicle, {
    Uint8List? photoBytes,
    String? photoMime,
    String? photoId,
  }) =>
      _runMutation(() async {
        final id = await _service.addVehicle(
          _uid!,
          vehicle,
          photoBytes: photoBytes,
          photoMime: photoMime,
          photoId: photoId,
        );

        _selectedVehicleId = id;
      });

  Future<bool> updateVehicle(
    String vehicleId,
    Map<String, dynamic> patch,
  ) =>
      _runMutation(
        () => _service.updateVehicle(_uid!, vehicleId, patch),
      );

  Future<bool> deleteVehicle(VehicleModel vehicle) =>
      _runMutation(() async {
        await _service.deleteVehicle(
          _uid!,
          vehicle.id,
          photoPath: vehicle.photoPath,
        );

        if (_selectedVehicleId == vehicle.id) {
          _selectedVehicleId = null;
        }
      });

  Future<bool> updateMileage(
    String vehicleId,
    int newOdometerKm,
  ) =>
      _runMutation(
        () => _service.updateMileage(
          _uid!,
          vehicleId,
          newOdometerKm,
        ),
      );

  Future<bool> addMaintenance(
    MaintenanceRecordModel record, {
    Uint8List? invoiceBytes,
    String? invoiceMime,
    String? invoiceId,
  }) =>
      _runMutation(
        () => _service.addMaintenance(
          _uid!,
          record,
          invoiceBytes: invoiceBytes,
          invoiceMime: invoiceMime,
          invoiceId: invoiceId,
        ),
      );

  Future<bool> updateMaintenance(
    String recordId,
    Map<String, dynamic> patch,
  ) =>
      _runMutation(
        () => _service.updateMaintenance(_uid!, recordId, patch),
      );

  Future<bool> deleteMaintenance(String recordId) =>
      _runMutation(
        () => _service.deleteMaintenance(_uid!, recordId),
      );

  Future<bool> addFuel(FuelRecordModel record) =>
      _runMutation(
        () => _service.addFuel(_uid!, record),
      );

  Future<bool> updateFuel(
    String recordId,
    Map<String, dynamic> patch,
  ) =>
      _runMutation(
        () => _service.updateFuel(_uid!, recordId, patch),
      );

  Future<bool> deleteFuel(String recordId) =>
      _runMutation(
        () => _service.deleteFuel(_uid!, recordId),
      );

  Future<void> _cancelSubscriptions() async {
    final vehiclesSub = _vehiclesSub;
    final maintenanceSub = _maintenanceSub;
    final fuelSub = _fuelSub;

    _vehiclesSub = null;
    _maintenanceSub = null;
    _fuelSub = null;

    await Future.wait<void>([
      if (vehiclesSub != null) vehiclesSub.cancel(),
      if (maintenanceSub != null) maintenanceSub.cancel(),
      if (fuelSub != null) fuelSub.cancel(),
    ]);
  }

  @override
  void dispose() {
    _disposed = true;
    _bindingVersion++;

    unawaited(_cancelSubscriptions());

    super.dispose();
  }
}