import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';
import 'package:tosabus_mobile/features/routes/routes_service.dart';
import 'package:tosabus_mobile/features/tracking/tracking_service.dart';

/// Pantalla de seguimiento en vivo del bus, ruta y paradas (T-25, RF-25, RNF-11).
class BusMapScreen extends StatefulWidget {
  const BusMapScreen({
    super.key,
    required this.tripId,
    required this.routeId,
    this.trackingService,
    this.routesService,
    this.enableLivePolling = true,
    this.showTileLayer = true,
  });

  final String tripId;
  final String routeId;
  final TrackingService? trackingService;
  final RoutesService? routesService;
  final bool enableLivePolling;
  final bool showTileLayer;

  @override
  State<BusMapScreen> createState() => _BusMapScreenState();
}

class _BusMapScreenState extends State<BusMapScreen> {
  static const LatLng _centroTosagua = LatLng(-0.7856, -80.2367);

  late final TrackingService _trackingService;
  late final RoutesService _routesService;

  Timer? _pollingTimer;
  List<Map<String, dynamic>> _paradas = const [];
  String? _paradaSeleccionadaId;
  Map<String, dynamic>? _etaActual;
  bool _cargandoEta = false;
  String? _errorEta;
  LatLng? _posicionBus;
  double? _velocidadKmh;
  bool _cargando = true;
  bool _sinConexion = false;

  @override
  void initState() {
    super.initState();
    _trackingService = widget.trackingService ?? TrackingService();
    _routesService = widget.routesService ?? RoutesService();
    _cargarInicial();
    if (widget.enableLivePolling) {
      _pollingTimer = Timer.periodic(
        const Duration(seconds: 5),
        (_) => _actualizarUbicacionBus(),
      );
    }
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _cargarInicial() async {
    await Future.wait([
      _cargarParadas(),
      _actualizarUbicacionBus(),
    ]);
    if (!mounted) return;
    setState(() => _cargando = false);
  }

  Future<void> _cargarParadas() async {
    try {
      final lista = await _routesService.stops(widget.routeId);
      if (!mounted) return;
      final paradas = lista
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      final primeraConId = paradas
          .map((p) => p['id']?.toString())
          .firstWhere((id) => id != null && id.isNotEmpty, orElse: () => null);
      setState(() {
        _paradas = paradas;
        _paradaSeleccionadaId ??= primeraConId;
      });
      if (_paradaSeleccionadaId != null) {
        await _actualizarEta();
      }
    } catch (_) {
      // Mantiene las paradas conocidas en memoria (RNF-11).
    }
  }

  Future<void> _actualizarUbicacionBus() async {
    try {
      final data = await _trackingService.getLatestLocation(widget.tripId);
      final lat = (data['latitud'] as num?)?.toDouble();
      final lng = (data['longitud'] as num?)?.toDouble();
      if (lat == null || lng == null || !mounted) return;
      setState(() {
        _posicionBus = LatLng(lat, lng);
        _velocidadKmh = (data['velocidadKmh'] as num?)?.toDouble();
        _sinConexion = false;
      });
      await _actualizarEta();
    } catch (_) {
      if (!mounted) return;
      // Tolerancia a fallas de conexión: mantiene último dato conocido (RNF-11).
      setState(() => _sinConexion = true);
    }
  }

  Future<void> _actualizarEta() async {
    final paradaId = _paradaSeleccionadaId;
    if (paradaId == null || paradaId.isEmpty) return;
    if (mounted) {
      setState(() {
        _cargandoEta = true;
        _errorEta = null;
      });
    }
    try {
      final data = await _trackingService.getEta(
        tripId: widget.tripId,
        stopId: paradaId,
      );
      if (!mounted) return;
      setState(() {
        _etaActual = data;
        _cargandoEta = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cargandoEta = false;
        _errorEta = 'ETA no disponible aún';
      });
    }
  }

  List<LatLng> get _puntosRuta {
    final puntos = <LatLng>[];
    for (final p in _paradas) {
      final lat = (p['latitud'] as num?)?.toDouble();
      final lng = (p['longitud'] as num?)?.toDouble();
      if (lat != null && lng != null) {
        puntos.add(LatLng(lat, lng));
      }
    }
    return puntos;
  }

  bool get _haLlegadoADestino {
    final etaMin = (_etaActual?['minutosEstimados'] as num?)?.toInt();
    if (etaMin == 0) return true;
    final pos = _posicionBus;
    final puntos = _puntosRuta;
    if (pos == null || puntos.isEmpty) return false;
    final metros = const Distance().as(LengthUnit.Meter, pos, puntos.last);
    return metros <= 250;
  }

  @override
  Widget build(BuildContext context) {
    final puntos = _puntosRuta;
    final centroInicial =
        _posicionBus ?? (puntos.isNotEmpty ? puntos.first : _centroTosagua);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Seguimiento en vivo'),
        actions: [
          IconButton(
            onPressed: _actualizarUbicacionBus,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar ubicación',
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: _sinConexion
                ? TosabusColors.naranja
                : _posicionBus != null
                    ? TosabusColors.verdeExito
                    : TosabusColors.azulCielo,
            child: Row(
              children: [
                Icon(
                  _sinConexion
                      ? Icons.wifi_off
                      : _posicionBus != null
                          ? Icons.gps_fixed
                          : Icons.schedule,
                  color: TosabusColors.blanco,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _sinConexion
                        ? 'Sin conexión — mostrando última ubicación conocida'
                        : _posicionBus != null
                            ? 'Bus en vivo${_velocidadKmh != null ? ' (${_velocidadKmh!.toStringAsFixed(0)} km/h)' : ''}'
                            : 'Esperando señal GPS del bus...',
                    style: const TextStyle(
                      color: TosabusColors.blanco,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_haLlegadoADestino)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: TosabusColors.verdeExito,
              child: const Row(
                children: [
                  Icon(Icons.check_circle, color: TosabusColors.blanco, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '¡El bus ya llegó a su destino!',
                      style: TextStyle(
                        color: TosabusColors.blanco,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (_paradas.length >= 2)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: TosabusColors.cremaVerdoso,
              child: Text(
                'Salida: ${_paradas.first['nombre'] ?? 'Origen'}  →  Llegada: ${_paradas.last['nombre'] ?? 'Destino'}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: TosabusColors.carbonVerdoso,
                ),
              ),
            ),
          if (_paradas.isNotEmpty) _buildPanelEta(),
          Expanded(
            child: _cargando
                ? const Center(child: CircularProgressIndicator())
                : FlutterMap(
                    options: MapOptions(
                      initialCenter: centroInicial,
                      initialZoom: 11,
                    ),
                    children: [
                      if (widget.showTileLayer)
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.tosabus.tosabus_mobile',
                        ),
                      if (puntos.length >= 2)
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: puntos,
                              strokeWidth: 4,
                              color: TosabusColors.verdeTosaBus,
                            ),
                          ],
                        ),
                      MarkerLayer(
                        markers: [
                          for (final p in _paradas)
                            if (p['latitud'] != null && p['longitud'] != null)
                              Marker(
                                point: LatLng(
                                  (p['latitud'] as num).toDouble(),
                                  (p['longitud'] as num).toDouble(),
                                ),
                                width: 36,
                                height: 36,
                                child: GestureDetector(
                                  onTap: () {
                                    final id = p['id']?.toString();
                                    if (id == null || id.isEmpty) return;
                                    setState(() => _paradaSeleccionadaId = id);
                                    _actualizarEta();
                                  },
                                  child: Icon(
                                    Icons.location_on,
                                    color: p['id']?.toString() ==
                                            _paradaSeleccionadaId
                                        ? TosabusColors.verdeTosaBus
                                        : TosabusColors.azulCielo,
                                    size: p['id']?.toString() ==
                                            _paradaSeleccionadaId
                                        ? 36
                                        : 32,
                                  ),
                                ),
                              ),
                          if (_posicionBus != null)
                            Marker(
                              point: _posicionBus!,
                              width: 44,
                              height: 44,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: TosabusColors.dorado,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: TosabusColors.verdeBosque,
                                    width: 2.5,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.directions_bus,
                                  color: TosabusColors.carbonVerdoso,
                                  size: 24,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildPanelEta() {
    final paradasConId = _paradas
        .where((p) => p['id'] != null && p['id'].toString().isNotEmpty)
        .toList();
    if (paradasConId.isEmpty) {
      return const SizedBox.shrink();
    }

    final minutos = (_etaActual?['minutosEstimados'] as num?)?.toInt();
    final distanciaKm = (_etaActual?['distanciaKm'] as num?)?.toDouble();
    final nombreParada = _etaActual?['nombreParada']?.toString() ?? 'la parada';
    final textoEta = minutos != null
        ? (minutos == 0
            ? 'Llegando a $nombreParada (${distanciaKm?.toStringAsFixed(2) ?? '0'} km)'
            : 'Llegada a $nombreParada: ~$minutos min (${distanciaKm?.toStringAsFixed(1) ?? '0'} km)')
        : _cargandoEta
            ? 'Calculando tiempo estimado de llegada...'
            : (_errorEta ?? 'Selecciona una parada para ver la llegada');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: const BoxDecoration(
        color: TosabusColors.blanco,
        border: Border(
          bottom: BorderSide(color: TosabusColors.grisBorde),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _paradaSeleccionadaId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Parada de destino',
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            items: [
              for (final p in paradasConId)
                DropdownMenuItem<String>(
                  value: p['id'].toString(),
                  child: Text(
                    p['nombre']?.toString() ?? 'Parada',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (nuevoId) {
              if (nuevoId == null || nuevoId == _paradaSeleccionadaId) return;
              setState(() => _paradaSeleccionadaId = nuevoId);
              _actualizarEta();
            },
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.access_time,
                color: TosabusColors.verdeTosaBus,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  textoEta,
                  style: const TextStyle(
                    color: TosabusColors.carbonVerdoso,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
