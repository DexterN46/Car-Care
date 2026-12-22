
import '../models/member2_models.dart';

class MaintenancePredictionService {
  void _validateOdometer(int value, String fieldName) {
    if (value < 0) {
      throw ArgumentError.value(
        value,
        fieldName,
        'Odometer cannot be negative.',
      );
    }
  }

  void _validateMaintenanceInterval(int interval) {
    if (interval <= 0) {
      throw ArgumentError.value(
        interval,
        'maintenanceInterval',
        'Maintenance interval must be greater than zero.',
      );
    }
  }

  int calculateRemainingDistance({
    required int currentOdometer,
    required int lastServiceOdometer,
    required int maintenanceInterval,
  }) {
    _validateOdometer(currentOdometer, 'currentOdometer');
    _validateOdometer(lastServiceOdometer, 'lastServiceOdometer');
    _validateMaintenanceInterval(maintenanceInterval);

    final nextServiceOdometer =
        lastServiceOdometer + maintenanceInterval;

    final remainingDistance = nextServiceOdometer - currentOdometer;

    return remainingDistance > 0 ? remainingDistance : 0;
  }

  int calculateDistanceToNextService({
    required int currentOdometer,
    required int nextServiceOdometer,
  }) {
    _validateOdometer(currentOdometer, 'currentOdometer');
    _validateOdometer(nextServiceOdometer, 'nextServiceOdometer');

    final remaining = nextServiceOdometer - currentOdometer;

    return remaining > 0 ? remaining : 0;
  }

  bool isMaintenanceDue({
    required int currentOdometer,
    required int lastServiceOdometer,
    required int maintenanceInterval,
  }) {
    _validateOdometer(currentOdometer, 'currentOdometer');
    _validateOdometer(lastServiceOdometer, 'lastServiceOdometer');
    _validateMaintenanceInterval(maintenanceInterval);

    final nextServiceOdometer =
        lastServiceOdometer + maintenanceInterval;

    return currentOdometer >= nextServiceOdometer;
  }

  double? calculateAverageDailyDistance(
    List<FuelRecordModel> fuelRecords,
  ) {
    final validRecords = fuelRecords
        .where((record) =>
            record.odometerKm >= 0 &&
            record.date.millisecondsSinceEpoch > 0)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    if (validRecords.length < 2) {
      return null;
    }

    final firstRecord = validRecords.first;
    final lastRecord = validRecords.last;

    final elapsedDays = lastRecord.date
        .difference(firstRecord.date)
        .inHours / 24;

    final distance = lastRecord.odometerKm -
        firstRecord.odometerKm;

    if (elapsedDays <= 0 || distance <= 0) {
      return null;
    }

    final average = distance / elapsedDays;

    if (!average.isFinite || average <= 0) {
      return null;
    }

    return average;
  }

  DateTime? predictNextMaintenanceDate({
    required int currentOdometer,
    required int lastServiceOdometer,
    required int maintenanceInterval,
    required double averageDailyDistance,
  }) {
    _validateOdometer(currentOdometer, 'currentOdometer');
    _validateOdometer(lastServiceOdometer, 'lastServiceOdometer');
    _validateMaintenanceInterval(maintenanceInterval);

    if (!averageDailyDistance.isFinite || averageDailyDistance <= 0) {
      return null;
    }

    final remainingDistance = calculateRemainingDistance(
      currentOdometer: currentOdometer,
      lastServiceOdometer: lastServiceOdometer,
      maintenanceInterval: maintenanceInterval,
    );

    final remainingDays =
        (remainingDistance / averageDailyDistance).ceil();

    return DateTime.now().add(Duration(days: remainingDays));
  }
}
