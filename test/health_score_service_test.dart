
import 'package:flutter_test/flutter_test.dart';
import 'package:car_care/ai/health_score_service.dart';

void main() {
  final service = HealthScoreService();

  group('Health Score Tests', () {
    test('Calculate health score correctly', () {
      final score = service.calculateHealthScore(
        completedServices: 8,
        overdueServices: 2,
        totalServices: 10,
      );

      expect(score, 80);
    });

    test('Return 100 when all services are completed', () {
      final score = service.calculateHealthScore(
        completedServices: 10,
        overdueServices: 0,
        totalServices: 10,
      );

      expect(score, 100);
    });

    test('Return 0 when no services are completed', () {
      final score = service.calculateHealthScore(
        completedServices: 0,
        overdueServices: 10,
        totalServices: 10,
      );

      expect(score, 0);
    });

    test('Return 100 when there are no services', () {
      final score = service.calculateHealthScore(
        completedServices: 0,
        overdueServices: 0,
        totalServices: 0,
      );

      expect(score, 100);
    });

    test('Reject invalid service counts', () {
      expect(
        () => service.calculateHealthScore(
          completedServices: 8,
          overdueServices: 3,
          totalServices: 10,
        ),
        throwsArgumentError,
      );
    });

    test('Return excellent status', () {
      expect(service.getHealthStatus(90), 'Excellent');
    });

    test('Return good status', () {
      expect(service.getHealthStatus(70), 'Good');
    });

    test('Return fair status', () {
      expect(service.getHealthStatus(50), 'Fair');
    });

    test('Return needs attention status', () {
      expect(service.getHealthStatus(20), 'Needs Attention');
    });
  });
}
