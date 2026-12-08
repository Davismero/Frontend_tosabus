import 'dart:convert';

import 'package:tosabus_mobile/core/api/api_service.dart';

/// Sesión autenticada del usuario móvil (pasajero o conductor).
class MobileSession {
  const MobileSession({
    required this.accessToken,
    required this.refreshToken,
    required this.role,
    required this.companyId,
    required this.email,
    required this.userId,
  });

  final String accessToken;
  final String refreshToken;
  final String role;
  final String companyId;
  final String email;
  final String userId;

  bool get isDriver => role == 'conductor';
  bool get isPassenger => role == 'pasajero';
}

String _extraerUserIdDeJwt(String jwt, String fallback) {
  try {
    final partes = jwt.split('.');
    if (partes.length != 3) return fallback;
    final normalizado = base64Url.normalize(partes[1]);
    final mapa = jsonDecode(utf8.decode(base64Url.decode(normalizado)))
        as Map<String, dynamic>;
    final sub = mapa['sub']?.toString();
    return (sub != null && sub.isNotEmpty) ? sub : fallback;
  } catch (_) {
    return fallback;
  }
}

/// Servicio de autenticación de la app móvil (login, registro y logout).
class AuthService {
  AuthService({ApiService? api}) : api = api ?? ApiService();

  final ApiService api;

  Future<MobileSession> login({
    required String email,
    required String password,
  }) async {
    final raw = await api.post('/auth/login', {
      'correo': email.trim(),
      'contrasena': password,
    });
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final token = data['accessToken'] as String? ?? '';
    ApiService.defaultBearerToken = token;
    return MobileSession(
      accessToken: token,
      refreshToken: data['refreshToken'] as String? ?? '',
      role: data['rol'] as String? ?? 'pasajero',
      companyId: data['companyId'] as String? ?? '',
      email: email.trim(),
      userId: _extraerUserIdDeJwt(token, email.trim()),
    );
  }

  Future<void> registerPassenger({
    required String email,
    required String password,
  }) async {
    await api.post('/auth/register', {
      'correo': email.trim(),
      'contrasena': password,
      'rol': 'pasajero',
    });
  }

  Future<void> logout(String refreshToken) async {
    try {
      await api.post('/auth/logout', {'refreshToken': refreshToken});
    } catch (_) {
      // Si el servidor no responde o el token ya expiró, igual cerramos sesión localmente.
    } finally {
      ApiService.defaultBearerToken = null;
    }
  }
}
