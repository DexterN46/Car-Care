
class MaintenancePredictionService {
  int calculateRemainingDistance({
    required int currentOdometer,
    required int lastServiceOdometer,
    required int maintenanceInterval,
  }) {
    final int nextServiceOdometer =
        lastServiceOdometer + maintenanceInterval;

    final int remainingDistance =
        nextServiceOdometer - currentOdometer;

    return remainingDistance > 0 ? remainingDistance : 0;
  }

  bool isMaintenanceDue({
    required int currentOdometer,
    required int lastServiceOdometer,
    required int maintenanceInterval,
  }) {
    final int nextServiceOdometer =
        lastServiceOdometer + maintenanceInterval;

    return currentOdometer >= nextServiceOdometer;
  }

  DateTime? predictNextMaintenanceDate({
    required int currentOdometer,
    required int lastServiceOdometer,
    required int maintenanceInterval,
    required double averageDailyDistance,
  }) {
    if (averageDailyDistance <= 0) {
      return null;
    }

    final int remainingDistance = calculateRemainingDistance(
      currentOdometer: currentOdometer,
      lastServiceOdometer: lastServiceOdometer,
      maintenanceInterval: maintenanceInterval,
    );

    final int remainingDays =
        (remainingDistance / averageDailyDistance).ceil();

    return DateTime.now().add(Duration(days: remainingDays));
  }
}
