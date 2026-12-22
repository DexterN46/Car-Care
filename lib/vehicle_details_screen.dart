import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/member2_models.dart';
import '../../providers/member2_provider.dart';
import '../expenses/expenses_stats_screen.dart';
import '../fuel/fuel_screen.dart';
import '../maintenance/maintenance_screen.dart';

class VehicleDetailsScreen extends StatelessWidget {
  final String vehicleId;

  const VehicleDetailsScreen({super.key, required this.vehicleId});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<Member2Provider>();
    VehicleModel? vehicle;
    for (final v in provider.vehicles) {
      if (v.id == vehicleId) {
        vehicle = v;
        break;
      }
    }

    if (vehicle == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Vehicle Details')),
        body: const Center(child: Text('Vehicle not found.')),
      );
    }

    final car = vehicle;
    final maintCount =
        provider.maintenance.where((m) => m.vehicleId == car.id).length;
    final fuelCount = provider.fuel.where((f) => f.vehicleId == car.id).length;
    final consumption = provider.selectedVehicle?.id == car.id
        ? provider.selectedVehicleConsumptionLPer100Km
        : calculateFuelConsumptionLPer100Km(
            provider.fuel.where((f) => f.vehicleId == car.id).toList(),
          );

    return Scaffold(
      appBar: AppBar(
        title: Text('${car.brand} ${car.model}'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${car.brand} ${car.model} (${car.year})',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text('Odometer: ${car.odometerKm} km'),
                  Text(
                    'Photo: ${car.photoPath == null || car.photoPath!.isEmpty ? 'None' : car.photoPath}',
                  ),
                  Text(
                    'Estimated consumption: ${consumption == null ? 'N/A' : '${consumption.toStringAsFixed(1)} L/100km'}',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              title: const Text('Maintenance records'),
              trailing: Text('$maintCount'),
              onTap: () {
                provider.selectVehicle(car.id);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MaintenanceScreen()),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              title: const Text('Fuel records'),
              trailing: Text('$fuelCount'),
              onTap: () {
                provider.selectVehicle(car.id);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FuelScreen()),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              title: const Text('Expenses & Stats'),
              onTap: () {
                provider.selectVehicle(car.id);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ExpensesStatsScreen()),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: provider.busy
                ? null
                : () => _openOdometerDialog(context, car),
            icon: const Icon(Icons.speed),
            label: const Text('Update odometer'),
          ),
        ],
      ),
    );
  }

  Future<void> _openOdometerDialog(
    BuildContext context,
    VehicleModel vehicle,
  ) async {
    final ctrl = TextEditingController(text: vehicle.odometerKm.toString());
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Odometer'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'New odometer (km)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Update'),
          ),
        ],
      ),
    );

    if (saved != true || !context.mounted) return;
    final value = int.tryParse(ctrl.text.trim());
    if (value == null || value < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid non-negative number.')),
      );
      return;
    }

    final ok =
        await context.read<Member2Provider>().updateMileage(vehicle.id, value);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Odometer updated.' : 'Failed to update odometer.'),
      ),
    );
  }
}