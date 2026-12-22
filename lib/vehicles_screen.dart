import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/member2_models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/member2_provider.dart';
import 'vehicle_details_screen.dart';

class VehiclesScreen extends StatelessWidget {
  const VehiclesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<Member2Provider>();
    final uid = context.watch<AuthProvider>().user?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vehicles'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: provider.busy || uid == null
            ? null
            : () => _openVehicleDialog(context, uid: uid),
        child: const Icon(Icons.add),
      ),
      body: Builder(
        builder: (context) {
          if (uid == null) {
            return const Center(
              child: Text('Sign in required.'),
            );
          }

          if (provider.loading && provider.vehicles.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (provider.vehicles.isEmpty) {
            return const Center(
              child: Text('No vehicles yet.'),
            );
          }

          final selectedId = provider.selectedVehicle?.id;

          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: provider.vehicles.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final v = provider.vehicles[index];
              final isSelected = v.id == selectedId;

              return Card(
                child: ListTile(
                  selected: isSelected,
                  onTap: () {
                    provider.selectVehicle(v.id);

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            VehicleDetailsScreen(vehicleId: v.id),
                      ),
                    );
                  },
                  title: Text(
                    '${v.brand} ${v.model} (${v.year})',
                  ),
                  subtitle: Text(
                    'Odometer: ${v.odometerKm} km'
                    '${v.photoPath != null && v.photoPath!.isNotEmpty ? ' • Photo attached' : ''}',
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) async {
                      if (value == 'details') {
                        provider.selectVehicle(v.id);

                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                VehicleDetailsScreen(vehicleId: v.id),
                          ),
                        );
                      } else if (value == 'edit') {
                        await _openVehicleDialog(
                          context,
                          uid: uid,
                          existing: v,
                        );
                      } else if (value == 'odometer') {
                        await _openOdometerDialog(
                          context,
                          vehicle: v,
                        );
                      } else if (value == 'delete') {
                        final ok = await context
                            .read<Member2Provider>()
                            .deleteVehicle(v);

                        if (!context.mounted) return;

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? 'Vehicle deleted.'
                                  : 'Failed to delete vehicle.',
                            ),
                          ),
                        );
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'details',
                        child: Text('Details'),
                      ),
                      PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit'),
                      ),
                      PopupMenuItem(
                        value: 'odometer',
                        child: Text('Update odometer'),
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
          );
        },
      ),
    );
  }

  Future<void> _openVehicleDialog(
    BuildContext context, {
    required String uid,
    VehicleModel? existing,
  }) async {
    final brandCtrl = TextEditingController(
      text: existing?.brand ?? '',
    );

    final modelCtrl = TextEditingController(
      text: existing?.model ?? '',
    );

    final yearCtrl = TextEditingController(
      text: existing != null ? existing.year.toString() : '',
    );

    final odoCtrl = TextEditingController(
      text: existing != null
          ? existing.odometerKm.toString()
          : '0',
    );

    Uint8List? pickedBytes;
    String? pickedMime;
    String? pickedName;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? 'Add Vehicle' : 'Edit Vehicle',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: brandCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Brand',
                  ),
                ),
                TextField(
                  controller: modelCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Model',
                  ),
                ),
                TextField(
                  controller: yearCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Year',
                  ),
                ),
                TextField(
                  controller: odoCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Odometer (km)',
                  ),
                ),

                if (existing == null) ...[
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          pickedName ?? 'No photo selected',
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

                          if (!ctx.mounted) return;

                          setDialogState(() {
                            pickedBytes = bytes;
                            pickedName = file.name;
                            pickedMime = _guessMime(file.name);
                          });
                        },
                        icon: const Icon(
                          Icons.photo_library_outlined,
                        ),
                        label: const Text('Photo'),
                      ),
                    ],
                  ),
                ],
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

    final brand = brandCtrl.text.trim();
    final model = modelCtrl.text.trim();

    final year = int.tryParse(yearCtrl.text.trim());
    final odo = int.tryParse(odoCtrl.text.trim());

    final maxYear = DateTime.now().year + 1;

    // Brand and model validation.
    if (brand.isEmpty || model.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Brand and model are required.'),
        ),
      );

      return;
    }

    // Vehicle year validation.
    if (year == null || year < 1886 || year > maxYear) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Enter a valid year between 1886 and $maxYear.',
          ),
        ),
      );

      return;
    }

    // Odometer validation.
    if (odo == null || odo < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enter a valid non-negative odometer.',
          ),
        ),
      );

      return;
    }

    final member2 = context.read<Member2Provider>();
    final bool ok;

    if (existing == null) {
      ok = await member2.addVehicle(
        VehicleModel(
          id: '',
          ownerUid: uid,
          brand: brand,
          model: model,
          year: year,
          odometerKm: odo,
        ),
        photoBytes: pickedBytes,
        photoMime: pickedMime,
        photoId: pickedName != null
            ? DateTime.now().millisecondsSinceEpoch.toString()
            : null,
      );
    } else {
      ok = await member2.updateVehicle(
        existing.id,
        {
          'brand': brand,
          'model': model,
          'year': year,
          'odometerKm': odo,
        },
      );
    }

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Vehicle saved.'
              : (member2.error ?? 'Save failed.'),
        ),
      ),
    );
  }

  Future<void> _openOdometerDialog(
    BuildContext context, {
    required VehicleModel vehicle,
  }) async {
    final ctrl = TextEditingController(
      text: vehicle.odometerKm.toString(),
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Odometer'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'New odometer (km)',
          ),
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
        const SnackBar(
          content: Text(
            'Enter a valid non-negative number.',
          ),
        ),
      );

      return;
    }

    final ok = await context
        .read<Member2Provider>()
        .updateMileage(vehicle.id, value);

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Odometer updated.'
              : 'Failed to update odometer.',
        ),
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