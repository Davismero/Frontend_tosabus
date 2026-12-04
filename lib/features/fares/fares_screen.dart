import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';
import 'package:tosabus_mobile/features/fares/fares_service.dart';

class FaresScreen extends StatefulWidget {
  const FaresScreen({
    super.key,
    this.rutaId = '',
    this.nombreRuta = '',
  });
  final String rutaId;
  final String nombreRuta;

  @override
  State<FaresScreen> createState() => _FaresScreenState();
}

class _FaresScreenState extends State<FaresScreen> {
  late final FaresService _service;
  late List<dynamic> _tarifas;
  dynamic _precioTramo;
  bool _cargando = true;
  String _fecha = '';
  String _origenId = '';
  String _destinoId = '';

  @override
  void initState() {
    super.initState();
    _service = FaresService();
    _fecha = '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}';
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() => _cargando = true);
    try {
      final lista = await _service.list(rutaId: widget.rutaId);
      setState(() => _tarifas = lista);
      if (_tarifas.isNotEmpty) {
        final primera = _tarifas.first;
        _origenId = primera['paradaOrigenId'] ?? '';
        _destinoId = primera['paradaDestinoId'] ?? '';
      }
      await _consultarPrecioTramo();
    } catch (e) {
      setState(() => _tarifas = []); _precioTramo = null;
    } finally {
      setState(() => _cargando = false);
    }
  }

  Future<void> _consultarPrecioTramo() async {
    if (_origenId.isEmpty || _destinoId.isEmpty) return;
    try {
      final p = await _service.precioTramo(rutaId: widget.rutaId, origenId: _origenId, destinoId: _destinoId, fecha: _fecha);
      setState(() => _precioTramo = p.isNotEmpty ? p.first : null);
    } catch (e) {
      setState(() => _precioTramo = null);
    }
  }

  Future<void> _cambiarFecha() async {
    final picked = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime.now().subtract(const Duration(days: 365)), lastDate: DateTime.now().add(const Duration(days: 30)));
    if (picked != null) {
      setState(() {
        _fecha = '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
        _consultarPrecioTramo();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(title: Text('Tarifas - ${widget.nombreRuta}'), actions: [IconButton(icon: Icon(Icons.calendar_today), onPressed: _cambiarFecha)]),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_precioTramo != null) ...[
              Card(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Precio por tramo (RF-07)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      SizedBox(height: 8),
                      Text('Origen: $_origenId'),
                      Text('Destino: $_destinoId'),
                      Text('Fecha: $_fecha'),
                      Divider(),
                      Text('Precio: ${_precioTramo['precio']} ${_precioTramo['moneda'] ?? 'USD'}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
            Text('Tarifas por ruta', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            SizedBox(height: 8),
            if (_tarifas.isEmpty)
              Text('No hay tarifas disponibles')
            else
              ListView.builder(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                itemCount: _tarifas.length,
                itemBuilder: (context, index) {
                  final t = _tarifas[index];
                  return Card(
                    child: ListTile(
                      title: Text('Tarifa ${t['id'] ?? ''}'),
                      subtitle: Text('Precio: ${t['precio'] ?? ''} ${t['moneda'] ?? ''}'),
                      trailing: t['vigente'] == true
                          ? const Icon(
                              Icons.check_circle,
                              color: TosabusColors.verdeExito,
                            )
                          : const Icon(
                              Icons.lock_clock,
                              color: TosabusColors.grisMusgo,
                            ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
