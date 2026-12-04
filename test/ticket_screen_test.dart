import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tosabus_mobile/features/bookings/ticket.dart';
import 'package:tosabus_mobile/features/bookings/ticket_screen.dart';

void main() {
  group('TicketScreen (T-17, RF-13)', () {
    testWidgets('muestra el código QR de un boleto emitido', (tester) async {
      const ticket = Ticket(
        id: 'boleto-1',
        journeyId: 'viaje-1',
        passengerId: 'pasajero-1',
        seatNumber: 12,
        status: TicketStatus.emitido,
        qrCode: 'TSB-ABCD1234-EFGH5678',
      );

      await tester.pumpWidget(
        const MaterialApp(home: TicketScreen(ticket: ticket)),
      );

      expect(find.text('Mi boleto'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('Emitido'), findsWidgets);
      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.text('TSB-ABCD1234-EFGH5678'), findsOneWidget);
      expect(find.text('Boleto válido para abordar'), findsOneWidget);
    });

    testWidgets('explica que el QR llega al confirmar el pago', (tester) async {
      const ticket = Ticket(
        id: 'boleto-2',
        journeyId: 'viaje-1',
        passengerId: 'pasajero-1',
        seatNumber: 5,
        status: TicketStatus.reservado,
      );

      await tester.pumpWidget(
        const MaterialApp(home: TicketScreen(ticket: ticket)),
      );

      expect(find.byType(QrImageView), findsNothing);
      expect(
        find.text('Tu código QR estará disponible cuando se confirme el pago.'),
        findsOneWidget,
      );
      expect(find.text('Pago pendiente'), findsWidgets);
    });

    testWidgets('no muestra el QR de un boleto cancelado', (tester) async {
      const ticket = Ticket(
        id: 'boleto-3',
        journeyId: 'viaje-1',
        passengerId: 'pasajero-1',
        seatNumber: 3,
        status: TicketStatus.cancelado,
        qrCode: 'TSB-ABCD1234-EFGH5678',
      );

      await tester.pumpWidget(
        const MaterialApp(home: TicketScreen(ticket: ticket)),
      );

      expect(find.byType(QrImageView), findsNothing);
      expect(
        find.text('Este boleto fue cancelado y ya no permite abordar.'),
        findsOneWidget,
      );
    });
  });
}
