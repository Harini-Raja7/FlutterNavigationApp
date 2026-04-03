import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Represents a geographic location with optional address info
class LocationModel {
  final LatLng latLng;
  final String address;
  final String? placeId;
  final String? name;

  const LocationModel({
    required this.latLng,
    required this.address,
    this.placeId,
    this.name,
  });

  LocationModel copyWith({
    LatLng? latLng,
    String? address,
    String? placeId,
    String? name,
  }) {
    return LocationModel(
      latLng: latLng ?? this.latLng,
      address: address ?? this.address,
      placeId: placeId ?? this.placeId,
      name: name ?? this.name,
    );
  }

  Map<String, dynamic> toJson() => {
        'lat': latLng.latitude,
        'lng': latLng.longitude,
        'address': address,
        'placeId': placeId,
        'name': name,
      };

  factory LocationModel.fromJson(Map<String, dynamic> json) => LocationModel(
        latLng: LatLng(json['lat'] as double, json['lng'] as double),
        address: json['address'] as String,
        placeId: json['placeId'] as String?,
        name: json['name'] as String?,
      );

  @override
  String toString() => 'LocationModel(latLng: $latLng, address: $address)';
}
