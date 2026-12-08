import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/api/api_service.dart';
import 'package:tosabus_mobile/core/theme/tosabus_theme.dart';
import 'package:tosabus_mobile/features/routes/routes_screen.dart';
import 'package:tosabus_mobile/features/routes/routes_service.dart';

class _RoutesMockClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final isStops = request.url.path.endsWith('/stops');
    final payload = isStops
        ? jsonEncode([
            {'id': 'par-1', 'nombre': 'Terminal Tosagua', 'orden': 1},
            {'id': 'par-2', 'nombre': 'Parque Central Chone', 'orden': 2},
          ])
        : jsonEncode([
            {
              'id': 'ruta-1',
              'nombre': 'Tosagua - Chone',
              'origen': 'Tosagua',
              'destino': 'Chone',
            },
          ]);
    return http.StreamedResponse(
      Stream.fromIterable([utf8.encode(payload)]),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  testWidgets('RoutesScreen despliega acordeón con paradas, horarios y tarifas', (
    WidgetTester tester,
  ) async {
    final service = RoutesService(api: ApiService(client: _RoutesMockClient()));

    await tester.pumpWidget(
      MaterialApp(
        theme: tosabusTheme(),
        home: RoutesScreen(routesService: service),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tosagua - Chone'), findsOneWidget);
    expect(find.text('Terminal Tosagua'), findsNothing);

    await tester.tap(find.text('Tosagua - Chone'));
    await tester.pumpAndSettle();

    expect(find.text('Terminal Tosagua'), findsOneWidget);
    expect(find.text('Parque Central Chone'), findsOneWidget);
    expect(find.text('Ver mapa (GPS)'), findsOneWidget);
    expect(find.text('Reservar asiento'), findsOneWidget);
  });
}
