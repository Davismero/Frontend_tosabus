import 'dart:convert';

import 'package:tosabus_mobile/core/api/api_service.dart';

/// Servicio de envío y consulta de ubicación GPS (T-23, RF-24, RF-28).
class TrackingService {
  final ApiService api;

  TrackingService({ApiService? api}) : api = api ?? ApiService();

  /// Envía la ubicación actual del conductor.
  /// Exige consentimiento explícito del conductor (RF-28).
  Future<Map<String, dynamic>> sendLocation({
    required String tripId,
    required String driverId,
    required double latitude,
    required double longitude,
    required bool consentGranted,
    double? speedKmh,
  }) async {
    if (!consentGranted) {
      throw StateError(
        'Se requiere consentimiento del conductor para compartir ubicación (RF-28).',
      );
    }

    final payload = <String, dynamic>{
      'viajeId': tripId,
      'conductorId': driverId,
      'latitud': latitude,
      'longitud': longitude,
      'consentimientoOtorgado': true,
      'velocidadKmh': ?speedKmh,
    };

    final res = await api.post('/tracking/ubicaciones', payload);
    return jsonDecode(res) as Map<String, dynamic>;
  }

  /// Consulta la última ubicación registrada de un viaje.
  Future<Map<String, dynamic>> getLatestLocation(String tripId) async {
    final res = await api.getList('/tracking/viajes/$tripId/ultima');
    if (res.isEmpty) {
      return <String, dynamic>{};
    }
    return Map<String, dynamic>.from(res.first as Map);
  }
}
