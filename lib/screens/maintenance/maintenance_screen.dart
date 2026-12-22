import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/member2_models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/member2_provider.dart';

class MaintenanceScreen extends StatefulWidget {
  const MaintenanceScreen({super.key});

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen> {
  bool _showAllVehicles = false;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<Member2Provider>();
    final uid = context.watch<AuthProvider>().user?.uid;

    final selectedVehicle = provider.selectedVehicle;
    final records = _showAllVehicles || selectedVehicle == null
        ? (List<MaintenanceRecordModel>.from(provider.maintenance)
          ..sort((a, b) => b.date.compareTo(a.date)))
        : provider.selectedVehicleMaintenance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Maintenance'),
        actions: [
          if (provider.vehicles.length > 1)
            TextButton(
              onPressed: () =>
                  setState(() => _showAllVehicles = !_showAllVehicles),
              child: Text(_showAllVehicles ? 'Selected Car' : 'All Cars'),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: provider.busy || uid == null || provider.vehicles.isEmpty
            ? null
            : () => _openMaintenanceDialog(
                  context,
                  uid: uid,
                  vehicles: provider.vehicles,
                  defaultVehicleId:
                      selectedVehicle?.id ?? provider.vehicles.first.id,
                ),
        child: const Icon(Icons.add),
      ),
      body: Builder(
        builder: (context) {
          if (uid == null) {
            return const Center(child: Text('Sign in required.'));
          }
          if (provider.loading && provider.maintenance.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.vehicles.isEmpty) {
            return const Center(child: Text('Add a vehicle first.'));
          }
          if (records.isEmpty) {
            return const Center(child: Text('No maintenance records yet.'));
          }

          final vehicleMap = {
            for (final v in provider.vehicles) v.id: v,
          };

          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: records.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final r = records[index];
              final v = vehicleMap[r.vehicleId];
              final carLabel =
                  v == null ? r.vehicleId : '${v.brand} ${v.model}';
              final dateStr =
                  '${r.date.year}-${r.date.month.toString().padLeft(2, '0')}-${r.date.day.toString().padLeft(2, '0')}';

              return Card(
                child: ListTile(
                  title:
                      Text('${r.serviceType} — ${r.cost.toStringAsFixed(0)}'),
                  subtitle: Text(
                    '$carLabel • ${r.odometerKm} km • $dateStr'
                    '${r.nextServiceKm != null ? ' • Next: ${r.nextServiceKm} km' : ''}'
                    '${r.invoicePhotoPath != null && r.invoicePhotoPath!.isNotEmpty ? ' • Invoice attached' : ''}',
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) async {
                      if (value == 'edit') {
                        await _openMaintenanceDialog(
                          context,
                          uid: uid,
                          vehicles: provider.vehicles,
                          defaultVehicleId: r.vehicleId,
                          existing: r,
                        );
                      } else if (value == 'delete') {
                        final ok = await context
                            .read<Member2Provider>()
                            .deleteMaintenance(r.id);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? 'Maintenance deleted.'
                                  : 'Failed to delete maintenance.',
                            ),
                          ),
                        );
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _openMaintenanceDialog(
    BuildContext context, {
    required String uid,
    required List<VehicleModel> vehicles,
    required String defaultVehicleId,
    MaintenanceRecordModel? existing,
  }) async {
    var selectedVehicleId = existing?.vehicleId ?? defaultVehicleId;
    var selectedDate = existing?.date ?? DateTime.now();

    final typeCtrl = TextEditingController(text: existing?.serviceType ?? '');
    final costCtrl = TextEditingController(
      text: existing != null ? existing.cost.toString() : '',
    );
    final odoCtrl = TextEditingController(
      text: existing != null
          ? existing.odometerKm.toString()
          : (vehicles
                  .where((v) => v.id == selectedVehicleId)
                  .firstOrNull
                  ?.odometerKm
                  .toString() ??
              '0'),
    );
    final nextKmCtrl = TextEditingController(
      text: existing?.nextServiceKm?.toString() ?? '',
    );

    Uint8List? invoiceBytes;
    String? invoiceMime;
    String? invoiceName;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? 'Add Maintenance' : 'Edit Maintenance',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedVehicleId,
                  decoration: const InputDecoration(labelText: 'Vehicle'),
                  items: vehicles
                      .map(
                        (v) => DropdownMenuItem(
                          value: v.id,
                          child: Text('${v.brand} ${v.model}'),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setDialogState(() => selectedVehicleId = val);
                    }
                  },
                ),
                TextField(
                  controller: typeCtrl,
                  decoration: const InputDecoration(labelText: 'Service Type'),
                ),
                TextField(
                  controller: costCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Cost'),
                ),
                TextField(
                  controller: odoCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Odometer (km)'),
                ),
                TextField(
                  controller: nextKmCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Next Service (km, optional)',
                  ),
                ),
                if (existing == null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          invoiceName ?? 'No invoice photo',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final file = await ImagePicker().pickImage(
                            source: ImageSource.gallery,
                            maxWidth: 1600,
                            imageQuality: 85,
                          );
                          if (file == null) return;
                          final bytes = await file.readAsBytes();
                          setDialogState(() {
                            invoiceBytes = bytes;
                            invoiceName = file.name;
                            invoiceMime = _guessMime(file.name);
                          });
                        },
                        icon: const Icon(Icons.receipt_long_outlined),
                        label: const Text('Invoice'),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Date: ${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}',
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: selectedDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setDialogState(() => selectedDate = picked);
                        }
                      },
                      child: const Text('Pick'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved != true || !context.mounted) return;

    final serviceType = typeCtrl.text.trim();
    final cost = double.tryParse(costCtrl.text.trim()) ?? -1;
    final odo = int.tryParse(odoCtrl.text.trim()) ?? -1;
    final nextKmRaw = nextKmCtrl.text.trim();
    final nextKm = nextKmRaw.isEmpty ? null : int.tryParse(nextKmRaw);

    if (serviceType.isEmpty || cost < 0 || odo < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter valid service type, cost, and odometer.'),
        ),
      );
      return;
    }
    if (nextKmRaw.isNotEmpty && (nextKm == null || nextKm < 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid next service km.')),
      );
      return;
    }

    final member2 = context.read<Member2Provider>();
    final bool ok;
    if (existing == null) {
      ok = await member2.addMaintenance(
        MaintenanceRecordModel(
          id: '',
          ownerUid: uid,
          vehicleId: selectedVehicleId,
          serviceType: serviceType,
          cost: cost,
          odometerKm: odo,
          nextServiceKm: nextKm,
          date: selectedDate,
        ),
        invoiceBytes: invoiceBytes,
        invoiceMime: invoiceMime,
        invoiceId: invoiceName != null
            ? DateTime.now().millisecondsSinceEpoch.toString()
            : null,
      );
    } else {
      ok = await member2.updateMaintenance(existing.id, {
        'vehicleId': selectedVehicleId,
        'serviceType': serviceType,
        'cost': cost,
        'odometerKm': odo,
        'nextServiceKm': nextKm,
        'date': Timestamp.fromDate(selectedDate),
      });
    }

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Maintenance saved.' : (member2.error ?? 'Save failed.')),
      ),
    );
  }

  static String _guessMime(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}