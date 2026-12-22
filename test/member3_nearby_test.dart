import 'package:flutter_test/flutter_test.dart';
import 'package:car_care/services/nearby_service.dart';

void main() {
  test('Overpass node and way center are parsed, sorted and filtered', () {
    final centers = NearbyService.parse(
      {
        'elements': [
          {
            'type': 'way',
            'id': 1,
            'center': {'lat': 31.21, 'lon': 29.91},
            'tags': {'shop': 'tyres', 'name': 'Tyre shop'},
          },
          {
            'type': 'node',
            'id': 2,
            'lat': 31.20,
            'lon': 29.90,
            'tags': {'shop': 'car_repair', 'name': 'Garage'},
          },
          {
            'type': 'node',
            'id': 3,
            'lat': 31.20,
            'lon': 29.90,
            'tags': {'shop': 'cafe'},
          },
          {
            'type': 'node',
            'id': 4,
            'tags': {'shop': 'car_parts'},
          },
        ],
      },
      31.20,
      29.90,
    );
    expect(centers.length, 2);
    expect(centers.first.name, 'Garage');
    expect(centers.first.distanceKm, 0);
    expect(centers.last.distanceKm, greaterThan(1));
    expect(centers.first.matches('GAR', 'Repair'), true);
    expect(centers.first.matches('GAR', 'Tyres'), false);
    expect(centers.last.matches('', 'All'), true);
  });
  test('Empty API response yields empty centers', () {
    expect(NearbyService.parse({'elements': []}, 31.2, 29.9), isEmpty);
  });
}
