import 'package:flutter/material.dart';

import '../core/theme/tosabus_colors.dart';
import '../core/theme/tosabus_theme.dart';

class TosabusApp extends StatelessWidget {
  const TosabusApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TosaBus',
      debugShowCheckedModeBanner: false,
      theme: tosabusTheme(),
      home: const TosabusHome(),
    );
  }
}

class TosabusHome extends StatelessWidget {
  const TosabusHome({super.key});
  @override
  Widget build(BuildContext context) {
    final theme = tosabusTheme();
    return Scaffold(
      appBar: AppBar(title: const Text('TosaBus'), centerTitle: true, backgroundColor: TosabusColors.verdeTosaBus, foregroundColor: TosabusColors.blanco),
      body: const _TabsBody(),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(icon: Icon(Icons.directions_bus), label: 'Rutas'),
          BottomNavigationBarItem(icon: Icon(Icons.access_time), label: 'Horarios'),
          BottomNavigationBarItem(icon: Icon(Icons.payment), label: 'Tarifas'),
        ],
        currentIndex: _tabIndex,
        onTap: (index) {},
        selectedItemColor: theme.colorScheme.primary,
        unselectedItemColor: TosabusColors.carbonVerdoso,
        showSelectedLabels: true,
        showUnselectedLabels: true,
      ),
    );
  }
  int get _tabIndex => 0;
}

class _TabsBody extends StatelessWidget {
  const _TabsBody();
  @override
  Widget build(BuildContext context) => const RoutesScreen();
}