import 'dart:convert';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import '../models/route_model.dart';

/// Fetches route data from Google Directions API
class DirectionsService {
  // Updated API key from user
  static const String _apiKey = 'AIzaSyCjwcNySPTCU27h5RQ4K7FSv3xH1HcXPbU';
  static const String _baseUrl =
      'https://maps.googleapis.com/maps/api/directions/json';

  /// Fetches a driving route between [origin] and [destination].
  /// Returns a [RouteModel] with polyline, distance, and duration.
  Future<RouteModel?> getRoute({
    required LatLng origin,
    required LatLng destination,
  }) async {
    try {
      final uri = Uri.parse(_baseUrl).replace(queryParameters: {
        'origin': '${origin.latitude},${origin.longitude}',
        'destination': '${destination.latitude},${destination.longitude}',
        'key': _apiKey,
        'mode': 'driving',
      });

      final response = await http.get(uri);

      if (response.statusCode != 200) return null;

      final data = json.decode(response.body) as Map<String, dynamic>;
      if (data['status'] != 'OK') return null;

      final routes = data['routes'] as List;
      if (routes.isEmpty) return null;

      final route = routes.first as Map<String, dynamic>;
      final leg = (route['legs'] as List).first as Map<String, dynamic>;

      // Decode polyline
      final encodedPolyline =
          route['overview_polyline']['points'] as String;
      final polylinePoints = PolylinePoints();
      final decoded = polylinePoints.decodePolyline(encodedPolyline);
      final latLngList = decoded
          .map((p) => LatLng(p.latitude, p.longitude))
          .toList();

      // Distance & duration
      final distanceText = leg['distance']['text'] as String;
      final durationText = leg['duration']['text'] as String;
      final distanceMeters =
          (leg['distance']['value'] as int).toDouble();
      final durationSeconds = leg['duration']['value'] as int;

      return RouteModel(
        polylinePoints: latLngList,
        distanceMeters: distanceMeters,
        durationSeconds: durationSeconds,
        distanceText: distanceText,
        durationText: durationText,
      );
    } catch (e) {
      return null;
    }
  }

  /// Fetches place autocomplete suggestions (simple REST approach)
  Future<List<PlaceSuggestion>> getAutocompleteSuggestions(
    String input, {
    LatLng? location,
  }) async {
    if (input.isEmpty) return [];

    try {
      final params = <String, String>{
        'input': input,
        'key': _apiKey,
        'types': 'geocode|establishment',
      };

      if (location != null) {
        params['location'] = '${location.latitude},${location.longitude}';
        params['radius'] = '50000';
      }

      final uri = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/autocomplete/json',
      ).replace(queryParameters: params);

      final response = await http.get(uri);
      if (response.statusCode != 200) return [];

      final data = json.decode(response.body) as Map<String, dynamic>;
      if (data['status'] != 'OK') return [];

      final predictions = data['predictions'] as List;
      return predictions
          .map((p) => PlaceSuggestion(
                placeId: p['place_id'] as String,
                description: p['description'] as String,
                mainText: (p['structured_formatting']
                        as Map<String, dynamic>)['main_text'] as String? ??
                    p['description'] as String,
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Gets a LatLng from a Google Place ID
  Future<LatLng?> getPlaceLatLng(String placeId) async {
    try {
      final uri = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/details/json',
      ).replace(queryParameters: {
        'place_id': placeId,
        'fields': 'geometry',
        'key': _apiKey,
      });

      final response = await http.get(uri);
      if (response.statusCode != 200) return null;

      final data = json.decode(response.body) as Map<String, dynamic>;
      if (data['status'] != 'OK') return null;

      final location =
          data['result']['geometry']['location'] as Map<String, dynamic>;
      return LatLng(
          (location['lat'] as num).toDouble(),
          (location['lng'] as num).toDouble());
    } catch (_) {
      return null;
    }
  }
}

/// A single place autocomplete suggestion
class PlaceSuggestion {
  final String placeId;
  final String description;
  final String mainText;

  const PlaceSuggestion({
    required this.placeId,
    required this.description,
    required this.mainText,
  });
}
