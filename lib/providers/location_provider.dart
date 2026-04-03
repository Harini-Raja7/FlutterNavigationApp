import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/location_model.dart';
import '../services/location_service.dart';
import '../services/geocoding_service.dart';

// ─── Services ─────────────────────────────────────────────────────────────────
final locationServiceProvider =
    Provider<LocationService>((ref) => LocationService());

final geocodingServiceProvider =
    Provider<GeocodingService>((ref) => GeocodingService());

// ─── Current device location ──────────────────────────────────────────────────
final currentLocationProvider = FutureProvider<LatLng?>((ref) async {
  final service = ref.watch(locationServiceProvider);
  try {
    return await service.getCurrentLatLng();
  } catch (_) {
    return null;
  }
});

// ─── Selected Location (from map tap) ────────────────────────────────────────
class SelectedLocationNotifier extends StateNotifier<LocationModel?> {
  final GeocodingService _geocodingService;

  SelectedLocationNotifier(this._geocodingService) : super(null);

  /// Called when user taps on the map or drags the marker
  Future<void> selectLocation(LatLng latLng) async {
    // Temporarily set with empty address while geocoding
    state = LocationModel(latLng: latLng, address: 'Fetching address...');
    final address = await _geocodingService.getAddressFromLatLng(latLng);
    state = LocationModel(latLng: latLng, address: address);
  }

  void clear() => state = null;
}

final selectedLocationProvider =
    StateNotifierProvider<SelectedLocationNotifier, LocationModel?>((ref) {
  return SelectedLocationNotifier(ref.watch(geocodingServiceProvider));
});

// ─── Destination location ──────────────────────────────────────────────────────
final destinationProvider = StateProvider<LocationModel?>((ref) => null);
