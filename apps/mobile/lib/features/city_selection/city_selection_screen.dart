
import 'package:flutter/material.dart';

class CitySelectionScreen extends StatelessWidget {
  const CitySelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F2E9),
      appBar: AppBar(
        title: const Text('Create Route'),
        backgroundColor: const Color(0xFFF6F2E9),
        foregroundColor: const Color(0xFF234638),
      ),
      body: const Center(
        child: Text(
          'Şehir Seçim Ekranı',
          style: TextStyle(
            fontSize: 22,
            color: Color(0xFF234638),
          ),
        ),
      ),
    );
  }
}
