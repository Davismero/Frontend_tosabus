import 'package:flutter_test/flutter_test.dart';
import 'package:tosabus_mobile/features/bookings/ticket.dart';

void main() {
  group('Ticket (T-17, RF-13)', () {
    test('interpreta un boleto emitido con código QR', () {
      final ticket = Ticket.fromJson({
        'id': 'boleto-1',
        'viajeId': 'viaje-1',
        'pasajeroId': 'pasajero-1',
        'numeroAsiento': 12,
        'estado': 'emitido',
        'codigoQR': 'TSB-ABCD1234-EFGH5678',
        'creadoEn': '2026-12-03T15:30:00.000Z',
      });

      expect(ticket.status, TicketStatus.emitido);
      expect(ticket.seatNumber, 12);
      expect(ticket.hasQrCode, isTrue);
      expect(ticket.canBoard, isTrue);
      expect(ticket.createdAt, isNotNull);
    });

    test('una reserva sin pago todavía no tiene código QR', () {
      final ticket = Ticket.fromJson({
        'id': 'boleto-2',
        'viajeId': 'viaje-1',
        'pasajeroId': 'pasajero-1',
        'numeroAsiento': 5,
        'estado': 'reservado',
        'creadoEn': '2026-12-03T15:30:00.000Z',
      });

      expect(ticket.status, TicketStatus.reservado);
      expect(ticket.hasQrCode, isFalse);
      expect(ticket.canBoard, isFalse);
    });

    test('un boleto usado no permite abordar aunque conserve su QR', () {
      final ticket = Ticket.fromJson({
        'id': 'boleto-3',
        'viajeId': 'viaje-1',
        'pasajeroId': 'pasajero-1',
        'numeroAsiento': 8,
        'estado': 'usado',
        'codigoQR': 'TSB-ABCD1234-EFGH5678',
        'fechaUso': '2026-12-03T16:00:00.000Z',
      });

      expect(ticket.status, TicketStatus.usado);
      expect(ticket.hasQrCode, isTrue);
      expect(ticket.canBoard, isFalse);
      expect(ticket.usedAt, isNotNull);
    });

    test('un estado desconocido no rompe la lectura del boleto', () {
      final ticket = Ticket.fromJson({
        'id': 'boleto-4',
        'viajeId': 'viaje-1',
        'pasajeroId': 'pasajero-1',
        'numeroAsiento': 1,
        'estado': 'estado-inexistente',
      });

      expect(ticket.status, TicketStatus.desconocido);
      expect(ticket.hasQrCode, isFalse);
    });
  });
}
