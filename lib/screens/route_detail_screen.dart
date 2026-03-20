import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/bus_route.dart';
import '../models/bus.dart';
import 'bus_tracking_screen.dart';

class RouteDetailScreen extends StatefulWidget {
  final BusRoute route;

  const RouteDetailScreen({
    super.key,
    required this.route,
  });

  @override
  State<RouteDetailScreen> createState() => _RouteDetailScreenState();
}

class _RouteDetailScreenState extends State<RouteDetailScreen> {
  final MapController _mapController = MapController();

  late List<Bus> _availableBuses;

  @override
  void initState() {
    super.initState();
    _loadBuses();
  }

  void _loadBuses() {
    _availableBuses = [
      Bus(
        busId: '${widget.route.routeNumber}-001',
        routeNumber: widget.route.routeNumber,
        plateNumber: 'NA-${widget.route.routeNumber.padLeft(4, '0')}-01',
        currentLocation: LatLng(
          widget.route.location.latitude + 0.01,
          widget.route.location.longitude + 0.01,
        ),
        passengerCount: 15,
        capacity: 50,
        speed: 35.0,
        lastUpdated: DateTime.now().subtract(const Duration(minutes: 2)),
      ),
      Bus(
        busId: '${widget.route.routeNumber}-002',
        routeNumber: widget.route.routeNumber,
        plateNumber: 'NA-${widget.route.routeNumber.padLeft(4, '0')}-02',
        currentLocation: LatLng(
          widget.route.location.latitude - 0.01,
          widget.route.location.longitude - 0.01,
        ),
        passengerCount: 40,
        capacity: 50,
        speed: 25.0,
        lastUpdated: DateTime.now().subtract(const Duration(minutes: 5)),
      ),
      Bus(
        busId: '${widget.route.routeNumber}-003',
        routeNumber: widget.route.routeNumber,
        plateNumber: 'NA-${widget.route.routeNumber.padLeft(4, '0')}-03',
        currentLocation: LatLng(
          widget.route.location.latitude + 0.02,
          widget.route.location.longitude,
        ),
        passengerCount: 28,
        capacity: 50,
        speed: 40.0,
        lastUpdated: DateTime.now().subtract(const Duration(minutes: 1)),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Route ${widget.route.routeNumber}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite_border),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Added to favorites!'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            _buildRouteHeader(),

            _buildMapPreview(),

            _buildBusesSection(),

            _buildRouteDetails(),
          ],
        ),
      ),
    );
  }

  Widget _buildRouteHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade700, Colors.blue.shade500],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  widget.route.routeNumber,
                  style: TextStyle(
                    color: Colors.blue.shade700,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Active',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            widget.route.routeName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.route.description,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapPreview() {
    return Container(
      height: 200,
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: widget.route.location,
            initialZoom: 13.0,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.smartmovesl.app',
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: widget.route.location,
                  width: 40,
                  height: 40,
                  child: const Icon(
                    Icons.location_on,
                    color: Colors.red,
                    size: 40,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBusesSection() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Available Buses',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              Text(
                '${_availableBuses.length} active',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey.shade600,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          ..._availableBuses.map((bus) => _BusCard(
                bus: bus,
                onTrack: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => BusTrackingScreen(
                        bus: bus,
                        route: widget.route,
                      ),
                    ),
                  );
                },
              )),
        ],
      ),
    );
  }

  Widget _buildRouteDetails() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Route Information',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),

          _InfoTile(
            icon: Icons.access_time,
            title: 'Operating Hours',
            value: '5:00 AM - 10:00 PM',
          ),
          _InfoTile(
            icon: Icons.schedule,
            title: 'Frequency',
            value: 'Every 10-15 minutes',
          ),
          _InfoTile(
            icon: Icons.route,
            title: 'Distance',
            value: '~25 km',
          ),
          _InfoTile(
            icon: Icons.payments,
            title: 'Fare Range',
            value: 'Rs. 30 - Rs. 80',
          ),
        ],
      ),
    );
  }
}

class _BusCard extends StatelessWidget {
  final Bus bus;
  final VoidCallback onTrack;

  const _BusCard({
    required this.bus,
    required this.onTrack,
  });

  Color _getOccupancyColor() {
    if (bus.occupancyPercentage < 30) return Colors.green;
    if (bus.occupancyPercentage < 70) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              children: [

                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.directions_bus,
                    color: Colors.blue,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bus.plateNumber,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            bus.isMoving ? Icons.directions : Icons.stop_circle,
                            size: 14,
                            color: bus.isMoving ? Colors.green : Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            bus.isMoving ? '${bus.speed.toStringAsFixed(0)} km/h' : 'Stopped',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: _getOccupancyColor().withOpacity(0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '${bus.occupancyStatus} occupancy',
                              style: TextStyle(
                                fontSize: 11,
                                color: _getOccupancyColor(),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                ElevatedButton.icon(
                  onPressed: onTrack,
                  icon: const Icon(Icons.gps_fixed, size: 16),
                  label: const Text('Track'),
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: bus.occupancyPercentage / 100,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation(_getOccupancyColor()),
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${bus.passengerCount}/${bus.capacity} passengers',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  '${bus.occupancyPercentage.toStringAsFixed(0)}% full',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: _getOccupancyColor(),
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _InfoTile({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Colors.blue, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade600,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
