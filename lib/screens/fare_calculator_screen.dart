import 'package:flutter/material.dart';
import '../services/bus_service.dart';
import '../models/bus_route.dart';
import '../theme/app_theme.dart';
import '../widgets/modern_widgets.dart';
import 'payment_screen.dart';
import 'dart:math' show cos, sqrt, asin;

class FareCalculatorScreen extends StatefulWidget {
  const FareCalculatorScreen({super.key});

  @override
  State<FareCalculatorScreen> createState() => _FareCalculatorScreenState();
}

class _FareCalculatorScreenState extends State<FareCalculatorScreen>
    with SingleTickerProviderStateMixin {
  final BusService _busService = BusService();

  BusRoute? _selectedRoute;
  String? _fromStop;
  String? _toStop;
  double? _calculatedFare;
  double? _distanceKm;
  int? _estimatedMinutes;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController =
        AnimationController(duration: AppAnimations.normal, vsync: this);
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeIn);
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  double _haversineProper(double lat1, double lng1, double lat2, double lng2) {
    final dLat = (lat2 - lat1) * 3.14159265358979 / 180;
    final dLng = (lng2 - lng1) * 3.14159265358979 / 180;
    final a = (dLat / 2) * (dLat / 2) +
        cos(lat1 * 3.14159265358979 / 180) *
            cos(lat2 * 3.14159265358979 / 180) *
            (dLng / 2) *
            (dLng / 2);
    return 2 * 6371.0 * asin(sqrt(a));
  }

  void _calculate() {
    if (_selectedRoute == null || _fromStop == null || _toStop == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Please select route, origin and destination')));
      return;
    }
    final stops = _selectedRoute!.stops;
    final fromIdx = stops.indexOf(_fromStop!);
    final toIdx = stops.indexOf(_toStop!);
    if (fromIdx == -1 || toIdx == -1 || fromIdx >= toIdx) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Please select a valid origin → destination pair')));
      return;
    }

    final fare = _busService.calculateFare(_selectedRoute!, _fromStop!, _toStop!);
    final pts = _busService.polylinePoints(_selectedRoute!);
    double dist = 0;
    if (pts.length >= 2) {
      final subPts = pts.sublist(fromIdx.clamp(0, pts.length - 1),
          (toIdx + 1).clamp(0, pts.length));
      for (int i = 0; i < subPts.length - 1; i++) {
        dist += _haversineProper(subPts[i].latitude, subPts[i].longitude,
            subPts[i + 1].latitude, subPts[i + 1].longitude);
      }
    }
    final speed = _selectedRoute!.routeType == 'express' ? 65 : 38;
    final mins = dist > 0 ? ((dist / speed) * 60).round() : (toIdx - fromIdx) * 8;

    setState(() {
      _calculatedFare = fare;
      _distanceKm = dist > 0 ? dist : null;
      _estimatedMinutes = mins;
    });
  }

  void _reset() {
    setState(() {
      _selectedRoute = null;
      _fromStop = null;
      _toStop = null;
      _calculatedFare = null;
      _distanceKm = null;
      _estimatedMinutes = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final routes = _busService.getAllRoutes();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fare Calculator'),
        actions: [
          if (_selectedRoute != null)
            IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _reset,
                tooltip: 'Reset'),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              _sectionTitle('Select Route', Icons.route_rounded),
              const SizedBox(height: 12),
              DropdownButtonFormField<BusRoute>(
                value: _selectedRoute,
                decoration: const InputDecoration(
                  labelText: 'Route',
                  prefixIcon: Icon(Icons.directions_bus_rounded),
                ),
                items: routes
                    .map((r) => DropdownMenuItem(
                          value: r,
                          child: Text(
                            '${r.routeNumber} – ${r.routeName}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ))
                    .toList(),
                onChanged: (r) => setState(() {
                  _selectedRoute = r;
                  _fromStop = null;
                  _toStop = null;
                  _calculatedFare = null;
                }),
              ),

              if (_selectedRoute != null) ...[
                const SizedBox(height: 8),

                Wrap(spacing: 8, children: [
                  Chip(
                    avatar: const Icon(Icons.attach_money, size: 14),
                    label: Text(
                        'Base Rs. ${_selectedRoute!.baseFare.toStringAsFixed(0)}'),
                    visualDensity: VisualDensity.compact,
                  ),
                  Chip(
                    avatar: Icon(
                      _selectedRoute!.routeType == 'express'
                          ? Icons.flash_on
                          : Icons.directions_bus,
                      size: 14,
                    ),
                    label: Text(_selectedRoute!.routeType == 'express'
                        ? 'Express'
                        : 'Regular'),
                    visualDensity: VisualDensity.compact,
                  ),
                  Chip(
                    avatar: const Icon(Icons.access_time, size: 14),
                    label:
                        Text('Every ${_selectedRoute!.frequencyMinutes} min'),
                    visualDensity: VisualDensity.compact,
                  ),
                ]),

                const SizedBox(height: 20),

                _sectionTitle('Choose Stops', Icons.pin_drop_rounded),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _fromStop,
                  decoration: const InputDecoration(
                    labelText: 'From (Boarding stop)',
                    prefixIcon: Icon(Icons.trip_origin_rounded),
                  ),
                  items: _selectedRoute!.stops
                      .map((s) =>
                          DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (s) => setState(() {
                    _fromStop = s;
                    _toStop = null;
                    _calculatedFare = null;
                  }),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _toStop,
                  decoration: const InputDecoration(
                    labelText: 'To (Alighting stop)',
                    prefixIcon: Icon(Icons.location_on_rounded),
                  ),
                  items: _selectedRoute!.stops
                      .where((s) {
                        if (_fromStop == null) return true;
                        final fi =
                            _selectedRoute!.stops.indexOf(_fromStop!);
                        final si =
                            _selectedRoute!.stops.indexOf(s);
                        return si > fi;
                      })
                      .map((s) =>
                          DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (s) => setState(() {
                    _toStop = s;
                    _calculatedFare = null;
                  }),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _calculate,
                    icon: const Icon(Icons.calculate_rounded),
                    label: const Text('Calculate Fare',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryPurple,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ),
              ],

              if (_calculatedFare != null) ...[
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.successGreen, Color(0xFF00d2a0)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.successGreen.withOpacity(0.35),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      )
                    ],
                  ),
                  child: Column(children: [
                    const Text('Estimated Fare',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w500)),
                    const SizedBox(height: 8),
                    Text(
                      'Rs. ${_calculatedFare!.toStringAsFixed(2)}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          height: 1.1),
                    ),
                    const SizedBox(height: 20),
                    Container(height: 1, color: Colors.white30),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        if (_distanceKm != null)
                          _statChip(Icons.straighten_rounded, 'Distance',
                              '${_distanceKm!.toStringAsFixed(1)} km'),
                        if (_estimatedMinutes != null)
                          _statChip(Icons.access_time_rounded, 'Est. Time',
                              '~$_estimatedMinutes min'),
                        _statChip(
                            Icons.directions_bus_rounded,
                            'Type',
                            _selectedRoute!.routeType == 'express'
                                ? 'Express'
                                : 'Regular'),
                      ],
                    ),
                  ]),
                ),

                const SizedBox(height: 12),

                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.accentLavender,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(children: [
                    Expanded(
                        child: Text(_fromStop!,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600))),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child:
                          Icon(Icons.arrow_forward, size: 16, color: Colors.grey),
                    ),
                    Expanded(
                        child: Text(_toStop!,
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600))),
                  ]),
                ),

                const SizedBox(height: 16),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PaymentScreen(
                            route: _selectedRoute!,
                            fromStop: _fromStop!,
                            toStop: _toStop!,
                            fare: _calculatedFare!,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.confirmation_num_rounded),
                    label: const Text('Buy Ticket',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryPurple,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ),

                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.warningOrange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppTheme.warningOrange.withOpacity(0.3)),
                  ),
                  child: Row(children: [
                    Icon(Icons.info_outline,
                        color: AppTheme.warningOrange, size: 18),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Estimated fare only. Actual amount may vary.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ]),
                ),
              ],

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Row(children: [
      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          gradient: AppTheme.primaryGradient,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: Colors.white),
      ),
      const SizedBox(width: 12),
      Text(title, style: AppTheme.headingSmall),
    ]);
  }

  Widget _statChip(IconData icon, String label, String value) {
    return Column(children: [
      Icon(icon, color: Colors.white70, size: 20),
      const SizedBox(height: 4),
      Text(label,
          style: const TextStyle(color: Colors.white70, fontSize: 10)),
      Text(value,
          style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13)),
    ]);
  }
}
