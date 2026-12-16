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

    expect(find.byIcon(Icons.menu), findsOneWidget);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    expect(find.text('Rutas'), findsWidgets);
    expect(find.text('Horarios'), findsWidgets);
    expect(find.text('Tarifas'), findsWidgets);
    expect(find.text('Mis viajes'), findsWidgets);
    expect(find.text('Reservar'), findsNothing);
    expect(find.text('Boletos'), findsWidgets);
    expect(find.text('Validar QR'), findsWidgets);
    expect(find.text('Mi viaje'), findsWidgets);
    expect(find.text('Perfil'), findsWidgets);
    expect(find.text('Mapa'), findsNothing);
  });

  test('el tema usa el verde de TosaBus como color primario', () {
    expect(
      tosabusTheme().colorScheme.primary,
      TosabusColors.verdeTosaBus,
    );
  });
}
