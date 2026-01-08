import 'package:flutter/material.dart';
import '../models/bus_route.dart';

class SearchScreen extends StatefulWidget {
  final List<BusRoute> busRoutes;

  const SearchScreen({Key? key, required this.busRoutes}) : super(key: key);

  @override
  _SearchScreenState createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String? _from;
  String? _to;
  List<BusRoute> _filteredRoutes = [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Search Routes')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              decoration: const InputDecoration(labelText: 'From'),
              onChanged: (value) => _from = value,
            ),
            TextField(
              decoration: const InputDecoration(labelText: 'To'),
              onChanged: (value) => _to = value,
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _filteredRoutes = widget.busRoutes;
                });
              },
              child: const Text('Search'),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: _filteredRoutes.length,
                itemBuilder: (context, index) {
                  var route = _filteredRoutes[index];
                  return ListTile(
                    title: Text(route.name),
                    onTap: () {
                      Navigator.pop(context, route);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
