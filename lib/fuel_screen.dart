import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/member2_models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/member2_provider.dart';

class FuelScreen extends StatefulWidget {
  const FuelScreen({super.key});

  @override
  State<FuelScreen> createState() => _FuelScreenState();
}

class _FuelScreenState extends State<FuelScreen> {
  bool _showAllVehicles = false;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<Member2Provider>();
    final uid = context.watch<AuthProvider>().user?.uid;

    final selectedVehicle = provider.selectedVehicle;
    final records = _showAllVehicles || selectedVehicle == null
        ? (List<FuelRecordModel>.from(provider.fuel)
          ..sort((a, b) => b.date.compareTo(a.date)))
        : provider.selectedVehicleFuel;

    final consumption = provider.selectedVehicleConsumptionLPer100Km;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fuel'),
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
            : () => _openFuelDialog(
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
          if (provider.loading && provider.fuel.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.vehicles.isEmpty) {
            return const Center(child: Text('Add a vehicle first.'));
          }

          final vehicleMap = {
            for (final v in provider.vehicles) v.id: v,
          };

          return Column(
            children: [
              if (!_showAllVehicles && consumption != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                  child: Card(
                    child: ListTile(
                      title: const Text('Estimated Consumption'),
                      trailing: Text(
                        '${consumption.toStringAsFixed(1)} L/100km',
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: records.isEmpty
                    ? const Center(child: Text('No fuel records yet.'))
                    : ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: records.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final r = records[index];
                          final v = vehicleMap[r.vehicleId];
                          final carLabel = v == null
                              ? r.vehicleId
                              : '${v.brand} ${v.model}';
                          final dateStr =
                              '${r.date.year}-${r.date.month.toString().padLeft(2, '0')}-${r.date.day.toString().padLeft(2, '0')}';

                          return Card(
                            child: ListTile(
                              title: Text(
                                '${r.liters.toStringAsFixed(1)} L — ${r.totalCost.toStringAsFixed(0)}',
                              ),
                              subtitle: Text(
                                '$carLabel • ${r.odometerKm} km • $dateStr'
                                '${r.fullTank ? ' • Full tank' : ''}',
                              ),
                              trailing: PopupMenuButton<String>(
                                onSelected: (value) async {
                                  if (value == 'edit') {
                                    await _openFuelDialog(
                                      context,
                                      uid: uid,
                                      vehicles: provider.vehicles,
                                      defaultVehicleId: r.vehicleId,
                                      existing: r,
                                    );
                                  } else if (value == 'delete') {
                                    final ok = await context
                                        .read<Member2Provider>()
                                        .deleteFuel(r.id);
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          ok
                                              ? 'Fuel record deleted.'
                                              : 'Failed to delete fuel record.',
                                        ),
                                      ),
                                    );
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Edit'),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Delete'),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openFuelDialog(
    BuildContext context, {
    required String uid,
    required List<VehicleModel> vehicles,
    required String defaultVehicleId,
    FuelRecordModel? existing,
  }) async {
    var selectedVehicleId = existing?.vehicleId ?? defaultVehicleId;
    var selectedDate = existing?.date ?? DateTime.now();
    var fullTank = existing?.fullTank ?? true;

    final litersCtrl = TextEditingController(
      text: existing != null ? existing.liters.toString() : '',
    );
    final costCtrl = TextEditingController(
      text: existing != null ? existing.totalCost.toString() : '',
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

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Fuel' : 'Edit Fuel'),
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
                  controller: litersCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Liters'),
                ),
                TextField(
                  controller: costCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Total Cost'),
                ),
                TextField(
                  controller: odoCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Odometer (km)'),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Full tank'),
                  value: fullTank,
                  onChanged: (val) {
                    if (val != null) {
                      setDialogState(() => fullTank = val);
                    }
                  },
                ),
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

    final liters = double.tryParse(litersCtrl.text.trim()) ?? 0;
    final totalCost = double.tryParse(costCtrl.text.trim()) ?? -1;
    final odo = int.tryParse(odoCtrl.text.trim()) ?? -1;
    if (liters <= 0 || totalCost < 0 || odo < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter valid liters (> 0), cost, and odometer.'),
        ),
      );
      return;
    }

    final member2 = context.read<Member2Provider>();
    final bool ok;
    if (existing == null) {
      ok = await member2.addFuel(
        FuelRecordModel(
          id: '',
          ownerUid: uid,
          vehicleId: selectedVehicleId,
          liters: liters,
          totalCost: totalCost,
          odometerKm: odo,
          fullTank: fullTank,
          date: selectedDate,
        ),
      );
    } else {
      ok = await member2.updateFuel(existing.id, {
        'vehicleId': selectedVehicleId,
        'liters': liters,
        'totalCost': totalCost,
        'odometerKm': odo,
        'fullTank': fullTank,
        'date': Timestamp.fromDate(selectedDate),
      });
    }

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Fuel record saved.' : (member2.error ?? 'Save failed.')),
      ),
    );
  }
}
