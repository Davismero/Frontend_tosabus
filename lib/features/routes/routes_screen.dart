import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';
import 'package:tosabus_mobile/features/fares/fares_screen.dart';
import 'package:tosabus_mobile/features/routes/routes_service.dart';
import 'package:tosabus_mobile/features/schedules/schedules_screen.dart';

/// Pantalla de rutas con acordeón desplegable para paradas, horarios y tarifas (T-09, RF-05).
class RoutesScreen extends StatefulWidget {
  const RoutesScreen({super.key, this.routesService});

  final RoutesService? routesService;

  @override
  State<RoutesScreen> createState() => _RoutesScreenState();
}

class _RoutesScreenState extends State<RoutesScreen> {
  late final RoutesService _service;
  List<dynamic> _rutas = const [];
  final Map<String, List<dynamic>> _paradasPorRuta = {};
  final Set<String> _cargandoParadas = {};
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _service = widget.routesService ?? RoutesService();
    _cargarRutas();
  }

  Future<void> _cargarRutas() async {
    setState(() => _cargando = true);
    try {
      final lista = await _service.list();
      if (!mounted) return;
      setState(() {
        _rutas = lista;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _rutas = const [];
        _cargando = false;
      });
    }
  }

  Future<void> _cargarParadas(String rutaId) async {
    if (rutaId.isEmpty ||
        _paradasPorRuta.containsKey(rutaId) ||
        _cargandoParadas.contains(rutaId)) {
      return;
    }

    setState(() => _cargandoParadas.add(rutaId));
    try {
      final paradas = await _service.stops(rutaId);
      if (!mounted) return;
      setState(() {
        _paradasPorRuta[rutaId] = paradas;
        _cargandoParadas.remove(rutaId);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _paradasPorRuta[rutaId] = const [];
        _cargandoParadas.remove(rutaId);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_rutas.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Rutas')),
        body: const Center(child: Text('No hay rutas disponibles')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Rutas')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _rutas.length,
        itemBuilder: (context, index) {
          final ruta = Map<String, dynamic>.from(_rutas[index] as Map);
          final id = (ruta['id'] as String?) ?? '';
          final nombre = (ruta['nombre'] as String?) ?? 'Ruta ${index + 1}';
          final origen = (ruta['origen'] as String?) ?? '';
          final destino = (ruta['destino'] as String?) ?? '';
          final paradas = _paradasPorRuta[id];
          final cargandoParadas = _cargandoParadas.contains(id);

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ExpansionTile(
              leading: const Icon(
                Icons.directions_bus,
                color: TosabusColors.verdeTosaBus,
              ),
              title: Text(
                nombre,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: TosabusColors.carbonVerdoso,
                ),
              ),
              subtitle: Text(
                'De $origen a $destino',
                style: const TextStyle(color: TosabusColors.grisMusgo),
              ),
              onExpansionChanged: (expandido) {
                if (expandido) {
                  _cargarParadas(id);
                }
              },
              children: [
                if (cargandoParadas)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (paradas == null || paradas.isEmpty)
                  const ListTile(
                    title: Text(
                      'No hay paradas registradas para esta ruta',
                      style: TextStyle(color: TosabusColors.grisMusgo),
                    ),
                  )
                else
                  ...paradas.map((item) {
                    final p = Map<String, dynamic>.from(item as Map);
                    return ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.location_on_outlined,
                        color: TosabusColors.azulCielo,
                        size: 20,
                      ),
                      title: Text((p['nombre'] as String?) ?? 'Parada'),
                      subtitle: Text('Orden: ${p['orden'] ?? ''}'),
                    );
                  }),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: id.isEmpty
                              ? null
                              : () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => SchedulesScreen(
                                        rutaId: id,
                                        nombreRuta: nombre,
                                      ),
                                    ),
                                  );
                                },
                          icon: const Icon(Icons.access_time, size: 18),
                          label: const Text('Horarios'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: id.isEmpty
                              ? null
                              : () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => FaresScreen(
                                        rutaId: id,
                                        nombreRuta: nombre,
                                      ),
                                    ),
                                  );
                                },
                          icon: const Icon(Icons.payments, size: 18),
                          label: const Text('Tarifas'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
