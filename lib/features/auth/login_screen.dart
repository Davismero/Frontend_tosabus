import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';
import 'package:tosabus_mobile/features/auth/auth_service.dart';
import 'package:tosabus_mobile/features/legal/privacy_policy_screen.dart';

/// Pantalla de inicio de sesión y registro para pasajero y conductor.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.onAuthenticated,
    this.authService,
  });

  final ValueChanged<MobileSession> onAuthenticated;
  final AuthService? authService;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final AuthService _authService;
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _modoRegistro = false;
  bool _cargando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final correo = _emailController.text.trim();
    final clave = _passwordController.text;
    if (correo.isEmpty || clave.isEmpty) {
      setState(() => _error = 'Ingresa tu correo y contraseña.');
      return;
    }

    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      if (_modoRegistro) {
        await _authService.registerPassenger(email: correo, password: clave);
      }
      final sesion = await _authService.login(email: correo, password: clave);
      if (!mounted) return;
      widget.onAuthenticated(sesion);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = _modoRegistro
            ? 'No se pudo crear la cuenta. Verifica el correo y usa al menos 8 caracteres.'
            : 'Correo o contraseña incorrectos, o sin conexión con el servidor.';
      });
    }
  }

  void _rellenarDemo({required String correo}) {
    setState(() {
      _modoRegistro = false;
      _emailController.text = correo;
      _passwordController.text = 'TosaBusDemo2026!';
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              TosabusColors.blanco,
              TosabusColors.cremaVerdoso,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Image.asset(
                            'assets/images/logo_tosabus.png',
                            height: 96,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.high,
                          ),
                        ),
                    const SizedBox(height: 6),
                    Text(
                      _modoRegistro ? 'Crear cuenta' : 'Iniciar sesión',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: TosabusColors.carbonVerdoso,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Acceso para pasajeros y conductores',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: TosabusColors.grisMusgo),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Correo electrónico',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Contraseña',
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: TosabusColors.rojo,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _error!,
                              style: const TextStyle(
                                color: TosabusColors.rojo,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 14),
                    ElevatedButton(
                      onPressed: _cargando ? null : _enviar,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: TosabusColors.verdeTosaBus,
                        foregroundColor: TosabusColors.blanco,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: _cargando
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: TosabusColors.blanco,
                              ),
                            )
                          : Text(_modoRegistro ? 'Registrarme' : 'Ingresar'),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: _cargando
                          ? null
                          : () => setState(() {
                                _modoRegistro = !_modoRegistro;
                                _error = null;
                              }),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _modoRegistro
                              ? '¿Ya tienes cuenta? Inicia sesión'
                              : '¿Eres pasajero nuevo? Crear cuenta',
                          maxLines: 1,
                        ),
                      ),
                    ),
                    Tooltip(
                      message: 'Política de Privacidad',
                      child: TextButton.icon(
                        onPressed: _cargando
                            ? null
                            : () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const PrivacyPolicyScreen(),
                                  ),
                                );
                              },
                        icon: const Icon(Icons.privacy_tip_outlined, size: 16),
                        label: const Text('Política de Privacidad'),
                        style: TextButton.styleFrom(
                          foregroundColor: TosabusColors.grisMusgo,
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ),
                    const Divider(height: 14),
                    const Text(
                      'Accesos rápidos de demo:',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: TosabusColors.grisMusgo,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _cargando
                                ? null
                                : () => _rellenarDemo(
                                      correo: 'pasajero@tosabus.demo',
                                    ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 12,
                              ),
                            ),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Demo Pasajero',
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _cargando
                                ? null
                                : () => _rellenarDemo(
                                      correo: 'conductor@tosabus.demo',
                                    ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 12,
                              ),
                            ),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Demo Conductor',
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
        ),
      ),
    );
  }
}
