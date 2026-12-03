import 'package:flutter/material.dart';

import '../core/theme/tosabus_colors.dart';
import '../features/bookings/booking_screen.dart';
import '../features/trips/trips_search_screen.dart';

/// Raíz de la aplicación TosaBus (T-09, T-14, T-15).
/// Tema visual definido con tokens de color T-02 (RNF-07).
/// Se usa [TosabusColors] directamente para evitar conflictos de ThemeData
/// entre package:flutter/material.dart y package:material_ui.
class TosabusApp extends StatelessWidget {
  const TosabusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TosaBus',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        colorScheme: ColorScheme.light(
          primary: TosabusColors.verdeTosaBus,
          onPrimary: TosabusColors.blanco,
          secondary: TosabusColors.dorado,
          onSecondary: TosabusColors.carbonVerdoso,
          tertiary: TosabusColors.azulCielo,
          onTertiary: TosabusColors.blanco,
          surface: TosabusColors.blanco,
          onSurface: TosabusColors.carbonVerdoso,
          error: TosabusColors.rojo,
          onError: TosabusColors.blanco,
          outline: TosabusColors.grisBorde,
        ),
        scaffoldBackgroundColor: TosabusColors.cremaVerdoso,
        useMaterial3: true,
        fontFamilyFallback: const <String>['System UI', 'sans-serif'],
        appBarTheme: AppBarThemeData(
          backgroundColor: TosabusColors.verdeTosaBus,
          foregroundColor: TosabusColors.blanco,
          titleTextStyle: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 20,
            fontWeight: FontWeight.w500,
            color: TosabusColors.blanco,
          ),
          iconTheme: const IconThemeData(color: TosabusColors.blanco),
          elevation: 0,
          centerTitle: false,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: TosabusColors.verdeTosaBus,
            foregroundColor: TosabusColors.blanco,
            disabledBackgroundColor: TosabusColors.grisBorde,
            disabledForegroundColor: TosabusColors.grisMusgo,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: TosabusColors.verdeBosque,
            textStyle: const TextStyle(fontFamily: 'Inter'),
          ),
        ),
        cardTheme: CardThemeData(
          color: TosabusColors.blanco,
          surfaceTintColor: TosabusColors.blanco,
          elevation: 1,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: TosabusColors.grisBorde),
          ),
        ),
        inputDecorationTheme: InputDecorationThemeData(
          filled: true,
          fillColor: TosabusColors.blanco,
          hintStyle: const TextStyle(color: TosabusColors.grisMusgo),
          labelStyle: const TextStyle(color: TosabusColors.grisMusgo),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: TosabusColors.grisBorde),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: TosabusColors.grisBorde),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: TosabusColors.grisBorde, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: TosabusColors.rojo),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: TosabusColors.rojo, width: 2),
          ),
          contentPadding: const EdgeInsets.all(16),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: TosabusColors.verdeExito,
          contentTextStyle: const TextStyle(
            fontFamily: 'Inter',
            color: TosabusColors.blanco,
          ),
          actionTextColor: TosabusColors.dorado,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: TosabusColors.blanco,
          selectedColor: TosabusColors.verdeExito,
          checkmarkColor: TosabusColors.blanco,
          side: const BorderSide(color: TosabusColors.grisBorde),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          labelStyle: const TextStyle(
            fontFamily: 'Inter',
            color: TosabusColors.carbonVerdoso,
          ),
        ),
        iconTheme: const IconThemeData(color: TosabusColors.verdeTosaBus),
        primaryIconTheme: const IconThemeData(color: TosabusColors.verdeTosaBus),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(
            fontFamily: 'Inter',
            color: TosabusColors.carbonVerdoso,
          ),
          bodyMedium: TextStyle(
            fontFamily: 'Inter',
            color: TosabusColors.carbonVerdoso,
          ),
          bodySmall: TextStyle(
            fontFamily: 'Inter',
            color: TosabusColors.grisMusgo,
          ),
          titleLarge: TextStyle(
            fontFamily: 'Inter',
            color: TosabusColors.carbonVerdoso,
          ),
          titleMedium: TextStyle(
            fontFamily: 'Inter',
            color: TosabusColors.carbonVerdoso,
          ),
          titleSmall: TextStyle(
            fontFamily: 'Inter',
            color: TosabusColors.grisMusgo,
          ),
        ),
      ),
      home: const TosabusHome(),
    );
  }
}

/// Página principal con pestañas para Búsqueda de Viajes y Reserva de Asientos.
class TosabusHome extends StatefulWidget {
  const TosabusHome({super.key});

  @override
  State<TosabusHome> createState() => _TosabusHomeState();
}

class _TosabusHomeState extends State<TosabusHome> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final tabs = const <BottomNavigationBarItem>[
      BottomNavigationBarItem(
        icon: Icon(Icons.directions_bus),
        label: 'Buscar Viajes',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.confirmation_number),
        label: 'Reservar',
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('TosaBus'),
        centerTitle: true,
        backgroundColor: TosabusColors.verdeTosaBus,
        foregroundColor: TosabusColors.blanco,
      ),
      body: _TabsBody(index: _tabIndex),
      bottomNavigationBar: BottomNavigationBar(
        items: tabs,
        currentIndex: _tabIndex,
        onTap: (index) => setState(() => _tabIndex = index),
        selectedItemColor: TosabusColors.verdeTosaBus,
        unselectedItemColor: TosabusColors.carbonVerdoso,
        showSelectedLabels: true,
        showUnselectedLabels: true,
      ),
    );
  }
}

/// Cuerpo que muestra la pestaña activa.
class _TabsBody extends StatelessWidget {
  final int index;

  const _TabsBody({required this.index});

  @override
  Widget build(BuildContext context) {
    switch (index) {
      case 0:
        return const TripsSearchScreen();
      case 1:
        return const BookingScreen(
          journeyId: 'viaje-demo-1',
          passengerId: 'pasajero-demo-1',
        );
      default:
        return const TripsSearchScreen();
    }
  }
}
