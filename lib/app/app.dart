import 'package:material_ui/material_ui.dart';

import '../core/theme/tosabus_colors.dart';
import '../core/theme/tosabus_theme.dart';
import '../features/bookings/booking_screen.dart';
import '../features/bookings/ticket_history_screen.dart';
import '../features/bookings/validate_qr_screen.dart';
import '../features/fares/fares_screen.dart';
import '../features/routes/routes_screen.dart';
import '../features/schedules/schedules_screen.dart';
import '../features/tracking/bus_map_screen.dart';
import '../features/trips/driver_trip_screen.dart';
import '../features/trips/trips_search_screen.dart';

/// Raíz de la aplicación TosaBus (T-02, T-09, T-14, T-15).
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

/// Página principal con pestañas unificadas de Rutas, Horarios, Tarifas,
/// Búsqueda de Viajes y Reservas (T-09, T-14, T-15).
class TosabusHome extends StatefulWidget {
  const TosabusHome({super.key});

  @override
  State<TosabusHome> createState() => _TosabusHomeState();
}

class _TosabusHomeState extends State<TosabusHome> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    const tabs = <BottomNavigationBarItem>[
      BottomNavigationBarItem(icon: Icon(Icons.route), label: 'Rutas'),
      BottomNavigationBarItem(icon: Icon(Icons.access_time), label: 'Horarios'),
      BottomNavigationBarItem(icon: Icon(Icons.payments), label: 'Tarifas'),
      BottomNavigationBarItem(
        icon: Icon(Icons.directions_bus),
        label: 'Viajes',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.confirmation_number),
        label: 'Reservar',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.receipt_long),
        label: 'Boletos',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.qr_code_scanner),
        label: 'Validar QR',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.play_circle_outline),
        label: 'Mi viaje',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.map),
        label: 'Mapa',
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('TosaBus'), centerTitle: true),
      body: _TabsBody(index: _tabIndex),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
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

class _TabsBody extends StatelessWidget {
  final int index;

  const _TabsBody({required this.index});

  @override
  Widget build(BuildContext context) {
    switch (index) {
      case 0:
        return RoutesScreen();
      case 1:
        return SchedulesScreen();
      case 2:
        return FaresScreen();
      case 3:
        return const TripsSearchScreen();
      case 4:
        return const BookingScreen(
          journeyId: 'viaje-demo-1',
          passengerId: 'pasajero-demo-1',
        );
      case 5:
        return const TicketHistoryScreen(
          passengerId: 'pasajero-demo-1',
        );
      case 6:
        return const ValidateQrScreen(
          driverId: 'conductor-demo-1',
          initialJourneyId: 'viaje-demo-1',
        );
      case 7:
        return const DriverTripScreen(
          tripId: 'viaje-demo-1',
        );
      case 8:
        return const BusMapScreen(
          tripId: 'viaje-demo-1',
          routeId: 'ruta-demo-1',
        );
      default:
        return RoutesScreen();
    }
  }
}
