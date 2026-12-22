
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../ai/maintenance_reminder_service.dart';
import '../../models/member2_models.dart';
import '../../providers/member2_provider.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  final MaintenanceReminderService _service =
      MaintenanceReminderService();

  Future<void> _openEditor({
    MaintenanceReminder? reminder,
  }) async {
    final provider = context.read<Member2Provider>();
    final vehicles = provider.vehicles;

    if (vehicles.isEmpty) {
      _showMessage('Please add a vehicle before creating a reminder.');
      return;
    }

    final result = await showDialog<MaintenanceReminder>(
      context: context,
      builder: (_) => _ReminderDialog(
        vehicles: vehicles,
        reminder: reminder,
      ),
    );

    if (result == null || !mounted) return;

    try {
      if (reminder == null) {
        await _service.saveReminder(
          vehicleId: result.vehicleId,
          reminder: result,
        );
        _showMessage('Reminder created successfully.');
      } else {
        await _service.updateReminder(
          reminderId: reminder.id,
          vehicleId: result.vehicleId,
          reminder: result,
        );
        _showMessage('Reminder updated successfully.');
      }
    } catch (e) {
      _showMessage('Could not save reminder: $e');
    }
  }

  Future<void> _deleteReminder(
    MaintenanceReminder reminder,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete reminder'),
        content: const Text(
          'Are you sure you want to delete this reminder?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _service.deleteReminder(reminder.id);
      _showMessage('Reminder deleted.');
    } catch (e) {
      _showMessage('Could not delete reminder: $e');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String _vehicleName(
    MaintenanceReminder reminder,
    List<VehicleModel> vehicles,
  ) {
    for (final vehicle in vehicles) {
      if (vehicle.id == reminder.vehicleId) {
        return '${vehicle.brand} ${vehicle.model}';
      }
    }

    return 'Vehicle';
  }

  bool _isMileageDue(
    MaintenanceReminder reminder,
    List<VehicleModel> vehicles,
  ) {
    for (final vehicle in vehicles) {
      if (vehicle.id == reminder.vehicleId) {
        return reminder.isDueByMileage(vehicle.odometerKm);
      }
    }

    return false;
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;

    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/$year  $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<Member2Provider>();
    final vehicles = provider.vehicles;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Maintenance Reminders'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add_alert),
        label: const Text('Add Reminder'),
      ),
      body: StreamBuilder<List<MaintenanceReminder>>(
        stream: _service.watchReminders(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Could not load reminders.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState ==
                  ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final reminders =
              snapshot.data ?? <MaintenanceReminder>[];

          if (reminders.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.notifications_none,
                      size: 64,
                      color: Theme.of(context)
                          .colorScheme
                          .primary,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No maintenance reminders yet',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Create a reminder to keep track of your next service.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: () => _openEditor(),
                      icon: const Icon(Icons.add),
                      label: const Text('Create reminder'),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              16,
              16,
              16,
              100,
            ),
            children: [
              Text(
                '${reminders.length} reminder(s)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              for (final reminder in reminders)
                _buildReminderCard(
                  reminder,
                  vehicles,
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildReminderCard(
    MaintenanceReminder reminder,
    List<VehicleModel> vehicles,
  ) {
    final mileageDue = _isMileageDue(reminder, vehicles);
    final dateDue = reminder.isDue;
    final isDue = reminder.status == 'pending' &&
        (dateDue || mileageDue);

    final colorScheme = Theme.of(context).colorScheme;

    String statusText;
    Color statusColor;

    if (reminder.status == 'sent') {
      statusText = 'Notification sent';
      statusColor = Colors.green;
    } else if (reminder.status == 'failed') {
      statusText = 'Delivery failed';
      statusColor = colorScheme.error;
    } else if (reminder.status == 'no_device') {
      statusText = 'No notification device';
      statusColor = Colors.orange;
    } else if (isDue) {
      statusText = 'Due now';
      statusColor = colorScheme.error;
    } else {
      statusText = 'Upcoming';
      statusColor = colorScheme.primary;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor:
                      colorScheme.primaryContainer,
                  child: Icon(
                    Icons.build_circle_outlined,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        reminder.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _vehicleName(reminder, vehicles),
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      _openEditor(reminder: reminder);
                    } else if (value == 'delete') {
                      _deleteReminder(reminder);
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit'),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete'),
                    ),
                  ],
                ),
              ],
            ),
            if (reminder.description.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(reminder.description),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.calendar_month, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _formatDate(reminder.reminderDate),
                  ),
                ),
              ],
            ),
            if (reminder.targetOdometer != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.speed, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'Target: ${reminder.targetOdometer} km',
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  isDue
                      ? Icons.warning_amber_rounded
                      : Icons.notifications_active_outlined,
                  size: 18,
                  color: statusColor,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    statusText,
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReminderDialog extends StatefulWidget {
  final List<VehicleModel> vehicles;
  final MaintenanceReminder? reminder;

  const _ReminderDialog({
    required this.vehicles,
    this.reminder,
  });

  @override
  State<_ReminderDialog> createState() =>
      _ReminderDialogState();
}

class _ReminderDialogState extends State<_ReminderDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _mileageController;

  late DateTime _reminderDate;
  late String _vehicleId;

  @override
  void initState() {
    super.initState();

    final reminder = widget.reminder;

    _titleController = TextEditingController(
      text: reminder?.title ?? '',
    );

    _descriptionController = TextEditingController(
      text: reminder?.description ?? '',
    );

    _mileageController = TextEditingController(
      text: reminder?.targetOdometer?.toString() ?? '',
    );

    _reminderDate = reminder?.reminderDate ??
        DateTime.now().add(const Duration(days: 7));

    final existingVehicle = widget.vehicles.any(
      (vehicle) => vehicle.id == reminder?.vehicleId,
    );

    _vehicleId = existingVehicle
        ? reminder!.vehicleId
        : widget.vehicles.first.id;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _mileageController.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _reminderDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (selectedDate == null || !mounted) return;

    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_reminderDate),
    );

    if (selectedTime == null || !mounted) return;

    setState(() {
      _reminderDate = DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day,
        selectedTime.hour,
        selectedTime.minute,
      );
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final mileageText = _mileageController.text.trim();
    final mileage = mileageText.isEmpty
        ? null
        : int.tryParse(mileageText);

    if (mileageText.isNotEmpty &&
        (mileage == null || mileage < 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid target odometer.'),
        ),
      );
      return;
    }

    Navigator.pop(
      context,
      MaintenanceReminder(
        vehicleId: _vehicleId,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        reminderDate: _reminderDate,
        targetOdometer: mileage,
      ),
    );
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/$year  $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.reminder == null
            ? 'Create maintenance reminder'
            : 'Edit maintenance reminder',
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _vehicleId,
                  decoration: const InputDecoration(
                    labelText: 'Vehicle',
                    border: OutlineInputBorder(),
                  ),
                  items: widget.vehicles.map((vehicle) {
                    return DropdownMenuItem<String>(
                      value: vehicle.id,
                      child: Text(
                        '${vehicle.brand} ${vehicle.model}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _vehicleId = value);
                    }
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _titleController,
                  maxLength: 80,
                  decoration: const InputDecoration(
                    labelText: 'Reminder title',
                    hintText: 'Example: Oil change',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter a reminder title.';
                    }

                    if (value.trim().length > 80) {
                      return 'Maximum 80 characters.';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _descriptionController,
                  maxLength: 240,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Optional details',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().length > 240) {
                      return 'Maximum 240 characters.';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _mileageController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Target odometer (optional)',
                    hintText: 'Example: 130000',
                    suffixText: 'km',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Reminder date and time',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _chooseDate,
                  icon: const Icon(Icons.calendar_month),
                  label: Text(_formatDate(_reminderDate)),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

