import 'dart:convert';

import 'package:tosabus_mobile/core/api/api_service.dart';

/// Servicio HTTP para pagos detrás de pasarela en modo de pruebas (T-33, RF-17 a RF-22).
///
/// Nunca solicita, envía ni almacena datos de tarjeta (RF-22).
class PaymentsService {
  PaymentsService({ApiService? api}) : api = api ?? ApiService();

  final ApiService api;

  Future<Map<String, dynamic>> initiatePayment({
    required String ticketId,
    required double amount,
    String currency = 'USD',
    String? idempotencyKey,
  }) async {
    final body = <String, dynamic>{
      'boletoId': ticketId,
      'monto': amount,
      'moneda': currency,
      if (idempotencyKey != null && idempotencyKey.isNotEmpty)
        'claveIdempotencia': idempotencyKey,
    };
    final raw = await api.post('/payments/iniciar', body);
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> confirmPayment({
    String? paymentId,
    String? externalRef,
    String? signature,
  }) async {
    final body = <String, dynamic>{
      'pagoId': ?paymentId,
      'referenciaExterna': ?externalRef,
      'firma': ?signature,
    };
    final raw = await api.post('/payments/confirmar', body);
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> rejectPayment({
    String? paymentId,
    String? externalRef,
    String? reason,
  }) async {
    final body = <String, dynamic>{
      'pagoId': ?paymentId,
      'referenciaExterna': ?externalRef,
      'motivo': ?reason,
    };
    final raw = await api.post('/payments/rechazar', body);
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getReceipt(String paymentId) async {
    return api.getMap('/payments/$paymentId/comprobante');
  }
}
