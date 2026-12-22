import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../models/service_center.dart';
import '../../services/nearby_service.dart';

class NearbyScreen extends StatefulWidget {
  const NearbyScreen({super.key});
  @override
  State<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends State<NearbyScreen> {
  final service = NearbyService();
  final map = MapController();
  Position? position;
  List<ServiceCenter> centers = [];
  String search = '', filter = 'All';
  String? error;
  bool loading = false;

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
      position = null;
      centers = [];
    });
    try {
      final p = await service.locate();
      final data = await service.nearby(p.latitude, p.longitude);
      if (!mounted) return;
      setState(() {
        position = p;
        centers = data;
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is Exception
              ? e.toString().replaceFirst('Exception: ', '')
              : 'Could not load nearby services. Check internet and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    map.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visible = centers.where((c) => c.matches(search, filter)).toList();
    final p = position;
    return Scaffold(
      appBar: AppBar(title: const Text('Nearby services')),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            FilledButton.icon(
              onPressed: loading ? null : load,
              icon: const Icon(Icons.my_location),
              label: const Text('Find services within 5 km'),
            ),
            const Text(
              'Your GPS location is sent to Geoapify to find nearby services.',
            ),
            if (loading) const LinearProgressIndicator(),
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (p != null && !loading) ...[
              TextField(
                onChanged: (value) => setState(() => search = value),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search by name',
                ),
              ),
              DropdownButton<String>(
                value: filter,
                items: ['All', 'Repair', 'Tyres', 'Parts']
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (value) => setState(() => filter = value!),
              ),
              Expanded(
                flex: 3,
                child: FlutterMap(
                  mapController: map,
                  options: MapOptions(
                    initialCenter: LatLng(p.latitude, p.longitude),
                    initialZoom: 13,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.carcare.car_care',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: LatLng(p.latitude, p.longitude),
                          child: const Icon(
                            Icons.my_location,
                            color: Colors.blue,
                            size: 30,
                          ),
                        ),
                        for (final c in visible)
                          Marker(
                            point: LatLng(c.latitude, c.longitude),
                            child: Tooltip(
                              message: c.name,
                              child: const Icon(
                                Icons.location_on,
                                color: Colors.red,
                                size: 32,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const Align(
                      alignment: Alignment.bottomRight,
                      child: ColoredBox(
                        color: Colors.white,
                        child: Text(
                          '© OpenStreetMap contributors | Places data: Geoapify',
                          style: TextStyle(color: Colors.black, fontSize: 11),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Text('Distances are straight-line, not driving distances.'),
              Expanded(
                flex: 2,
                child: visible.isEmpty
                    ? const Center(child: Text('No matching services found.'))
                    : ListView.builder(
                        itemCount: visible.length,
                        itemBuilder: (_, i) {
                          final c = visible[i];
                          return ListTile(
                            leading: const Icon(Icons.build),
                            title: Text(c.name),
                            subtitle: Text(
                              '${c.category} • ${c.distanceKm.toStringAsFixed(2)} km',
                            ),
                            onTap: () =>
                                map.move(LatLng(c.latitude, c.longitude), 16),
                          );
                        },
                      ),
              ),
            ] else if (!loading && error == null)
              const Expanded(
                child: Center(
                  child: Text(
                    'Use GPS to discover repair shops, tyre shops and spare parts.',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
