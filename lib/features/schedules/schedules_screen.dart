import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';
import 'package:tosabus_mobile/core/widgets/tosabus_animations.dart';
import 'package:tosabus_mobile/features/routes/routes_service.dart';
import 'package:tosabus_mobile/features/schedules/schedules_service.dart';

class SchedulesScreen extends StatefulWidget {
  const SchedulesScreen({
    super.key,
    this.rutaId = '',
    this.nombreRuta = '',
    this.schedulesService,
    this.routesService,
    this.showAppBar = true,
  });
  final String rutaId;
  final String nombreRuta;
  final SchedulesService? schedulesService;
  final RoutesService? routesService;
  final bool showAppBar;

  @override
  State<SchedulesScreen> createState() => _SchedulesScreenState();
}

class _SchedulesScreenState extends State<SchedulesScreen> {
  late final SchedulesService _service;
  late final RoutesService _routesService;
  List<Map<String, dynamic>> _horarios = const [];
  bool _cargando = true;
  bool _fechaExpandida = false;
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
        backgroundColor: widget.showAppBar ? null : Colors.transparent,
        appBar: widget.showAppBar ? AppBar(title: Text(titulo)) : null,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      backgroundColor: widget.showAppBar ? null : Colors.transparent,
      appBar: widget.showAppBar ? AppBar(title: Text(titulo)) : null,
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          if (_fechaExpandida) {
            setState(() => _fechaExpandida = false);
          }
        },
        child: Stack(
          children: [
            Padding(
              padding: EdgeInsets.only(top: widget.showAppBar ? 58 : 64),
              child: _horarios.isEmpty
                  ? const Center(child: Text('No hay horarios disponibles'))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      itemCount: _horarios.length,
                      itemBuilder: (context, index) {
                        final h = _horarios[index];
                        final horaSalida =
                            (h['horaSalida'] ?? h['hora_salida'] ?? '')
                                .toString();
                        final horaLlegada =
                            (h['horaLlegada'] ?? h['hora_llegada'] ?? '')
                                .toString();
                        final rutaNombre = (h['nombreRuta'] ?? '').toString();
                        final diasTexto = _formatearDias(h['diasSemana']);
                        final tituloHora = horaLlegada.isNotEmpty
                            ? '$horaSalida - $horaLlegada'
                            : 'Salida: $horaSalida';

                        return TosabusFadeSlideIn(
                          delayMs: index * 45,
                          child: Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              leading: const TosabusSquircleIcon(
                                icon: Icons.access_time,
                              ),
                              title: Text(
                                '$rutaNombre · $tituloHora',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text('$diasTexto · Fecha: $_fecha'),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            if (!widget.showAppBar)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 76,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.0, 0.55, 1.0],
                        colors: [
                          TosabusColors.blanco,
                          TosabusColors.blanco.withValues(alpha: 0.88),
                          TosabusColors.blanco.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              top: 12,
              right: 16,
              child: SafeArea(
                bottom: false,
                child: TosabusScaleTap(
                  onTap: () {
                    if (!_fechaExpandida) {
                      setState(() => _fechaExpandida = true);
                    } else {
                      _cambiarFecha();
                    }
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    height: 42,
                    padding: EdgeInsets.symmetric(
                      horizontal: _fechaExpandida ? 14 : 10,
                    ),
                    decoration: BoxDecoration(
                      color: TosabusColors.blanco,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: TosabusColors.verdeTosaBus,
                        width: 1.4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: AnimatedSize(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.centerRight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_fechaExpandida) ...[
                            Text(
                              _fecha,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: TosabusColors.carbonVerdoso,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Cambiar',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: TosabusColors.verdeTosaBus,
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          const Icon(
                            Icons.calendar_month_outlined,
                            size: 20,
                            color: TosabusColors.verdeTosaBus,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}