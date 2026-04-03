import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/route_model.dart';
import '../services/directions_service.dart';

// ─── Service ──────────────────────────────────────────────────────────────────
final directionsServiceProvider =
    Provider<DirectionsService>((ref) => DirectionsService());

// ─── Route State ──────────────────────────────────────────────────────────────
enum RouteStatus { idle, loading, loaded, error }

class RouteState {
  final RouteStatus status;
  final RouteModel? route;
  final String? errorMessage;

  const RouteState({
    this.status = RouteStatus.idle,
    this.route,
    this.errorMessage,
  });

  RouteState copyWith({
    RouteStatus? status,
    RouteModel? route,
    String? errorMessage,
  }) {
    return RouteState(
      status: status ?? this.status,
      route: route ?? this.route,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

class RouteNotifier extends StateNotifier<RouteState> {
  final DirectionsService _directionsService;

  RouteNotifier(this._directionsService) : super(const RouteState());

  Future<void> fetchRoute({
    required LatLng origin,
    required LatLng destination,
  }) async {
    state = const RouteState(status: RouteStatus.loading);

    final route = await _directionsService.getRoute(
      origin: origin,
      destination: destination,
    );

    if (route == null) {
      state = const RouteState(
        status: RouteStatus.error,
        errorMessage: 'Could not find a route. Check your API key or connectivity.',
      );
    } else {
      state = RouteState(status: RouteStatus.loaded, route: route);
    }
  }

  void clearRoute() => state = const RouteState();
}

final routeProvider =
    StateNotifierProvider<RouteNotifier, RouteState>((ref) {
  return RouteNotifier(ref.watch(directionsServiceProvider));
});

// ─── Map controller ───────────────────────────────────────────────────────────
final mapControllerProvider =
    StateProvider<GoogleMapController?>((ref) => null);
