import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/location_service.dart';
import '../services/bus_service.dart';
import '../models/bus_route.dart';
import '../theme/app_theme.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});
  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> with TickerProviderStateMixin {
  final BusService _busService = BusService();
  final LocationService _locationService = LocationService();
  final MapController _mapController = MapController();
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  LatLng? _userLocation;
  bool _isLoadingLocation = true;
  late List<BusRoute> _allRoutes;
  List<BusRoute> _searchResults = [];
  bool _showDropdown = false;
  BusRoute? _selectedRoute;
  bool _reversed = false;
  final List<_SimBus> _simBuses = [];
  Timer? _busTimer;

  late AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _allRoutes = _busService.getAllRoutes();
    _searchResults = List.from(_allRoutes);

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _searchFocus.addListener(_onFocusChange);
    _searchCtrl.addListener(_onSearchChanged);
    _loadUserLocation();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _busTimer?.cancel();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    setState(() => _showDropdown = _searchFocus.hasFocus);
  }

  void _onSearchChanged() {
    final q = _searchCtrl.text;
    setState(() {
      _searchResults = q.isEmpty
          ? List.from(_allRoutes)
          : _busService.searchRoutes(q);
    });
  }

  Future<void> _loadUserLocation() async {
    try {
      final loc = await _locationService.getCurrentLocation();
      if (!mounted) return;
      setState(() { _userLocation = loc; _isLoadingLocation = false; });
      final centre = loc ?? const LatLng(6.9271, 79.8612);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try { _mapController.move(centre, 13.0); } catch (_) {}
      });
      _spawnBuses(centre);
    } catch (_) {
      if (!mounted) return;
      final fallback = const LatLng(6.9271, 79.8612);
      setState(() { _userLocation = fallback; _isLoadingLocation = false; });
      _spawnBuses(fallback);
    }
  }

  void _spawnBuses(LatLng centre) {
    final rng = Random();
    _simBuses.clear();
    for (int i = 0; i < 8; i++) {
      _simBuses.add(_SimBus(
        route: _allRoutes[rng.nextInt(_allRoutes.length)],
        position: LatLng(
          centre.latitude + (rng.nextDouble() - 0.5) * 0.025,
          centre.longitude + (rng.nextDouble() - 0.5) * 0.025,
        ),
        occupancy: rng.nextInt(100),
        driftLat: (rng.nextDouble() - 0.5) * 0.00012,
        driftLng: (rng.nextDouble() - 0.5) * 0.00010,
      ));
    }
    _busTimer?.cancel();
    _busTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted) return;
      setState(() {
        for (final b in _simBuses) {
          b.position = LatLng(
            b.position.latitude + b.driftLat,
            b.position.longitude + b.driftLng,
          );
          b.occupancy = (b.occupancy + Random().nextInt(5) - 2).clamp(0, 100);
        }
      });
    });
  }

  void _selectRoute(BusRoute route) {
    _searchFocus.unfocus();
    _searchCtrl.clear();
    setState(() {
      _showDropdown = false;
      _selectedRoute = route;
      _reversed = false;
      _searchResults = List.from(_allRoutes);
    });
    _fitRoute(route, false);
  }

  void _fitRoute(BusRoute route, bool rev) {
    final pts = _busService.polylinePoints(route, reversed: rev);
    if (pts.length < 2) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        _mapController.fitCamera(CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(pts),
          padding: const EdgeInsets.fromLTRB(40, 100, 40, 280),
        ));
      } catch (_) {}
    });
  }

  void _clearRoute() {
    setState(() { _selectedRoute = null; _reversed = false; });
    if (_userLocation != null) {
      try { _mapController.move(_userLocation!, 13.0); } catch (_) {}
    }
  }

  Color _occColor(int occ) {
    if (occ < 30) return AppTheme.successGreen;
    if (occ < 70) return AppTheme.warningOrange;
    return AppTheme.errorRed;
  }

  @override
  Widget build(BuildContext context) {
    final polyline = _selectedRoute != null
        ? _busService.polylinePoints(_selectedRoute!, reversed: _reversed)
        : <LatLng>[];
    final stops = _selectedRoute != null
        ? (_reversed ? _selectedRoute!.stops.reversed.toList() : _selectedRoute!.stops)
        : <String>[];

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(children: [

        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _userLocation ?? const LatLng(6.9271, 79.8612),
            initialZoom: 13.0,
            minZoom: 6.0,
            maxZoom: 18.0,
            onTap: (_, __) {
              if (_searchFocus.hasFocus) _searchFocus.unfocus();
            },
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.smartmovesl.app',
              maxNativeZoom: 19,
            ),

            if (polyline.length >= 2) ...[
              PolylineLayer(polylines: [
                Polyline(points: polyline, color: Colors.black12, strokeWidth: 7),
                Polyline(points: polyline, color: AppTheme.primaryPurple, strokeWidth: 5),
              ]),
              MarkerLayer(
                markers: List.generate(polyline.length, (i) {
                  final isFirst = i == 0;
                  final isLast = i == polyline.length - 1;
                  final isTerminal = isFirst || isLast;
                  final stopName = i < stops.length ? stops[i] : '';
                  return Marker(
                    point: polyline[i],
                    width: isTerminal ? 36 : 18,
                    height: isTerminal ? 36 : 18,
                    child: GestureDetector(
                      onTap: () {
                        if (stopName.isEmpty) return;
                        ScaffoldMessenger.of(context).clearSnackBars();
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(isFirst
                              ? '$stopName  (Start)'
                              : isLast
                                  ? '$stopName  (End)'
                                  : stopName),
                          duration: const Duration(seconds: 2),
                          behavior: SnackBarBehavior.floating,
                          margin: const EdgeInsets.fromLTRB(12, 0, 12, 320),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ));
                      },
                      child: isTerminal
                          ? Container(
                              decoration: BoxDecoration(
                                color: isFirst ? AppTheme.successGreen : AppTheme.errorRed,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2.5),
                                boxShadow: [BoxShadow(
                                    color: (isFirst ? AppTheme.successGreen : AppTheme.errorRed)
                                        .withOpacity(0.4),
                                    blurRadius: 6)],
                              ),
                              child: Center(
                                child: Text(isFirst ? 'A' : 'B',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12)),
                              ),
                            )
                          : Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppTheme.primaryPurple, width: 2.5),
                              ),
                            ),
                    ),
                  );
                }),
              ),
            ],

            if (_selectedRoute == null)
              MarkerLayer(
                markers: _simBuses.map((b) => Marker(
                  point: b.position,
                  width: 68,
                  height: 68,
                  child: GestureDetector(
                    onTap: () => _selectRoute(b.route),
                    child: _PulsingBusMarker(
                      routeNumber: b.route.routeNumber,
                      occupancy: b.occupancy,
                      pulseCtrl: _pulseCtrl,
                    ),
                  ),
                )).toList(),
              ),

            if (_userLocation != null)
              MarkerLayer(markers: [
                Marker(
                  point: _userLocation!,
                  width: 48,
                  height: 48,
                  child: Stack(alignment: Alignment.center, children: [
                    Container(
                      decoration: BoxDecoration(
                        color: AppTheme.secondaryBlue.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Container(
                      width: 18, height: 18,
                      decoration: BoxDecoration(
                        color: AppTheme.secondaryBlue,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2.5),
                        boxShadow: [BoxShadow(
                            color: AppTheme.secondaryBlue.withOpacity(0.4),
                            blurRadius: 8)],
                      ),
                    ),
                  ]),
                ),
              ]),
          ],
        ),

        Positioned(
          top: 0, left: 0, right: 0,
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [

                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                  child: Material(
                    elevation: 5,
                    borderRadius: BorderRadius.circular(14),
                    shadowColor: Colors.black26,
                    child: Row(children: [

                      if (_selectedRoute != null)
                        IconButton(
                          icon: const Icon(Icons.arrow_back_rounded),
                          onPressed: _clearRoute,
                          tooltip: 'Back',
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Icon(Icons.search_rounded,
                              color: _showDropdown
                                  ? AppTheme.primaryPurple
                                  : Colors.grey.shade500),
                        ),

                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          focusNode: _searchFocus,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: _selectedRoute != null
                                ? '${_selectedRoute!.routeNumber}  •  ${_selectedRoute!.routeName}'
                                : 'Search route or stop…',
                            hintStyle: TextStyle(
                              fontSize: 13,
                              color: _selectedRoute != null
                                  ? AppTheme.primaryPurple
                                  : Colors.grey.shade400,
                              fontWeight: _selectedRoute != null
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                            contentPadding: const EdgeInsets.symmetric(vertical: 15),
                          ),
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),

                      if (_searchCtrl.text.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          color: Colors.grey.shade500,
                          onPressed: () => _searchCtrl.clear(),
                        )
                      else if (_selectedRoute != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryPurple,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _busService.eta(_selectedRoute!),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12),
                            ),
                          ),
                        )
                      else
                        const SizedBox(width: 8),
                    ]),
                  ),
                ),

                if (_showDropdown)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                    child: Material(
                      elevation: 8,
                      borderRadius: BorderRadius.circular(12),
                      shadowColor: Colors.black26,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 310),
                          child: _searchResults.isEmpty
                              ? const Padding(
                                  padding: EdgeInsets.all(20),
                                  child: Text('No routes found',
                                      textAlign: TextAlign.center),
                                )
                              : ListView.separated(
                                  shrinkWrap: true,
                                  padding: EdgeInsets.zero,
                                  itemCount: _searchResults.length,
                                  separatorBuilder: (_, __) =>
                                      const Divider(height: 1, indent: 56),
                                  itemBuilder: (_, i) {
                                    final r = _searchResults[i];
                                    final isExpress = r.routeType == 'express';
                                    return Material(
                                      color: Colors.white,
                                      child: InkWell(
                                        onTap: () => _selectRoute(r),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 10),
                                          child: Row(children: [
                                            Container(
                                              width: 44,
                                              padding: const EdgeInsets.symmetric(
                                                  vertical: 5),
                                              decoration: BoxDecoration(
                                                color: isExpress
                                                    ? AppTheme.warningOrange
                                                    : AppTheme.primaryPurple,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(r.routeNumber,
                                                  textAlign: TextAlign.center,
                                                  style: const TextStyle(
                                                      color: Colors.white,
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 13)),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(r.routeName,
                                                      style: const TextStyle(
                                                          fontSize: 13,
                                                          fontWeight:
                                                              FontWeight.w600)),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    '${r.stops.first}  →  ${r.stops.last}',
                                                    style: TextStyle(
                                                        fontSize: 11,
                                                        color: Colors.grey.shade500),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            if (isExpress)
                                              const Icon(Icons.flash_on_rounded,
                                                  color: Colors.orange, size: 16),
                                          ]),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),

        if (_selectedRoute != null)
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: _RoutePanel(
              route: _selectedRoute!,
              reversed: _reversed,
              stops: stops,
              eta: _busService.eta(_selectedRoute!),
              onDirectionChanged: (rev) {
                setState(() => _reversed = rev);
                _fitRoute(_selectedRoute!, rev);
              },
              onClose: _clearRoute,
            ),
          ),

        Positioned(
          bottom: _selectedRoute != null ? 300 : 24,
          right: 16,
          child: FloatingActionButton.small(
            heroTag: 'myLoc',
            backgroundColor: Colors.white,
            elevation: 3,
            onPressed: () {
              if (_userLocation != null) {
                try { _mapController.move(_userLocation!, 15.0); } catch (_) {}
              }
            },
            child: Icon(Icons.my_location_rounded,
                color: AppTheme.primaryPurple),
          ),
        ),

        if (_isLoadingLocation)
          Container(
            color: Colors.black26,
            child: const Center(
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('Getting your location…'),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

class _PulsingBusMarker extends StatelessWidget {
  final String routeNumber;
  final int occupancy;
  final AnimationController pulseCtrl;

  const _PulsingBusMarker({
    required this.routeNumber,
    required this.occupancy,
    required this.pulseCtrl,
  });

  Color get _color {
    if (occupancy < 30) return AppTheme.successGreen;
    if (occupancy < 70) return AppTheme.warningOrange;
    return AppTheme.errorRed;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pulseCtrl,
      builder: (_, __) {
        final t = pulseCtrl.value;
        return Stack(alignment: Alignment.center, children: [

          Opacity(
            opacity: (1 - t) * 0.5,
            child: Container(
              width: 48 + 20 * t,
              height: 48 + 20 * t,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _color.withOpacity(0.25),
              ),
            ),
          ),

          Container(
            width: 34, height: 34,
            decoration: BoxDecoration(
              color: _color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [BoxShadow(color: _color.withOpacity(0.35), blurRadius: 5)],
            ),
            child: const Icon(Icons.directions_bus, color: Colors.white, size: 17),
          ),

          Positioned(
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: _color,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(routeNumber,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold)),
            ),
          ),
        ]);
      },
    );
  }
}

class _SimBus {
  final BusRoute route;
  LatLng position;
  int occupancy;
  final double driftLat;
  final double driftLng;
  _SimBus({
    required this.route,
    required this.position,
    required this.occupancy,
    required this.driftLat,
    required this.driftLng,
  });
}

class _RoutePanel extends StatefulWidget {
  final BusRoute route;
  final bool reversed;
  final List<String> stops;
  final String eta;
  final void Function(bool) onDirectionChanged;
  final VoidCallback onClose;

  const _RoutePanel({
    required this.route,
    required this.reversed,
    required this.stops,
    required this.eta,
    required this.onDirectionChanged,
    required this.onClose,
  });

  @override
  State<_RoutePanel> createState() => _RoutePanelState();
}

class _RoutePanelState extends State<_RoutePanel> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final r = widget.route;
    final origin = r.stops.isNotEmpty ? r.stops.first : '';
    final terminus = r.stops.isNotEmpty ? r.stops.last : '';
    final isExpress = r.routeType == 'express';

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 16, offset: Offset(0, -2))],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [

        GestureDetector(
          onTap: () => setState(() => _expanded = !_expanded),
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Center(
              child: Container(
                width: 36, height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 8, 10),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isExpress ? AppTheme.warningOrange : AppTheme.primaryPurple,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(r.routeNumber,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 17)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r.routeName,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Row(children: [
                  Icon(Icons.schedule_rounded, size: 12, color: Colors.grey.shade500),
                  const SizedBox(width: 3),
                  Text('${r.stops.length} stops  •  ${widget.eta}',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                  if (isExpress) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppTheme.warningOrange.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text('EXPRESS',
                          style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.warningOrange)),
                    ),
                  ],
                ]),
              ]),
            ),
            IconButton(icon: const Icon(Icons.close_rounded, size: 20), onPressed: widget.onClose),
          ]),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('SELECT DIRECTION',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700,
                    color: Colors.grey.shade400, letterSpacing: 0.8)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: _DirButton(
                label: 'A',
                labelColor: AppTheme.successGreen,
                destination: terminus,
                active: !widget.reversed,
                onTap: () => widget.onDirectionChanged(false),
                isForward: true,
              )),
              const SizedBox(width: 8),
              Expanded(child: _DirButton(
                label: 'B',
                labelColor: AppTheme.errorRed,
                destination: origin,
                active: widget.reversed,
                onTap: () => widget.onDirectionChanged(true),
                isForward: false,
              )),
            ]),
          ]),
        ),

        GestureDetector(
          onTap: () => setState(() => _expanded = !_expanded),
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(children: [
              Icon(Icons.linear_scale_rounded, size: 14, color: Colors.grey.shade400),
              const SizedBox(width: 6),
              Text('All stops', style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
              const Spacer(),
              Icon(_expanded ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_up,
                  size: 18, color: Colors.grey.shade400),
            ]),
          ),
        ),

        if (_expanded)
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 220),
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: 12),
              itemCount: widget.stops.length,
              itemBuilder: (_, i) {
                final isFirst = i == 0;
                final isLast = i == widget.stops.length - 1;
                final isTerminal = isFirst || isLast;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 48,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        if (!isFirst)
                          Container(width: 2, height: 10,
                              color: AppTheme.primaryPurple.withOpacity(0.25)),
                        Container(
                          width: isTerminal ? 16 : 10,
                          height: isTerminal ? 16 : 10,
                          decoration: BoxDecoration(
                            color: isTerminal
                                ? (isFirst ? AppTheme.successGreen : AppTheme.errorRed)
                                : Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isTerminal
                                  ? (isFirst ? AppTheme.successGreen : AppTheme.errorRed)
                                  : AppTheme.primaryPurple,
                              width: 2,
                            ),
                          ),
                          child: isTerminal
                              ? Center(child: Text(isFirst ? 'A' : 'B',
                                  style: const TextStyle(color: Colors.white,
                                      fontSize: 7, fontWeight: FontWeight.bold)))
                              : null,
                        ),
                        if (!isLast)
                          Container(width: 2, height: 10,
                              color: AppTheme.primaryPurple.withOpacity(0.25)),
                      ]),
                    ),
                    Expanded(
                      child: Text(
                        widget.stops[i],
                        style: TextStyle(
                          fontSize: isTerminal ? 13 : 12,
                          fontWeight: isTerminal ? FontWeight.bold : FontWeight.normal,
                          color: isTerminal ? AppTheme.textDark : Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

        SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
      ]),
    );
  }
}

class _DirButton extends StatelessWidget {
  final String label;
  final Color labelColor;
  final String destination;
  final bool active;
  final bool isForward;
  final VoidCallback onTap;

  const _DirButton({
    required this.label,
    required this.labelColor,
    required this.destination,
    required this.active,
    required this.isForward,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: active ? AppTheme.primaryPurple : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? AppTheme.primaryPurple : Colors.grey.shade200,
            width: active ? 0 : 1,
          ),
        ),
        child: Row(children: [
          Container(
            width: 22, height: 22,
            decoration: BoxDecoration(
              color: active
                  ? Colors.white.withOpacity(0.25)
                  : labelColor.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(label,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: active ? Colors.white : labelColor)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('To', style: TextStyle(
                  fontSize: 10,
                  color: active ? Colors.white60 : Colors.grey.shade400)),
              Text(destination,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: active ? Colors.white : AppTheme.textDark),
                  overflow: TextOverflow.ellipsis),
            ]),
          ),
          Icon(isForward ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
              size: 14,
              color: active ? Colors.white60 : Colors.grey.shade400),
        ]),
      ),
    );
  }
}
