import 'package:flutter_test/flutter_test.dart';
import 'package:tosabus_mobile/app/app.dart';

void main() {
  testWidgets('TosabusHome permite abrir la Política de Privacidad desde el AppBar', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const TosabusApp());

    final botonPrivacidad = find.byTooltip('Política de Privacidad');
    expect(botonPrivacidad, findsOneWidget);

    await tester.tap(botonPrivacidad);
    await tester.pumpAndSettle();

    expect(find.text('Política de Privacidad'), findsOneWidget);
    expect(find.text('1. Responsable y aplicación'), findsOneWidget);
    expect(find.text('2. Datos que recopilamos'), findsOneWidget);
  });
}
