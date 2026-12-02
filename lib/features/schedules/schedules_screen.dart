import 'package:flutter/material.dart';
import 'package:tosabus_mobile/core/theme/tosabus_theme.dart';
import 'package:tosabus_mobile/features/schedules/schedules_service.dart';

class SchedulesScreen extends StatefulWidget {
  const SchedulesScreen({super.key, required this.rutaId, required this.nombreRuta});
  final String rutaId;
  final String nombreRuta;
  @override
  State<SchedulesScreen> createState() => _SchedulesScreenState();
}

class _SchedulesScreenState extends State<SchedulesScreen> {
  late final SchedulesService _service;
  late List<dynamic> _horarios;
  bool _cargando = true;
  String _fecha = '';

  @override
  void initState() {
    super.initState();
    _service = SchedulesService();
    _fecha = '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}';
    _cargarHorarios();
  }

  Future<void> _cargarHorarios() async {
    setState(() => _cargando = true);
    try {
      final lista = await _service.list(rutaId: widget.rutaId, fecha: _fecha);
      setState(() => _horarios = lista);
    } catch (e) {
      setState(() => _horarios = []);
    } finally {
      setState(() => _cargando = false);
    }
  }

  Future<void> _cambiarFecha() async {
    final picked = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime.now().subtract(const Duration(days: 365)), lastDate: DateTime.now().add(const Duration(days: 30)));
    if (picked != null) {
      setState(() {
        _fecha = picked.year.toString() + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
        _cargarHorarios();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_horarios.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text('Horarios - ${widget.nombreRuta}')),
        body: Center(child: Text('No hay horarios disponibles')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text('Horarios - ${widget.nombreRuta}'), actions: [IconButton(icon: Icon(Icons.calendar_today), onPressed: _cambiarFecha)]),
      body: ListView.builder(itemCount: _horarios.length, itemBuilder: (context, index) {
        final h = _horarios[index];
        final horaSalida = h['hora_salida'] ?? '';
        final horaLlegada = h['hora_llegada'] ?? '';
        final paradaOrigen = h['parada_origen'] ?? '';
        final paradaDestino = h['parada_destino'] ?? '';
        return ListTile(leading: Icon(Icons.access_time), title: Text('${horaSalida} - ${horaLlegada}'), subtitle: Text('De $paradaOrigen a $paradaDestino'));
      }),
    );
  }
}