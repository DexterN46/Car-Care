
class MaintenanceReminder {
  final String title;
  final String description;
  final DateTime reminderDate;
  final int? targetOdometer;

  const MaintenanceReminder({
    required this.title,
    required this.description,
    required this.reminderDate,
    this.targetOdometer,
  });

  bool get isDue {
    return !reminderDate.isAfter(DateTime.now());
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'reminderDate': reminderDate.toIso8601String(),
      'targetOdometer': targetOdometer,
    };
  }
}

class MaintenanceReminderService {
  MaintenanceReminder createReminder({
    required String title,
    required String description,
    required DateTime reminderDate,
    int? targetOdometer,
  }) {
    return MaintenanceReminder(
      title: title,
      description: description,
      reminderDate: reminderDate,
      targetOdometer: targetOdometer,
    );
  }

  List<MaintenanceReminder> getDueReminders(
    List<MaintenanceReminder> reminders,
  ) {
    return reminders.where((reminder) => reminder.isDue).toList();
  }
}
