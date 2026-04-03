import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Represents a navigation route with polyline, distance, and ETA
class RouteModel {
  final List<LatLng> polylinePoints;
  final double distanceMeters;
  final int durationSeconds;
  final String distanceText;
  final String durationText;

  const RouteModel({
    required this.polylinePoints,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.distanceText,
    required this.durationText,
  });

  factory RouteModel.empty() => const RouteModel(
        polylinePoints: [],
        distanceMeters: 0,
        durationSeconds: 0,
        distanceText: '--',
        durationText: '--',
      );
}
