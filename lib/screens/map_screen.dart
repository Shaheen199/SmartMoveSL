import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:async'; // For Timer

// Bus Route Model
class BusRoute {
  final String id;
  final String name;
  final List<LatLng> stops;

  BusRoute({required this.id, required this.name, required this.stops});
}

// Bus Model
class Bus {
  String id;
  String routeId;
  LatLng position;

  Bus({required this.id, required this.routeId, required this.position});
}

class MapScreen extends StatefulWidget {
  @override
  _MapScreenState createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  LatLng _center = LatLng(6.9271, 79.8612); // Colombo, Sri Lanka

  // Sample Bus Routes
  final List<BusRoute> busRoutes = [
    BusRoute(
      id: '1',
      name: 'Colombo to Galle',
      stops: [
        LatLng(6.9271, 79.8612), // Colombo
        LatLng(6.8231, 79.8861), // Stop 1
        LatLng(6.0535, 80.2210), // Galle
      ],
    ),
    BusRoute(
      id: '2',
      name: 'Colombo to Kandy',
      stops: [
        LatLng(6.9271, 79.8612), // Colombo
        LatLng(7.2906, 80.6337), // Kandy
      ],
    ),
  ];

  // Simulated Buses
  List<Bus> buses = [
    Bus(id: 'bus1', routeId: '1', position: LatLng(6.9271, 79.8612)),
    Bus(id: 'bus2', routeId: '2', position: LatLng(6.9271, 79.8612)),
  ];

  @override
  void initState() {
    super.initState();
    // Simulate bus movement
    Timer.periodic(Duration(seconds: 3), (timer) {
      if (mounted) {
        setState(() {
          for (var bus in buses) {
            var route = busRoutes.firstWhere(
              (route) => route.id == bus.routeId,
            );
            var currentIndex = route.stops.indexOf(bus.position);
            if (currentIndex + 1 < route.stops.length) {
              bus.position = route.stops[currentIndex + 1];
            }
          }
        });
      }
    });
  }

  // Search Screen Dialog
  Future<BusRoute?> _navigateToSearchScreen(BuildContext context) async {
    return await showDialog<BusRoute>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Search Routes'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(decoration: InputDecoration(labelText: 'From')),
              TextField(decoration: InputDecoration(labelText: 'To')),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(
                  context,
                ).pop(busRoutes.isNotEmpty ? busRoutes[0] : null);
              },
              child: Text('Search'),
            ),
          ],
        );
      },
    );
  }

  // Feedback Screen Dialog
  void _navigateToFeedbackScreen(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Feedback'),
          content: TextField(
            decoration: InputDecoration(labelText: 'Your Feedback'),
            maxLines: 5,
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Thank you for your feedback!')),
                );
              },
              child: Text('Submit'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SmartMoveSL - Map')),
      body: FlutterMap(
        options: MapOptions(center: _center, zoom: 12.0),
        children: [
          TileLayer(
            urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
            subdomains: ['a', 'b', 'c'],
            userAgentPackageName: 'com.example.smartmovesl',
          ),
          // Draw Bus Routes
          ...busRoutes.map(
            (route) => PolylineLayer(
              polylines: [
                Polyline(
                  points: route.stops,
                  color: Colors.blue,
                  strokeWidth: 4.0,
                ),
              ],
            ),
          ),
          // Markers for Bus Stops and Buses
          MarkerLayer(
            markers: [
              // Bus Markers
              ...buses.map(
                (bus) => Marker(
                  point: bus.position,
                  width: 40,
                  height: 40,
                  child: const Icon(
                    Icons.directions_bus,
                    color: Colors.orange,
                    size: 40,
                  ),
                ),
              ),
              // Bus Stop Markers
              ...busRoutes.expand(
                (route) => route.stops.map(
                  (stop) => Marker(
                    point: stop,
                    width: 30,
                    height: 30,
                    child: const Icon(
                      Icons.location_on,
                      color: Colors.green,
                      size: 30,
                    ),
                  ),
                ),
              ),
              // Center Marker
              Marker(
                point: _center,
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
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            onPressed: () async {
              var selectedRoute = await _navigateToSearchScreen(context);
              if (selectedRoute != null) {
                setState(() {
                  _center = selectedRoute.stops[0];
                });
              }
            },
            child: const Icon(Icons.search),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            onPressed: () {
              _navigateToFeedbackScreen(context);
            },
            child: const Icon(Icons.feedback),
          ),
        ],
      ),
    );
  }
}
