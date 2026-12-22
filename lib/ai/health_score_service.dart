
class HealthScoreService {
  int calculateHealthScore({
    required int completedServices,
    required int overdueServices,
    required int totalServices,
  }) {
    if (totalServices < 0 ||
        completedServices < 0 ||
        overdueServices < 0 ||
        completedServices > totalServices ||
        overdueServices > totalServices ||
        completedServices + overdueServices > totalServices) {
      throw ArgumentError('Invalid service counts');
    }

    if (totalServices == 0) {
      return 100;
    }

    final double completionRatio = completedServices / totalServices;

    final int score = (completionRatio * 100).round();

    return score.clamp(0, 100);
  }

  String getHealthStatus(int score) {
    if (score >= 80) {
      return 'Excellent';
    } else if (score >= 60) {
      return 'Good';
    } else if (score >= 40) {
      return 'Fair';
    } else {
      return 'Needs Attention';
    }
  }
}
