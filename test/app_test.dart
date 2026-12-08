import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tosabus_mobile/app/app.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';
import 'package:tosabus_mobile/core/theme/tosabus_theme.dart';

void main() {
  testWidgets('la aplicación muestra el nombre TosaBus y sus pestañas', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const TosabusApp(requireAuth: false));

    expect(find.text('TosaBus'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    expect(find.text('Rutas'), findsWidgets);
    expect(find.text('Horarios'), findsOneWidget);
    expect(find.text('Tarifas'), findsOneWidget);
    expect(find.text('Viajes'), findsOneWidget);
    expect(find.text('Reservar'), findsNothing);
    expect(find.text('Boletos'), findsOneWidget);
    expect(find.text('Validar QR'), findsOneWidget);
    expect(find.text('Mi viaje'), findsOneWidget);
    expect(find.text('Mapa'), findsNothing);
  });

  test('el tema usa el verde de TosaBus como color primario', () {
    expect(
      tosabusTheme().colorScheme.primary,
      TosabusColors.verdeTosaBus,
    );
  });
}
