import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../providers/location_provider.dart';
import '../../providers/map_provider.dart';
import '../../services/directions_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/route_info_card.dart';

class NavigationScreen extends ConsumerStatefulWidget {
  const NavigationScreen({super.key});

  @override
  ConsumerState<NavigationScreen> createState() =>
      _NavigationScreenState();
}

class _NavigationScreenState extends ConsumerState<NavigationScreen>
    with SingleTickerProviderStateMixin {
  GoogleMapController? _mapController;
  final _searchController = TextEditingController();
  List<PlaceSuggestion> _suggestions = [];
  bool _isSearching = false;
  bool _showRoute = false;
  bool _is3DView = false;
  double _currentZoom = 14.0;

  late AnimationController _panelController;
  late Animation<Offset> _panelSlide;

  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};

  @override
  void initState() {
    super.initState();
    _panelController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _panelSlide = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _panelController, curve: Curves.easeOut));

    // Pre-populate origin marker
    WidgetsBinding.instance.addPostFrameCallback((_) => _initMarkers());
  }

  @override
  void dispose() {
    _searchController.dispose();
    _panelController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  void _initMarkers() {
    final origin = ref.read(selectedLocationProvider);
    if (origin != null) {
      setState(() {
        _markers.add(
          Marker(
            markerId: const MarkerId('origin'),
            position: origin.latLng,
            icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueBlue),
            infoWindow: const InfoWindow(title: 'Start'),
          ),
        );
      });
    }
  }

  void _zoomIn() {
    _mapController?.animateCamera(CameraUpdate.zoomIn());
  }

  void _zoomOut() {
    _mapController?.animateCamera(CameraUpdate.zoomOut());
  }

  void _toggle3D() {
    setState(() {
      _is3DView = !_is3DView;
    });
    
    // Zoom in when entering 3D view so the tilt is actually visible
    final position = _mapController;
    if (position != null) {
      _mapController?.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: ref.read(selectedLocationProvider)?.latLng ?? const LatLng(20.5937, 78.9629),
            zoom: _is3DView ? 17.5 : 15.0, // Auto-zoom forward for 3D
            tilt: _is3DView ? 60.0 : 0.0,  // Sharper 60-degree tilt
            bearing: _is3DView ? 30.0 : 0.0, // Slight turn for dynamic feel
          ),
        ),
      );
    }
  }

  Future<void> _recenter() async {
    final locationService = ref.read(locationServiceProvider);
    final currentPos = await locationService.getCurrentLatLng();
    
    if (currentPos != null) {
      _mapController?.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: currentPos,
            zoom: 16.0,
            tilt: _is3DView ? 60.0 : 0.0,
          ),
        ),
      );
    }
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    controller.setMapStyle(isDark ? _darkMapStyle : _lightMapStyle);

    // Zoom to origin
    final origin = ref.read(selectedLocationProvider);
    if (origin != null) {
      controller.animateCamera(
        CameraUpdate.newLatLngZoom(origin.latLng, 15),
      );
    }
  }

  Future<void> _onSearchChanged(String query) async {
    if (query.length < 3) {
      setState(() => _suggestions = []);
      return;
    }
    setState(() => _isSearching = true);
    final origin = ref.read(selectedLocationProvider);
    final suggestions = await ref
        .read(directionsServiceProvider)
        .getAutocompleteSuggestions(query, location: origin?.latLng);
    
    if (mounted) {
      setState(() {
        _suggestions = suggestions;
        _isSearching = false;
      });
    }
  }

  Future<void> _handleSearch(String query) async {
    if (query.isEmpty) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isSearching = true;
      _suggestions = [];
    });

    try {
      final latLng = await ref.read(geocodingServiceProvider).getLatLngFromAddress(query);
      if (mounted) {
        setState(() => _isSearching = false);
        if (latLng != null) {
          // Add marker
          setState(() {
            _markers.removeWhere((m) => m.markerId.value == 'search_result');
            _markers.add(
              Marker(
                markerId: const MarkerId('search_result'),
                position: latLng,
                icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
                infoWindow: InfoWindow(title: query),
              ),
            );
          });

          // Fly there
          _mapController?.animateCamera(
            CameraUpdate.newLatLngZoom(latLng, 14),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location not found. Try a more specific name.')),
          );
        }
      }
    } catch (_) {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _selectDestination(PlaceSuggestion suggestion) async {
    FocusScope.of(context).unfocus();
    setState(() { _suggestions = []; _searchController.text = suggestion.mainText; });

    // Get coordinates
    final latLng = await ref
        .read(directionsServiceProvider)
        .getPlaceLatLng(suggestion.placeId);
    if (latLng == null || !mounted) return;

    // Store destination
    ref.read(destinationProvider.notifier).state = null; // reset

    // Add destination marker
    setState(() {
      _markers.add(Marker(
        markerId: const MarkerId('destination'),
        position: latLng,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        infoWindow: InfoWindow(title: suggestion.mainText),
      ));
    });

    // Fetch route
    final origin = ref.read(selectedLocationProvider);
    if (origin == null) return;

    await ref.read(routeProvider.notifier).fetchRoute(
          origin: origin.latLng,
          destination: latLng,
        );

    final routeState = ref.read(routeProvider);
    if (routeState.route != null) {
      setState(() {
        _polylines.clear();
        _polylines.add(Polyline(
          polylineId: const PolylineId('route'),
          points: routeState.route!.polylinePoints,
          color: AppColors.primary,
          width: 5,
          patterns: [],
        ));
        _showRoute = true;
      });
      _panelController.forward();

      // Fit map to route bounds
      _fitBounds(origin.latLng, latLng);
    }
  }

  void _fitBounds(LatLng origin, LatLng destination) {
    final bounds = LatLngBounds(
      southwest: LatLng(
        origin.latitude < destination.latitude
            ? origin.latitude
            : destination.latitude,
        origin.longitude < destination.longitude
            ? origin.longitude
            : destination.longitude,
      ),
      northeast: LatLng(
        origin.latitude > destination.latitude
            ? origin.latitude
            : destination.latitude,
        origin.longitude > destination.longitude
            ? origin.longitude
            : destination.longitude,
      ),
    );
    _mapController?.animateCamera(
      CameraUpdate.newLatLngBounds(bounds, 80),
    );
  }

  void _clearRoute() {
    setState(() {
      _polylines.clear();
      _markers.removeWhere((m) => m.markerId.value == 'destination');
      _showRoute = false;
      _searchController.clear();
    });
    ref.read(routeProvider.notifier).clearRoute();
    _panelController.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final routeState = ref.watch(routeProvider);
    final origin = ref.watch(selectedLocationProvider);

    final initialPosition = origin != null
        ? CameraPosition(target: origin.latLng, zoom: 14)
        : const CameraPosition(
            target: LatLng(20.5937, 78.9629), zoom: 5);

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          GoogleMap(
            onMapCreated: _onMapCreated,
            initialCameraPosition: initialPosition,
            markers: _markers,
            polylines: _polylines,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            compassEnabled: false,
            mapToolbarEnabled: false,
            padding: EdgeInsets.only(bottom: _showRoute ? 240 : 0),
          ),

          // ── Map Controls (Zoom, 3D, Recenter) ──────────────────────────
          Positioned(
            right: 16,
            bottom: _showRoute ? 250 : 32,
            child: Column(
              children: [
                _buildMapControl(
                  icon: Icons.my_location_rounded,
                  onTap: _recenter,
                ),
                const SizedBox(height: 12),
                _buildMapControl(
                  icon: _is3DView ? Icons.view_in_ar_rounded : Icons.map_rounded,
                  onTap: _toggle3D,
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark 
                        ? const Color(0xFF1C2333).withOpacity(0.8)
                        : Colors.white.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1)),
                  ),
                  child: Column(
                    children: [
                      _buildMapControl(
                        icon: Icons.add_rounded,
                        onTap: _zoomIn,
                        noBg: true,
                      ),
                      Divider(color: Theme.of(context).dividerColor.withOpacity(0.1), height: 1),
                      _buildMapControl(
                        icon: Icons.remove_rounded,
                        onTap: _zoomOut,
                        noBg: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Top: back button + search ──────────────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: GlassCard(
                            padding: const EdgeInsets.all(12),
                            borderRadius: 16,
                            child: Icon(Icons.arrow_back_ios_rounded,
                                color: Theme.of(context).colorScheme.onSurface, size: 20),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GlassCard(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 6),
                            borderRadius: 16,
                            child: TextField(
                              controller: _searchController,
                              onChanged: _onSearchChanged,
                              onSubmitted: _handleSearch,
                              autofocus: true,
                              textInputAction: TextInputAction.search,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurface, fontSize: 15),
                              decoration: InputDecoration(
                                hintText: AppStrings.searchDestination,
                                hintStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4)),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                                prefixIcon: Icon(
                                  Icons.search_rounded,
                                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                                  size: 20,
                                ),
                                suffixIcon: _isSearching
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: Padding(
                                          padding: EdgeInsets.all(12),
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      )
                                    : _searchController.text.isNotEmpty
                                        ? IconButton(
                                            icon: Icon(
                                                Icons.close_rounded,
                                                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5)),
                                            onPressed: () {
                                              _searchController.clear();
                                              setState(() => _suggestions = []);
                                            },
                                          )
                                        : null,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Autocomplete suggestions
                    if (_suggestions.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(top: 8, left: 52),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardTheme.color,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(Theme.of(context).brightness == Brightness.dark ? 0.4 : 0.1),
                              blurRadius: 20,
                            )
                          ],
                        ),
                        child: ListView.separated(
                          shrinkWrap: true,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: _suggestions.length,
                          separatorBuilder: (_, __) =>
                              Divider(color: Theme.of(context).dividerColor.withOpacity(0.1), height: 1),
                          itemBuilder: (_, i) {
                            final s = _suggestions[i];
                            return ListTile(
                              leading: const Icon(
                                Icons.location_on_rounded,
                                color: AppColors.accent,
                                size: 20,
                              ),
                              title: Text(
                                s.mainText,
                                style: TextStyle(
                                    color: Theme.of(context).colorScheme.onSurface, fontSize: 14),
                              ),
                              subtitle: Text(
                                s.description,
                                style: TextStyle(
                                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6), fontSize: 12),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              dense: true,
                              onTap: () => _selectDestination(s),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          // ── Route info card ────────────────────────────────────────────
          if (_showRoute && routeState.route != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: SlideTransition(
                position: _panelSlide,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  child: RouteInfoCard(
                    route: routeState.route!,
                    onClose: _clearRoute,
                    onStartNavigation: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content:
                              const Text('Navigation started! Follow the route.'),
                          backgroundColor: AppColors.success,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

          // ── Loading overlay for route ──────────────────────────────────
          if (routeState.status == RouteStatus.loading)
            Center(
              child: GlassCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: AppColors.primary),
                    SizedBox(height: 12),
                    Text('Finding best route...',
                        style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
                  ],
                ),
              ),
            ),

          // ── Route error ────────────────────────────────────────────────
          if (routeState.status == RouteStatus.error)
            Positioned(
              bottom: 32,
              left: 16,
              right: 16,
              child: GlassCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded,
                        color: AppColors.error),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        routeState.errorMessage ?? AppStrings.genericError,
                        style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7)),
                      ),
                    ),
                    IconButton(
                      onPressed: () =>
                          ref.read(routeProvider.notifier).clearRoute(),
                      icon: Icon(Icons.close_rounded,
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5)),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMapControl({
    required IconData icon,
    required VoidCallback onTap,
    bool noBg = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: noBg
          ? Padding(
              padding: const EdgeInsets.all(12),
              child: Icon(icon, color: Theme.of(context).colorScheme.onSurface, size: 24),
            )
          : GlassCard(
              padding: const EdgeInsets.all(12),
              borderRadius: 16,
              child: Icon(icon, color: Theme.of(context).colorScheme.onSurface, size: 24),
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

// Dark map style
const String _darkMapStyle = '''
[
  {"elementType": "geometry", "stylers": [{"color": "#212121"}]},
  {"elementType": "labels.icon", "stylers": [{"visibility": "off"}]},
  {"elementType": "labels.text.fill", "stylers": [{"color": "#757575"}]},
  {"elementType": "labels.text.stroke", "stylers": [{"color": "#212121"}]},
  {"featureType": "road", "elementType": "geometry.fill", "stylers": [{"color": "#2c2c2c"}]},
  {"featureType": "road", "elementType": "labels.text.fill", "stylers": [{"color": "#8a8a8a"}]},
  {"featureType": "road.arterial", "elementType": "geometry", "stylers": [{"color": "#373737"}]},
  {"featureType": "road.highway", "elementType": "geometry", "stylers": [{"color": "#3c3c3c"}]},
  {"featureType": "water", "elementType": "geometry", "stylers": [{"color": "#000000"}]}
]
''';
