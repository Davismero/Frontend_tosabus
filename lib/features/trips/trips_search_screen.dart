import 'package:flutter/material.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';
import 'package:tosabus_mobile/features/trips/trips_service.dart';

/// Pantalla de búsqueda de viajes por origen, destino y fecha (T-14, RF-14).
class TripsSearchScreen extends StatefulWidget {
  const TripsSearchScreen({super.key});

  @override
  State<TripsSearchScreen> createState() => _TripsSearchScreenState();
}

class _TripsSearchScreenState extends State<TripsSearchScreen> {
  late final TripsService _service;
  late List<dynamic> _viajes;
  bool _cargando = false;
  String? _origenSeleccionado;
  String? _destinoSeleccionado;
  DateTime? _fechaSeleccionada;

  final List<String> _origenes = const [
    'Tosagua',
    'Chone',
    'Portoviejo',
    'Manta',
    'Quito',
    'Guayaquil',
  ];

  final List<String> _destinos = const [
    'Chone',
    'Portoviejo',
    'Manta',
    'Quito',
    'Guayaquil',
    'Tosagua',
  ];

  @override
  void initState() {
    super.initState();
    _service = TripsService();
    _viajes = [];
  }

  Future<void> _buscarViajes() async {
    if (_origenSeleccionado == null ||
        _destinoSeleccionado == null ||
        _fechaSeleccionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Seleccione origen, destino y fecha'),
          backgroundColor: TosabusColors.naranja,
        ),
      );
      return;
    }

    if (_origenSeleccionado == _destinoSeleccionado) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El origen y destino no pueden ser iguales'),
          backgroundColor: TosabusColors.naranja,
        ),
      );
      return;
    }

    setState(() => _cargando = true);

    try {
      final fecha = _fechaSeleccionada!.toIso8601String().split('T').first;
      final lista = await _service.search(
        origen: _origenSeleccionado!,
        destino: _destinoSeleccionado!,
        fecha: fecha,
      );
      setState(() => _viajes = lista);
    } catch (e) {
      setState(() => _viajes = []);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al buscar viajes: $e'),
          backgroundColor: TosabusColors.rojo,
        ),
      );
    } finally {
      setState(() => _cargando = false);
    }
  }

  Future<void> _seleccionarFecha(BuildContext context) async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (fecha != null) {
      setState(() => _fechaSeleccionada = fecha);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Buscar viajes')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Buscar viajes',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: TosabusColors.carbonVerdoso,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Seleccione origen, destino y fecha para encontrar viajes disponibles',
              style: TextStyle(
                fontSize: 14,
                color: TosabusColors.grisMusgo,
              ),
            ),
            const SizedBox(height: 24),
            DropdownButtonFormField<String>(
              value: _origenSeleccionado,
              decoration: const InputDecoration(
                labelText: 'Origen',
                hintText: 'Seleccione ciudad de origen',
                prefixIcon: Icon(Icons.location_on),
              ),
              items: _origenes.map((origen) {
                return DropdownMenuItem(
                  value: origen,
                  child: Text(origen),
                );
              }).toList(),
              onChanged: (valor) =>
                  setState(() => _origenSeleccionado = valor),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _destinoSeleccionado,
              decoration: const InputDecoration(
                labelText: 'Destino',
                hintText: 'Seleccione ciudad de destino',
                prefixIcon: Icon(Icons.location_on),
              ),
              items: _destinos.map((destino) {
                return DropdownMenuItem(
                  value: destino,
                  child: Text(destino),
                );
              }).toList(),
              onChanged: (valor) =>
                  setState(() => _destinoSeleccionado = valor),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.calendar_today),
              title: const Text('Fecha de viaje'),
              subtitle: Text(
                _fechaSeleccionada == null
                    ? 'Seleccione una fecha'
                    : '${_fechaSeleccionada!.day}/${_fechaSeleccionada!.month}/${_fechaSeleccionada!.year}',
              ),
              onTap: () => _seleccionarFecha(context),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _cargando ? null : _buscarViajes,
              child: _cargando
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Buscar viajes'),
            ),
            const SizedBox(height: 24),
            if (_cargando)
              const Center(child: CircularProgressIndicator())
            else if (_viajes.isEmpty &&
                (_origenSeleccionado != null ||
                    _destinoSeleccionado != null ||
                    _fechaSeleccionada != null))
              const Center(
                child: Text('No hay viajes disponibles para esta búsqueda'),
              )
            else if (_viajes.isNotEmpty) ...[
              const Text(
                'Viajes disponibles',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: TosabusColors.carbonVerdoso,
                ),
              ),
              const SizedBox(height: 8),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _viajes.length,
                itemBuilder: (context, index) {
                  final viaje = _viajes[index];
                  final ruta = viaje['ruta'] ?? {};
                  final horario = viaje['horario'] ?? {};
                  final precio = viaje['precio'] ?? 'N/D';
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.directions_bus),
                      title: Text('${ruta['nombre'] ?? 'Viaje $index'}'),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Salida: ${horario['hora_salida'] ?? 'N/D'}'),
                          Text('Llegada: ${horario['hora_llegada'] ?? 'N/D'}'),
                          Text('Precio: \$${precio}'),
                        ],
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {},
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
