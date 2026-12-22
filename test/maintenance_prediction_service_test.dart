

import 'package:flutter_test/flutter_test.dart';
import 'package:car_care/ai/maintenance_prediction_service.dart';

void main() {
  final service = MaintenancePredictionService();

  group('Maintenance Prediction Tests', () {
    test('Calculate remaining distance correctly', () {
      final result = service.calculateRemainingDistance(
        currentOdometer: 13000,
        lastServiceOdometer: 10000,
        maintenanceInterval: 5000,
      );

      expect(result, 2000);
    });

    test('Return zero when maintenance is already due', () {
      final result = service.calculateRemainingDistance(
        currentOdometer: 16000,
        lastServiceOdometer: 10000,
        maintenanceInterval: 5000,
      );

      expect(result, 0);
    });

    test('Detect when maintenance is due', () {
      final result = service.isMaintenanceDue(
        currentOdometer: 15000,
        lastServiceOdometer: 10000,
        maintenanceInterval: 5000,
      );

      expect(result, true);
    });

    test('Detect when maintenance is not due', () {
      final result = service.isMaintenanceDue(
        currentOdometer: 13000,
        lastServiceOdometer: 10000,
        maintenanceInterval: 5000,
      );

      expect(result, false);
    });

    test('Calculate predicted maintenance date', () {
      final result = service.predictNextMaintenanceDate(
        currentOdometer: 13000,
        lastServiceOdometer: 10000,
        maintenanceInterval: 5000,
        averageDailyDistance: 50,
      );

      expect(result, isNotNull);

      expect(
        result!.difference(DateTime.now()).inDays,
        inInclusiveRange(39, 40),
      );
    });

    test('Return null when average daily distance is zero', () {
      final result = service.predictNextMaintenanceDate(
        currentOdometer: 13000,
        lastServiceOdometer: 10000,
        maintenanceInterval: 5000,
        averageDailyDistance: 0,
      );

      expect(result, isNull);
    });

    test('Reject negative current odometer', () {
      expect(
        () => service.calculateRemainingDistance(
          currentOdometer: -100,
          lastServiceOdometer: 10000,
          maintenanceInterval: 5000,
        ),
        throwsArgumentError,
      );
    });

    test('Reject invalid maintenance interval', () {
      expect(
        () => service.isMaintenanceDue(
          currentOdometer: 13000,
          lastServiceOdometer: 10000,
          maintenanceInterval: 0,
        ),
        throwsArgumentError,
      );
    });
  });
}
