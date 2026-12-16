import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';
import 'package:tosabus_mobile/core/widgets/tosabus_animations.dart';
import 'package:tosabus_mobile/features/fares/fares_service.dart';
import 'package:tosabus_mobile/features/routes/routes_service.dart';

class FaresScreen extends StatefulWidget {
  const FaresScreen({
    super.key,
    this.rutaId = '',
    this.nombreRuta = '',
    this.faresService,
    this.routesService,
    this.showAppBar = true,
  });
  final String rutaId;
  final String nombreRuta;
  final FaresService? faresService;
  final RoutesService? routesService;
  final bool showAppBar;

  @override
  State<FaresScreen> createState() => _FaresScreenState();
}

class _FaresScreenState extends State<FaresScreen> {
  late final FaresService _service;
  late final RoutesService _routesService;
  List<Map<String, dynamic>> _tarifas = const [];
  final Map<String, String> _nombresParadas = {};
  dynamic _precioTramo;
  bool _cargando = true;
  String _fecha = '';
  String _origenId = '';
  String _destinoId = '';

  @override
  void initState() {
    super.initState();
    _service = widget.faresService ?? FaresService();
    _routesService = widget.routesService ?? RoutesService();
    _fecha =
        '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}';
    _cargarDatos();
  }

  Future<void> _cargarParadasDeRuta(String rutaId) async {
    try {
      final paradas = await _routesService.stops(rutaId);
      for (final p in paradas) {
        if (p is Map) {
          final id = p['id']?.toString() ?? '';
          final nombre = p['nombre']?.toString() ?? '';
          if (id.isNotEmpty && nombre.isNotEmpty) {
            _nombresParadas[id] = nombre;
          }
        }
      }
    } catch (_) {
      // Mantiene IDs de respaldo si no hay paradas.
    }
  }

  Future<void> _cargarDatos() async {
    setState(() => _cargando = true);
    try {
      final acumulados = <Map<String, dynamic>>[];
      if (widget.rutaId.isNotEmpty) {
        await _cargarParadasDeRuta(widget.rutaId);
        final lista = await _service.list(rutaId: widget.rutaId);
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
        if (acumulados.isNotEmpty) {
          final primera = acumulados.first;
          _origenId = (primera['paradaOrigenId'] ?? '').toString();
          _destinoId = (primera['paradaDestinoId'] ?? '').toString();
        }
      } else {
        final rutas = await _routesService.list();
        for (final r in rutas) {
          if (r is! Map) continue;
          final rId = r['id']?.toString() ?? '';
          final rNombre = r['nombre']?.toString() ?? 'Ruta';
          if (rId.isEmpty) continue;
          await _cargarParadasDeRuta(rId);
          try {
            final lista = await _service.list(rutaId: rId);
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
        _tarifas = acumulados;
        _cargando = false;
      });
      if (widget.rutaId.isNotEmpty) {
        await _consultarPrecioTramo();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _tarifas = const [];
        _precioTramo = null;
        _cargando = false;
      });
    }
  }

  Future<void> _consultarPrecioTramo() async {
    if (_origenId.isEmpty || _destinoId.isEmpty || widget.rutaId.isEmpty) {
      return;
    }
    try {
      final p = await _service.precioTramo(
        rutaId: widget.rutaId,
        origenId: _origenId,
        destinoId: _destinoId,
        fecha: _fecha,
      );
      if (!mounted) return;
      setState(() => _precioTramo = p.isNotEmpty ? p.first : null);
    } catch (_) {
      if (!mounted) return;
      setState(() => _precioTramo = null);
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
      await _consultarPrecioTramo();
    }
  }

  @override
  Widget build(BuildContext context) {
    final titulo = widget.nombreRuta.isNotEmpty
        ? 'Tarifas - ${widget.nombreRuta}'
        : 'Tarifas de pasajes';

    if (_cargando) {
      return Scaffold(
        backgroundColor: widget.showAppBar ? null : Colors.transparent,
        appBar: widget.showAppBar ? AppBar(title: Text(titulo)) : null,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      backgroundColor: widget.showAppBar ? null : Colors.transparent,
      appBar: widget.showAppBar
          ? AppBar(
              title: Text(titulo),
              actions: [
                IconButton(
                  icon: const Icon(Icons.calendar_today),
                  onPressed: _cambiarFecha,
                ),
              ],
            )
          : null,
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          widget.showAppBar ? 16 : 68,
          16,
          16,
        ),
        child: TosabusFadeSlideIn(
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_precioTramo != null) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Precio por tramo',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('Origen: ${_nombresParadas[_origenId] ?? _origenId}'),
                      Text('Destino: ${_nombresParadas[_destinoId] ?? _destinoId}'),
                      Text('Fecha: $_fecha'),
                      const Divider(),
                      Text(
                        'Precio: \$${_precioTramo['precio']} ${_precioTramo['moneda'] ?? 'USD'}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: TosabusColors.verdeTosaBus,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
            const Text(
              'Tarifas vigentes por ruta',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            if (_tarifas.isEmpty)
              const Text('No hay tarifas disponibles')
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _tarifas.length,
                itemBuilder: (context, index) {
                  final t = _tarifas[index];
                  final orig =
                      _nombresParadas[t['paradaOrigenId']] ?? 'Origen';
                  final dest =
                      _nombresParadas[t['paradaDestinoId']] ?? 'Destino';
                  final rutaNombre = (t['nombreRuta'] ?? '').toString();
                  final precio = t['precio'] ?? '';
                  final moneda = t['moneda'] ?? 'USD';
                  final activa = t['activa'] == true || t['vigente'] == true;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      title: Text(
                        rutaNombre.isNotEmpty
                            ? '$rutaNombre (\$$precio $moneda)'
                            : '\$$precio $moneda',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text('$orig → $dest'),
                      trailing: Icon(
                        activa ? Icons.check_circle : Icons.lock_clock,
                        color: activa
                            ? TosabusColors.verdeExito
                            : TosabusColors.grisMusgo,
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
        ),
      ),
    );
  }
}
