
import 'package:flutter_test/flutter_test.dart';
import 'package:car_care/ai/maintenance_reminder_service.dart';

void main() {
  final service = MaintenanceReminderService();

  group('Maintenance Reminder Tests', () {
    test('Create reminder correctly', () {
      final reminder = service.createReminder(
        title: 'Oil Change',
        description: 'Change engine oil',
        reminderDate: DateTime(2026, 12, 25),
        targetOdometer: 15000,
      );

      expect(reminder.title, 'Oil Change');
      expect(reminder.targetOdometer, 15000);
    });

    test('Detect due reminder', () {
      final reminder = service.createReminder(
        title: 'Oil Change',
        description: 'Change engine oil',
        reminderDate: DateTime(2026, 12, 17),
      );

      expect(reminder.isDue, true);
    });

    test('Return only due reminders', () {
      final reminders = [
        service.createReminder(
          title: 'Due Service',
          description: 'Service is due',
          reminderDate: DateTime(2026, 12, 17),
        ),
        service.createReminder(
          title: 'Future Service',
          description: 'Service is not due',
          reminderDate: DateTime(2027, 1, 15),
        ),
      ];

      final dueReminders = service.getDueReminders(reminders);

      expect(dueReminders.length, 1);
      expect(dueReminders.first.title, 'Due Service');
    });

    test('Convert reminder to map', () {
      final reminder = service.createReminder(
        title: 'Tire Check',
        description: 'Check tires',
        reminderDate: DateTime(2026, 12, 25),
      );

      final data = reminder.toMap();

      expect(data['title'], 'Tire Check');
      expect(data['body'], 'Check tires');
    });
  });
}
