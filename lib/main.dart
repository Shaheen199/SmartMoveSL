import 'package:flutter/material.dart';
import 'package:smartmovesl/screens/map_screen.dart';

void main() {
  runApp(SmartMoveSL());
}

class SmartMoveSL extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SmartMoveSL',
      home: MapScreen(),
    );
  }
}
