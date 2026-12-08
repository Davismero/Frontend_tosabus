import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';
import 'package:tosabus_mobile/features/routes/routes_service.dart';
import 'package:tosabus_mobile/features/schedules/schedules_service.dart';

class SchedulesScreen extends StatefulWidget {
  const SchedulesScreen({
    super.key,
    this.rutaId = '',
    this.nombreRuta = '',
    this.schedulesService,
    this.routesService,
  });
  final String rutaId;
  final String nombreRuta;
  final SchedulesService? schedulesService;
  final RoutesService? routesService;

  @override
  State<SchedulesScreen> createState() => _SchedulesScreenState();
}

class _SchedulesScreenState extends State<SchedulesScreen> {
  late final SchedulesService _service;
  late final RoutesService _routesService;
  List<Map<String, dynamic>> _horarios = const [];
  bool _cargando = true;
  String _fecha = '';

  @override
  void initState() {
    super.initState();
    _service = widget.schedulesService ?? SchedulesService();
    _routesService = widget.routesService ?? RoutesService();
    _fecha =
        '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}';
    _cargarHorarios();
  }

  Future<void> _cargarHorarios() async {
    setState(() => _cargando = true);
    try {
      final acumulados = <Map<String, dynamic>>[];
      if (widget.rutaId.isNotEmpty) {
        final lista = await _service.list(rutaId: widget.rutaId, fecha: _fecha);
        for (final item in lista) {
          if (item is Map) {
            acumulados.add({
              ...Map<String, dynamic>.from(item),
              'nombreRuta': widget.nombreRuta.isNotEmpty
                  ? widget.nombreRuta
                  : 'Ruta',
            });
          }
        }
      } else {
        final rutas = await _routesService.list();
        for (final r in rutas) {
          if (r is! Map) continue;
          final rId = r['id']?.toString() ?? '';
          final rNombre = r['nombre']?.toString() ?? 'Ruta';
          if (rId.isEmpty) continue;
          try {
            final lista = await _service.list(rutaId: rId, fecha: _fecha);
            for (final item in lista) {
              if (item is Map) {
                acumulados.add({
                  ...Map<String, dynamic>.from(item),
                  'nombreRuta': rNombre,
                });
              }
            }
          } catch (_) {
            // Continúa con las demás rutas.
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _horarios = acumulados;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _horarios = const [];
        _cargando = false;
      });
    }
  }

  Future<void> _cambiarFecha() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() {
        _fecha =
            '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      });
      await _cargarHorarios();
    }
  }

  String _formatearDias(dynamic dias) {
    if (dias is List && dias.length == 7) return 'Todos los días';
    if (dias is List && dias.isNotEmpty) {
      const nombres = {1: 'Lun', 2: 'Mar', 3: 'Mié', 4: 'Jue', 5: 'Vie', 6: 'Sáb', 7: 'Dom'};
      return dias.map((d) => nombres[d] ?? d.toString()).join(', ');
    }
    return 'Todos los días';
  }

  @override
  Widget build(BuildContext context) {
    final titulo = widget.nombreRuta.isNotEmpty
        ? 'Horarios - ${widget.nombreRuta}'
        : 'Horarios de buses';

    if (_cargando) {
      return Scaffold(
        appBar: AppBar(title: Text(titulo)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(titulo),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today),
            tooltip: 'Cambiar fecha ($_fecha)',
            onPressed: _cambiarFecha,
          ),
        ],
      ),
      body: _horarios.isEmpty
          ? const Center(child: Text('No hay horarios disponibles'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _horarios.length,
              itemBuilder: (context, index) {
                final h = _horarios[index];
                final horaSalida =
                    (h['horaSalida'] ?? h['hora_salida'] ?? '').toString();
                final horaLlegada =
                    (h['horaLlegada'] ?? h['hora_llegada'] ?? '').toString();
                final rutaNombre = (h['nombreRuta'] ?? '').toString();
                final diasTexto = _formatearDias(h['diasSemana']);
                final tituloHora = horaLlegada.isNotEmpty
                    ? '$horaSalida - $horaLlegada'
                    : 'Salida: $horaSalida';

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: const Icon(
                      Icons.access_time,
                      color: TosabusColors.verdeTosaBus,
                    ),
                    title: Text(
                      '$rutaNombre · $tituloHora',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text('$diasTexto · Fecha: $_fecha'),
                  ),
                );
              },
            ),
    );
  }
}