import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_routes.dart';
import '../../core/constants/app_strings.dart';
import '../../providers/auth_provider.dart';
import '../../providers/location_provider.dart';
import '../../providers/map_provider.dart';
import '../../services/location_service.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/location_bottom_sheet.dart';
import '../../widgets/permission_screen.dart';

// Dark map style JSON
const String _darkMapStyle = '''
[
  {"elementType": "geometry", "stylers": [{"color": "#212121"}]},
  {"elementType": "labels.icon", "stylers": [{"visibility": "off"}]},
  {"elementType": "labels.text.fill", "stylers": [{"color": "#757575"}]},
  {"elementType": "labels.text.stroke", "stylers": [{"color": "#212121"}]},
  {"featureType": "administrative", "elementType": "geometry", "stylers": [{"color": "#757575"}]},
  {"featureType": "poi", "elementType": "labels.text.fill", "stylers": [{"color": "#bdbdbd"}]},
  {"featureType": "poi.park", "elementType": "geometry", "stylers": [{"color": "#181818"}]},
  {"featureType": "road", "elementType": "geometry.fill", "stylers": [{"color": "#2c2c2c"}]},
  {"featureType": "road", "elementType": "labels.text.fill", "stylers": [{"color": "#8a8a8a"}]},
  {"featureType": "road.arterial", "elementType": "geometry", "stylers": [{"color": "#373737"}]},
  {"featureType": "road.highway", "elementType": "geometry", "stylers": [{"color": "#3c3c3c"}]},
  {"featureType": "road.highway.controlled_access", "elementType": "geometry", "stylers": [{"color": "#4e4e4e"}]},
  {"featureType": "transit", "elementType": "labels.text.fill", "stylers": [{"color": "#757575"}]},
  {"featureType": "water", "elementType": "geometry", "stylers": [{"color": "#000000"}]},
  {"featureType": "water", "elementType": "labels.text.fill", "stylers": [{"color": "#3d3d3d"}]}
]
''';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  GoogleMapController? _mapController;
  bool _permissionGranted = false;
  bool _permissionPermanentlyDenied = false;
  bool _isMapLoaded = false;
  late AnimationController _panelController;
  late Animation<Offset> _panelSlide;

  @override
  void initState() {
    super.initState();
    _panelController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _panelSlide = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _panelController, curve: Curves.easeOut));
    _initLocation();
  }

  @override
  void dispose() {
    _panelController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _initLocation() async {
    final service = ref.read(locationServiceProvider);
    final granted = await service.checkAndRequestPermission();
    if (!mounted) return;

    if (!granted) {
      final denied = await service.isPermissionPermanentlyDenied();
      setState(() {
        _permissionGranted = false;
        _permissionPermanentlyDenied = denied;
      });
    } else {
      setState(() => _permissionGranted = true);
    }
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    ref.read(mapControllerProvider.notifier).state = controller;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    controller.setMapStyle(isDark ? _darkMapStyle : _lightMapStyle);
    setState(() => _isMapLoaded = true);
  }

  void _onMapTap(LatLng latLng) {
    ref.read(selectedLocationProvider.notifier).selectLocation(latLng);
    _panelController.forward();
    _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(latLng, 16),
    );
  }

  void _onMarkerDragEnd(LatLng latLng) {
    ref.read(selectedLocationProvider.notifier).selectLocation(latLng);
  }

  void _goToMyLocation() async {
    final location = await ref.read(locationServiceProvider).getCurrentLatLng();
    _mapController?.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(target: location, zoom: 16),
      ),
    );
  }

  void _confirmLocation() {
    Navigator.pushNamed(context, AppRoutes.navigation);
  }

  @override
  Widget build(BuildContext context) {
    if (!_permissionGranted) {
      return PermissionScreen(
        isPermanentlyDenied: _permissionPermanentlyDenied,
        onAllow: _initLocation,
        onOpenSettings: () async {
          await ref.read(locationServiceProvider).openSettings();
          await _initLocation();
        },
      );
    }

    final currentLocationAsync = ref.watch(currentLocationProvider);
    final selectedLocation = ref.watch(selectedLocationProvider);

    // ── Auto-center when the first valid location is received ──────
    ref.listen(currentLocationProvider, (previous, next) {
      if (next.hasValue && next.value != null && previous?.value == null) {
        _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(next.value!, 16),
        );
      }
    });

    final initialPosition = currentLocationAsync.when(
      data: (pos) => pos != null
          ? CameraPosition(target: pos, zoom: 14)
          : const CameraPosition(target: LatLng(20.5937, 78.9629), zoom: 5),
      loading: () => const CameraPosition(target: LatLng(20.5937, 78.9629), zoom: 5),
      error: (_, __) => const CameraPosition(target: LatLng(20.5937, 78.9629), zoom: 5),
    );

    // Build marker set
    final markers = <Marker>{};
    if (selectedLocation != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('selected'),
          position: selectedLocation.latLng,
          draggable: true,
          onDragEnd: _onMarkerDragEnd,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          infoWindow: InfoWindow(
            title: 'Selected Location',
            snippet: selectedLocation.address,
          ),
        ),
      );
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // ── Full screen map ──────────────────────────────────────────────
          GoogleMap(
            onMapCreated: _onMapCreated,
            initialCameraPosition: initialPosition,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            compassEnabled: false,
            mapToolbarEnabled: false,
            markers: markers,
            onTap: _onMapTap,
            padding: const EdgeInsets.only(bottom: 180),
          ),

          // ── Loading overlay ──────────────────────────────────────────────
          if (!_isMapLoaded)
            ColoredBox(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            ),

          // ── Top bar (safe area + search stub) ──────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: GlassCard(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        borderRadius: 16,
                        child: Row(
                          children: [
                            Icon(Icons.search_rounded,
                                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5), size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => Navigator.pushNamed(
                                    context, AppRoutes.navigation),
                                child: Text(
                                  AppStrings.searchDestination,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Menu / profile icon
                    GlassCard(
                      padding: const EdgeInsets.all(12),
                      borderRadius: 16,
                      child: GestureDetector(
                        onTap: () {
                          showModalBottomSheet(
                            context: context,
                            builder: (_) => _buildProfileSheet(context),
                          );
                        },
                        child: const Icon(Icons.person_rounded,
                            color: AppColors.primary, size: 22),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── My location FAB ─────────────────────────────────────────────
          Positioned(
            bottom: selectedLocation != null ? 220 : 40,
            right: 16,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              child: GestureDetector(
                onTap: _goToMyLocation,
                child: GlassCard(
                  padding: const EdgeInsets.all(14),
                  borderRadius: 16,
                  child: const Icon(
                    Icons.my_location_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
              ),
            ),
          ),

          // ── Location bottom card (slides up when location selected) ─────
          if (selectedLocation != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: SlideTransition(
                position: _panelSlide,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  child: LocationBottomSheet(
                    location: selectedLocation,
                    onConfirm: _confirmLocation,
                    onClear: () {
                      ref.read(selectedLocationProvider.notifier).clear();
                      _panelController.reverse();
                    },
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildProfileSheet(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40, height: 4,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.1),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          const CircleAvatar(
            radius: 36,
            backgroundColor: AppColors.primary,
            child: Icon(Icons.person_rounded, color: Colors.white, size: 36),
          ),
          const SizedBox(height: 16),
          Text(
            'NavFlow User',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(color: Theme.of(context).colorScheme.onSurface),
          ),
          const SizedBox(height: 24),
          ListTile(
            leading: const Icon(Icons.bookmark_rounded, color: AppColors.accent),
            title: Text('Saved Locations',
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: AppColors.error),
            title: const Text('Sign Out',
                style: TextStyle(color: AppColors.error)),
            onTap: () {
              ref.read(phoneAuthProvider.notifier).signOut();
              Navigator.pushReplacementNamed(context, AppRoutes.phone);
            },
          ),
        ],
      ),
    );
  }
}

// Light map style (Silver)
const String _lightMapStyle = '''
[
  { "elementType": "geometry", "stylers": [ { "color": "#f5f5f5" } ] },
  { "elementType": "labels.icon", "stylers": [ { "visibility": "off" } ] },
  { "elementType": "labels.text.fill", "stylers": [ { "color": "#616161" } ] },
  { "elementType": "labels.text.stroke", "stylers": [ { "color": "#f5f5f5" } ] },
  { "featureType": "administrative.land_parcel", "elementType": "labels.text.fill", "stylers": [ { "color": "#bdbdbd" } ] },
  { "featureType": "poi", "elementType": "geometry", "stylers": [ { "color": "#eeeeee" } ] },
  { "featureType": "poi", "elementType": "labels.text.fill", "stylers": [ { "color": "#757575" } ] },
  { "featureType": "poi.park", "elementType": "geometry", "stylers": [ { "color": "#e5e5e5" } ] },
  { "featureType": "poi.park", "elementType": "labels.text.fill", "stylers": [ { "color": "#9e9e9e" } ] },
  { "featureType": "road", "elementType": "geometry", "stylers": [ { "color": "#ffffff" } ] },
  { "featureType": "road.arterial", "elementType": "labels.text.fill", "stylers": [ { "color": "#757575" } ] },
  { "featureType": "road.highway", "elementType": "geometry", "stylers": [ { "color": "#dadada" } ] },
  { "featureType": "road.highway", "elementType": "labels.text.fill", "stylers": [ { "color": "#616161" } ] },
  { "featureType": "road.local", "elementType": "labels.text.fill", "stylers": [ { "color": "#9e9e9e" } ] },
  { "featureType": "transit.line", "elementType": "geometry", "stylers": [ { "color": "#e5e5e5" } ] },
  { "featureType": "transit.station", "elementType": "geometry", "stylers": [ { "color": "#eeeeee" } ] },
  { "featureType": "water", "elementType": "geometry", "stylers": [ { "color": "#c9c9c9" } ] },
  { "featureType": "water", "elementType": "labels.text.fill", "stylers": [ { "color": "#9e9e9e" } ] }
]
''';
