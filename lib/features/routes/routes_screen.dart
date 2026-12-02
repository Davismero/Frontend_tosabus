import 'package:flutter/material.dart';
import 'package:tosabus_mobile/core/theme/tosabus_theme.dart';
import 'package:tosabus_mobile/features/routes/routes_service.dart';

class RoutesScreen extends StatefulWidget {
  const RoutesScreen({super.key});
  @override
  State<RoutesScreen> createState() => _RoutesScreenState();
}

class _RoutesScreenState extends State<RoutesScreen> {
  late final RoutesService _service;
  late List<dynamic> _rutas;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _service = RoutesService();
    _cargarRutas();
  }

  Future<void> _cargarRutas() async {
    setState(() => _cargando = true);
    try {
      final lista = await _service.list();
      setState(() => _rutas = lista);
    } catch (e) {
      setState(() => _rutas = []);
    } finally {
      setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_rutas.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text('Rutas')),
        body: Center(child: Text('No hay rutas disponibles')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text('Rutas')),
      body: ListView.builder(
        itemCount: _rutas.length,
        itemBuilder: (context, index) {
          final ruta = _rutas[index];
          final id = ruta['id'] ?? '';
          final nombre = ruta['nombre'] ?? 'Ruta $index';
          final origen = ruta['origen'] ?? '';
          final destino = ruta['destino'] ?? '';
          return ListTile(
            leading: Icon(Icons.directions_bus),
            title: Text(nombre),
            subtitle: Text('De: $origen a: $destino'),
            onTap: () => _verParadas(context, id),
          );
        },
      ),
    );
  }

  Future<void> _verParadas(BuildContext context, String rutaId) async {
    final service = RoutesService();
    final paradas = await service.stops(rutaId);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Paradas de la ruta'),
        content: SingleChildScrollView(
          child: ListView.builder(
            itemCount: paradas.length,
            itemBuilder: (context, i) {
              final p = paradas[i];
              return ListTile(
                title: Text(p['nombre'] ?? 'Parada'),
                subtitle: Text('Orden: ${p['orden'] ?? ''}'),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cerrar'),
          ),
        ],
      ),
    );
  }
}