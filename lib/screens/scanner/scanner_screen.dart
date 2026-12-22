
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';

import '../../providers/auth_provider.dart';
import '../../models/member2_models.dart';
import '../../services/member2_services.dart';
import '../../ai/odometer_ocr_service.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final Member2Services _member2Services = Member2Services();
  final ImagePicker _imagePicker = ImagePicker();
  final TextEditingController _odometerController =
      TextEditingController();

  String? _selectedVehicleId;
  String? _imagePath;

  bool _isScanning = false;
  bool _isSaving = false;

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 90,
      );

      if (image == null) return;

      setState(() {
        _imagePath = image.path;
        _odometerController.clear();
        _isScanning = true;
      });

      final OdometerOcrService ocrService =
          OdometerOcrService();

      try {
        final String? result =
            await ocrService.readOdometer(image.path);

        if (!mounted) return;

        setState(() {
          _odometerController.text = result ?? '';
          _isScanning = false;
        });

        if (result == null) {
          _showMessage(
            'Could not recognize the odometer. Enter the reading manually.',
          );
        }
      } finally {
        ocrService.close();
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isScanning = false;
      });

      _showMessage('Could not scan the image. Please try again.');
    }
  }

Future<void> _saveMileage(VehicleModel vehicle) async {
    final String? uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) {
      _showMessage('Please sign in to update mileage.');
      return;
    }

    final int? newMileage = int.tryParse(_odometerController.text.trim());

    if (newMileage == null || newMileage < 0) {
      _showMessage('Please enter a valid odometer reading.');
      return;
    }

    if (newMileage < vehicle.odometerKm) {
      _showMessage(
        'The new reading cannot be lower than the current mileage.',
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      await _member2Services.updateMileage(
        uid,
        vehicle.id,
        newMileage,
      );

      if (!mounted) return;

      _showMessage('Mileage updated successfully.');

      setState(() {
        _imagePath = null;
        _odometerController.clear();
      });
    } catch (e) {
      if (!mounted) return;

      _showMessage('Failed to update mileage. Please try again.');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  @override
  void dispose() {
    _odometerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String? uid =
        context.read<AuthProvider>().user?.uid;

    if (uid == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please sign in to scan your vehicle.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Odometer Scanner'),
      ),
      body: StreamBuilder<List<VehicleModel>>(
        stream: _member2Services.watchVehicles(uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Failed to load vehicles.'),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final List<VehicleModel> vehicles =
              snapshot.data!;

          if (vehicles.isEmpty) {
            return const Center(
              child: Text(
                'No vehicles found. Please add a vehicle first.',
              ),
            );
          }

          final VehicleModel? selectedVehicle =
              vehicles.where(
                (vehicle) =>
                    vehicle.id == _selectedVehicleId,
              ).firstOrNull;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.speed,
                  size: 70,
                  color: Color(0xFF087E78),
                ),

                const SizedBox(height: 12),

                const Text(
                  'Scan your odometer',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Take a clear photo of your vehicle odometer '
                  'to recognize the mileage.',
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 24),

                DropdownButtonFormField<String>(
                 initialValue: _selectedVehicleId,
                  decoration: const InputDecoration(
                    labelText: 'Select Vehicle',
                    prefixIcon: Icon(Icons.directions_car),
                  ),
                  items: vehicles.map((vehicle) {
                    return DropdownMenuItem<String>(
                      value: vehicle.id,
                      child: Text(
                        '${vehicle.brand} ${vehicle.model}',
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedVehicleId = value;
                      _imagePath = null;
                      _odometerController.clear();
                    });
                  },
                ),

                const SizedBox(height: 20),

                if (selectedVehicle != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${selectedVehicle.brand} '
                            '${selectedVehicle.model}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Current mileage: '
                            '${selectedVehicle.odometerKm} km',
                          ),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 20),

                if (_imagePath != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.file(
                      File(_imagePath!),
                      height: 220,
                      fit: BoxFit.contain,
                    ),
                  ),

                const SizedBox(height: 16),

                OutlinedButton.icon(
                  onPressed: _isScanning
                      ? null
                      : () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Choose from Gallery'),
                ),

                const SizedBox(height: 10),

                OutlinedButton.icon(
                  onPressed: _isScanning
                      ? null
                      : () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Take a Photo'),
                ),

                const SizedBox(height: 20),

                if (_isScanning)
                  const Column(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 12),
                      Text('Recognizing odometer reading...'),
                    ],
                  ),

                TextField(
                  controller: _odometerController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Odometer Reading (KM)',
                    prefixIcon: Icon(Icons.speed),
                    helperText:
                        'Review the detected number before saving.',
                  ),
                ),

                const SizedBox(height: 20),

                FilledButton.icon(
                  onPressed: selectedVehicle == null ||
                          _isScanning ||
                          _isSaving
                      ? null
                      : () => _saveMileage(selectedVehicle),
                  icon: const Icon(Icons.save),
                  label: Text(
                    _isSaving
                        ? 'Saving...'
                        : 'Confirm and Save Mileage',
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
