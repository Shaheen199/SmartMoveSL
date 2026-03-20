import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/bus.dart';
import '../models/bus_route.dart';
import '../services/location_service.dart';
import '../theme/app_theme.dart';

class BusTrackingScreen extends StatefulWidget {
  final Bus bus;
  final BusRoute route;

  const BusTrackingScreen({
    super.key,
    required this.bus,
    required this.route,
  });

  @override
  State<BusTrackingScreen> createState() => _BusTrackingScreenState();
}

class _BusTrackingScreenState extends State<BusTrackingScreen> {
  final MapController _mapController = MapController();
  final LocationService _locationService = LocationService();
  final Random _random = Random();

  LatLng? _userLocation;
  bool _isFollowingBus = true;

  late LatLng _busLocation;
  late double _busSpeed;
  late int _passengerCount;
  int _updateCount = 0;
  Timer? _positionTimer;

  double _driftLat = 0.00008;
  double _driftLng = 0.00006;

  @override
  void initState() {
    super.initState();
    _busLocation = widget.bus.currentLocation;
    _busSpeed = widget.bus.speed;
    _passengerCount = widget.bus.passengerCount;
    _loadUserLocation();
    _startSimulation();
  }

  @override
  void dispose() {
    _positionTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadUserLocation() async {
    try {
      final loc = await _locationService.getCurrentLocation();
      if (mounted) setState(() => _userLocation = loc);
    } catch (_) {}
  }

  void _startSimulation() {
    _positionTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted) return;
      setState(() {
        _updateCount++;
        if (_updateCount % 8 == 0) {
          _driftLat = (_random.nextDouble() - 0.4) * 0.0002;
          _driftLng = (_random.nextDouble() - 0.4) * 0.0002;
        }
        _busLocation = LatLng(
          _busLocation.latitude + _driftLat,
          _busLocation.longitude + _driftLng,
        );
        _busSpeed = (_busSpeed + (_random.nextDouble() - 0.5) * 5).clamp(0.0, 80.0);
        _passengerCount = (_passengerCount + (_random.nextInt(5) - 2)).clamp(0, widget.bus.capacity);
        if (_isFollowingBus) {
          try { _mapController.move(_busLocation, _mapController.camera.zoom); } catch (_) {}
        }
      });
    });
  }

  double get _occupancyPct => _passengerCount / widget.bus.capacity * 100;

  Color get _occupancyColor {
    if (_occupancyPct < 30) return AppTheme.successGreen;
    if (_occupancyPct < 70) return AppTheme.warningOrange;
    return AppTheme.errorRed;
  }

  String get _occupancyLabel {
    if (_occupancyPct < 30) return 'Low';
    if (_occupancyPct < 70) return 'Medium';
    return 'High';
  }

  String get _etaString {
    if (_userLocation == null) return 'Calculating...';
    const dist = Distance();
    final km = dist.as(LengthUnit.Kilometer, _userLocation!, _busLocation);
    final speed = _busSpeed > 5 ? _busSpeed : 30.0;
    final mins = (km / speed * 60).round();
    if (mins < 1) return '< 1 min';
    if (mins < 60) return '$mins min';
    return '${(mins / 60).toStringAsFixed(1)} hr';
  }

  void _centerOnBus() {
    setState(() => _isFollowingBus = true);
    try { _mapController.move(_busLocation, 15.0); } catch (_) {}
  }

  void _centerOnUser() {
    if (_userLocation == null) return;
    setState(() => _isFollowingBus = false);
    try { _mapController.move(_userLocation!, 15.0); } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Route ${widget.route.routeNumber}', style: const TextStyle(fontSize: 16)),
          Text(widget.bus.plateNumber, style: const TextStyle(fontSize: 11, color: Colors.white70)),
        ]),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 8, height: 8,
                decoration: BoxDecoration(
                  color: AppTheme.successGreen, shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: AppTheme.successGreen.withOpacity(0.5), blurRadius: 6)],
                ),
              ),
              const SizedBox(width: 6),
              const Text('LIVE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white)),
            ]),
          ),
        ],
      ),
      body: Stack(children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _busLocation,
            initialZoom: 15.0,
            onPositionChanged: (_, hasGesture) {
              if (hasGesture) setState(() => _isFollowingBus = false);
            },
          ),
          children: [
            TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.smartmovesl.app'),
            MarkerLayer(markers: [
              Marker(
                point: _busLocation, width: 56, height: 56,
                child: Container(
                  decoration: BoxDecoration(
                    color: _occupancyColor, shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [BoxShadow(color: _occupancyColor.withOpacity(0.4), blurRadius: 10)],
                  ),
                  child: const Icon(Icons.directions_bus, color: Colors.white, size: 26),
                ),
              ),
            ]),
            if (_userLocation != null)
              MarkerLayer(markers: [
                Marker(
                  point: _userLocation!, width: 44, height: 44,
                  child: Stack(alignment: Alignment.center, children: [
                    Container(decoration: BoxDecoration(color: AppTheme.secondaryBlue.withOpacity(0.25), shape: BoxShape.circle)),
                    Container(width: 16, height: 16, decoration: BoxDecoration(color: AppTheme.secondaryBlue, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2))),
                  ]),
                ),
              ]),
          ],
        ),

        Positioned(
          top: 12, left: 12, right: 12,
          child: Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: _occupancyColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _occupancyColor.withOpacity(0.3)),
                  ),
                  child: Column(children: [
                    Icon(Icons.people, color: _occupancyColor, size: 22),
                    const SizedBox(height: 2),
                    Text(_occupancyLabel, style: TextStyle(color: _occupancyColor, fontSize: 11, fontWeight: FontWeight.bold)),
                  ]),
                ),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(widget.bus.plateNumber, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Row(children: [
                    Icon(_busSpeed > 5 ? Icons.directions : Icons.stop_circle, size: 13,
                        color: _busSpeed > 5 ? AppTheme.successGreen : Colors.grey),
                    const SizedBox(width: 4),
                    Text(_busSpeed > 5 ? '${_busSpeed.toStringAsFixed(0)} km/h' : 'Stopped', style: const TextStyle(fontSize: 12)),
                  ]),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: _occupancyPct / 100,
                      backgroundColor: Colors.grey.shade200,
                      valueColor: AlwaysStoppedAnimation(_occupancyColor),
                      minHeight: 5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text('$_passengerCount / ${widget.bus.capacity} passengers',
                      style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
                ])),
                Column(children: [
                  Text('Updates', style: TextStyle(fontSize: 9, color: Colors.grey.shade500)),
                  Text('#$_updateCount', style: TextStyle(fontSize: 11, color: AppTheme.primaryPurple, fontWeight: FontWeight.bold)),
                ]),
              ]),
            ),
          ),
        ),

        Positioned(
          bottom: 90, right: 16,
          child: Column(children: [
            if (_userLocation != null)
              FloatingActionButton.small(
                heroTag: 'user', onPressed: _centerOnUser,
                backgroundColor: Colors.white,
                child: Icon(Icons.my_location, color: AppTheme.secondaryBlue),
              ),
            const SizedBox(height: 8),
            FloatingActionButton.small(
              heroTag: 'bus', onPressed: _centerOnBus,
              backgroundColor: _isFollowingBus ? AppTheme.primaryPurple : Colors.white,
              child: Icon(Icons.gps_fixed, color: _isFollowingBus ? Colors.white : AppTheme.primaryPurple),
            ),
          ]),
        ),
      ]),

      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 10, offset: const Offset(0, -3))],
        ),
        child: SafeArea(child: Row(children: [
          Expanded(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Estimated arrival', style: TextStyle(fontSize: 11, color: Colors.grey)),
            Text(_etaString, style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppTheme.primaryPurple)),
          ])),
          ElevatedButton.icon(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('You\'ll be notified when the bus is near.'))),
            icon: const Icon(Icons.notifications_active, size: 18),
            label: const Text('Notify Me'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ])),
      ),
    );
  }
}
