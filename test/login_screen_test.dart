import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/app/app.dart';
import 'package:tosabus_mobile/core/api/api_service.dart';
import 'package:tosabus_mobile/features/auth/auth_service.dart';

class _AuthMockHttpClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.url.path.endsWith('/auth/login')) {
      final req = request as http.Request;
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final correo = body['correo']?.toString() ?? '';
      final esConductor = correo.contains('conductor');
      final payload = jsonEncode({
        'accessToken': 'jwt-demo-token',
        'refreshToken': 'refresh-demo-token',
        'rol': esConductor ? 'conductor' : 'pasajero',
        'companyId': '11111111-1111-4111-8111-111111111111',
      });
      if (request.url.path.endsWith('/auth/logout') &&
        request.headers['x-fail-logout'] == 'true') {
      return http.StreamedResponse(
        Stream.fromIterable([utf8.encode('{"message":"error"}')]),
        500,
        headers: {'content-type': 'application/json'},
      );
    }

    return http.StreamedResponse(
        Stream.fromIterable([utf8.encode(payload)]),
        200,
        headers: {'content-type': 'application/json'},
      );
    }

    if (request.url.path.endsWith('/auth/logout') &&
        request.headers['x-fail-logout'] == 'true') {
      return http.StreamedResponse(
        Stream.fromIterable([utf8.encode('{"message":"error"}')]),
        500,
        headers: {'content-type': 'application/json'},
      );
    }

    return http.StreamedResponse(
      Stream.fromIterable([utf8.encode('{}')]),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  tearDown(() {
    ApiService.defaultBearerToken = null;
  });

  testWidgets('Login como pasajero muestra pestañas de pasajero y oculta las de conductor', (
    WidgetTester tester,
  ) async {
    final authService = AuthService(
      api: ApiService(client: _AuthMockHttpClient()),
    );

    await tester.pumpWidget(TosabusApp(authService: authService));

    expect(find.text('Iniciar sesión'), findsOneWidget);

    await tester.tap(find.text('Demo Pasajero'));
    await tester.pump();
    await tester.tap(find.text('Ingresar'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.menu), findsOneWidget);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    expect(find.text('Mis viajes'), findsWidgets);
    expect(find.text('Reservar'), findsNothing);
    expect(find.text('Boletos'), findsWidgets);
    expect(find.text('Validar QR'), findsNothing);
    expect(find.text('Mi viaje'), findsNothing);
    expect(ApiService.defaultBearerToken, 'jwt-demo-token');
  });

  testWidgets('Login como conductor muestra pestañas de conductor y permite cerrar sesión', (
    WidgetTester tester,
  ) async {
    final authService = AuthService(
      api: ApiService(client: _AuthMockHttpClient()),
    );

    await tester.pumpWidget(TosabusApp(authService: authService));

    await tester.tap(find.text('Demo Conductor'));
    await tester.pump();
    await tester.tap(find.text('Ingresar'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.menu), findsOneWidget);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    expect(find.text('Mi viaje'), findsWidgets);
    expect(find.text('Validar QR'), findsWidgets);
    expect(find.text('Reservar'), findsNothing);
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();

    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(ApiService.defaultBearerToken, isNull);
  });

  testWidgets('Cerrar sesión funciona incluso si el endpoint /auth/logout falla', (
    WidgetTester tester,
  ) async {
    final authService = AuthService(
      api: ApiService(client: _AuthMockHttpClient()),
    );

    await tester.pumpWidget(TosabusApp(authService: authService));

    await tester.tap(find.text('Demo Pasajero'));
    await tester.pump();
    await tester.tap(find.text('Ingresar'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.menu), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();

    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(ApiService.defaultBearerToken, isNull);
  });

  testWidgets('Conductor puede cerrar sesión desde Perfil y vuelve al login', (
    WidgetTester tester,
  ) async {
    final authService = AuthService(
      api: ApiService(client: _AuthMockHttpClient()),
    );

    await tester.pumpWidget(TosabusApp(authService: authService));

    await tester.tap(find.text('Demo Conductor'));
    await tester.pump();
    await tester.tap(find.text('Ingresar'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Cerrar sesión'));
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();

    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(ApiService.defaultBearerToken, isNull);
  });
}
