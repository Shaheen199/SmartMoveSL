import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/database_models.dart';
import '../services/time_estimation_service.dart';
import 'feedback_screen.dart';

class EnhancedRouteDetailScreen extends StatefulWidget {
  final String routeId;

  const EnhancedRouteDetailScreen({
    super.key,
    required this.routeId,
  });

  @override
  State<EnhancedRouteDetailScreen> createState() => _EnhancedRouteDetailScreenState();
}

class _EnhancedRouteDetailScreenState extends State<EnhancedRouteDetailScreen> {
  final TimeEstimationService _timeService = TimeEstimationService();
  RouteSchedule? _route;
  List<BusArrivalInfo> _busArrivals = [];
  RouteStop? _selectedStop;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRouteData();
  }

  Future<void> _loadRouteData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final routeDoc = await FirebaseFirestore.instance
          .collection('routes')
          .doc(widget.routeId)
          .get();

      if (!routeDoc.exists) {
        throw Exception('Route not found');
      }

      final route = RouteSchedule.fromFirestore(routeDoc);

      setState(() {
        _route = route;
        _selectedStop = route.stops.isNotEmpty ? route.stops.first : null;
        _isLoading = false;
      });

      if (_selectedStop != null) {
        _loadBusArrivals();
      }
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _loadBusArrivals() async {
    if (_selectedStop == null) return;

    try {
      final arrivals = await _timeService.getAllBusETAs(
        routeId: widget.routeId,
        stopId: _selectedStop!.stopId,
      );

      setState(() {
        _busArrivals = arrivals;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading bus arrivals: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Route Details')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null || _route == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Route Details')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text('Error loading route'),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _loadRouteData,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Route ${_route!.routeNumber}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.feedback),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => FeedbackScreen(routeId: widget.routeId),
                ),
              );
            },
            tooltip: 'Give Feedback',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await _loadRouteData();
          if (_selectedStop != null) {
            await _loadBusArrivals();
          }
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [

              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Theme.of(context).primaryColor,
                      Theme.of(context).primaryColor.withOpacity(0.7),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Theme.of(context).primaryColor.withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _route!.routeName,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${_route!.origin} → ${_route!.destination}',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildInfoChip(
                            icon: Icons.access_time,
                            label: 'Operating',
                            value: '${_route!.firstBusTime} - ${_route!.lastBusTime}',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildInfoChip(
                            icon: Icons.schedule,
                            label: 'Frequency',
                            value: '${_route!.frequencyMinutes} min',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildInfoChip(
                            icon: Icons.straighten,
                            label: 'Distance',
                            value: '${_route!.totalDistanceKm.toStringAsFixed(1)} km',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                child: Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.payments, color: Theme.of(context).primaryColor),
                            const SizedBox(width: 8),
                            const Text(
                              'Fare Information',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Column(
                              children: [
                                Text(
                                  'Base Fare',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'LKR ${_route!.baseFare.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              height: 40,
                              width: 1,
                              color: Colors.grey[300],
                            ),
                            Column(
                              children: [
                                Text(
                                  'Per Km',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'LKR ${_route!.farePerKm.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.location_on, color: Theme.of(context).primaryColor),
                            const SizedBox(width: 8),
                            const Text(
                              'Select Stop for Bus Arrivals',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<RouteStop>(
                          value: _selectedStop,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                          items: _route!.stops.map((stop) {
                            return DropdownMenuItem(
                              value: stop,
                              child: Text('${stop.sequenceNumber}. ${stop.stopName}'),
                            );
                          }).toList(),
                          onChanged: (stop) {
                            setState(() {
                              _selectedStop = stop;
                              _busArrivals = [];
                            });
                            _loadBusArrivals();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              if (_selectedStop != null) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Upcoming Buses',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _loadBusArrivals,
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Refresh'),
                      ),
                    ],
                  ),
                ),
                if (_busArrivals.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.info_outline, size: 48, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text(
                            'No buses currently active on this route',
                            style: TextStyle(color: Colors.grey[600]),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _busArrivals.length,
                    itemBuilder: (context, index) {
                      final arrivalInfo = _busArrivals[index];
                      return _buildBusArrivalCard(arrivalInfo);
                    },
                  ),
              ],

              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => FeedbackScreen(routeId: widget.routeId),
            ),
          );
        },
        icon: const Icon(Icons.feedback),
        label: const Text('Give Feedback'),
      ),
    );
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBusArrivalCard(BusArrivalInfo arrivalInfo) {
    final bus = arrivalInfo.bus;
    final estimate = arrivalInfo.estimate;

    Color statusColor;
    IconData statusIcon;

    switch (estimate.status) {
      case ArrivalStatus.approaching:
        statusColor = Colors.green;
        statusIcon = Icons.directions_bus;
        break;
      case ArrivalStatus.atStop:
        statusColor = Colors.blue;
        statusIcon = Icons.location_on;
        break;
      case ArrivalStatus.passed:
        statusColor = Colors.grey;
        statusIcon = Icons.check_circle;
        break;
      default:
        statusColor = Colors.orange;
        statusIcon = Icons.help_outline;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(statusIcon, color: statusColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bus.plateNumber,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        estimate.message,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                if (estimate.minutesUntilArrival != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: statusColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${estimate.minutesUntilArrival} min',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildBusInfoItem(
                  icon: Icons.people,
                  label: 'Occupancy',
                  value: bus.occupancyStatus,
                  color: bus.occupancyPercentage > 70 ? Colors.red : Colors.green,
                ),
                _buildBusInfoItem(
                  icon: Icons.speed,
                  label: 'Speed',
                  value: '${bus.speed.toStringAsFixed(0)} km/h',
                ),
                if (estimate.stopsRemaining > 0)
                  _buildBusInfoItem(
                    icon: Icons.location_on,
                    label: 'Stops',
                    value: '${estimate.stopsRemaining}',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBusInfoItem({
    required IconData icon,
    required String label,
    required String value,
    Color? color,
  }) {
    return Column(
      children: [
        Icon(icon, size: 20, color: color ?? Colors.grey[600]),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey[600],
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
