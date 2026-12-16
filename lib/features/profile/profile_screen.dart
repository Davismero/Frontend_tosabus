import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/api/api_service.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';
import 'package:tosabus_mobile/core/widgets/tosabus_animations.dart';
import 'package:tosabus_mobile/features/legal/privacy_policy_screen.dart';

/// Perfil del usuario autenticado (T-40, RF-04): permite consultar y editar su nombre y teléfono.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    this.api,
    this.fallbackEmail = '',
    this.fallbackRole = 'pasajero',
    this.onLogout,
  });

  final ApiService? api;
  final String fallbackEmail;
  final String fallbackRole;
  final VoidCallback? onLogout;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final ApiService _api;
  final _nombreCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();

  String _correo = '';
  String _rol = '';
  bool _cargando = true;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? ApiService();
    _correo = widget.fallbackEmail;
    _rol = widget.fallbackRole;
    _cargarPerfil();
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _telefonoCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarPerfil() async {
    setState(() => _cargando = true);
    try {
      final data = await _api.getMap('/auth/perfil');
      if (!mounted) return;
      setState(() {
        _correo = data['correo']?.toString() ?? _correo;
        _rol = data['rol']?.toString() ?? _rol;
        _nombreCtrl.text = data['nombre']?.toString() ?? '';
        _telefonoCtrl.text = data['telefono']?.toString() ?? '';
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _cargando = false);
    }
  }

  Future<void> _guardarPerfil() async {
    final nombre = _nombreCtrl.text.trim();
    final telefono = _telefonoCtrl.text.trim();
    if (nombre.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El nombre no puede estar vacío.'),
          backgroundColor: TosabusColors.naranja,
        ),
      );
      return;
    }

    setState(() => _guardando = true);
    try {
      final res = await _api.patch('/auth/perfil', {
        'nombre': nombre,
        if (telefono.isNotEmpty) 'telefono': telefono,
      });
      final data = jsonDecode(res) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _nombreCtrl.text = data['nombre']?.toString() ?? nombre;
        _telefonoCtrl.text = data['telefono']?.toString() ?? telefono;
        _guardando = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Perfil actualizado correctamente.'),
          backgroundColor: TosabusColors.verdeExito,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _guardando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo actualizar el perfil.'),
          backgroundColor: TosabusColors.rojo,
        ),
      );
    }
  }

  String _iniciales() {
    final base = _nombreCtrl.text.trim().isNotEmpty
        ? _nombreCtrl.text.trim()
        : (_correo.isNotEmpty ? _correo : 'TB');
    final partes = base.split(RegExp(r'\s+'));
    if (partes.length >= 2) {
      return '${partes[0][0]}${partes[1][0]}'.toUpperCase();
    }
    return base.substring(0, base.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mi perfil')),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: TosabusFadeSlideIn(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          children: [
                            Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                color: TosabusColors.blanco,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: TosabusColors.verdeTosaBus,
                                  width: 2.5,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                _iniciales(),
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: TosabusColors.verdeTosaBus,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _nombreCtrl.text.trim().isEmpty
                                        ? 'Usuario TosaBus'
                                        : _nombreCtrl.text.trim(),
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                      color: TosabusColors.carbonVerdoso,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _correo.isEmpty ? 'Sin correo' : _correo,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: TosabusColors.grisMusgo,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: TosabusColors.verdeTosaBus,
                                      ),
                                    ),
                                    child: Text(
                                      _rol.toUpperCase(),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: TosabusColors.verdeTosaBus,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Datos personales',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: TosabusColors.carbonVerdoso,
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              controller: _nombreCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Nombre completo',
                                prefixIcon: Icon(Icons.person_outline),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _telefonoCtrl,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                labelText: 'Teléfono (opcional)',
                                prefixIcon: Icon(Icons.phone_outlined),
                              ),
                            ),
                            const SizedBox(height: 18),
                            ElevatedButton.icon(
                              onPressed: _guardando ? null : _guardarPerfil,
                              icon: _guardando
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: TosabusColors.blanco,
                                      ),
                                    )
                                  : const Icon(Icons.save_outlined),
                              label: Text(
                                _guardando ? 'Guardando...' : 'Guardar cambios',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const PrivacyPolicyScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.privacy_tip_outlined),
                      label: const Text('Política de Privacidad'),
                    ),
                    if (widget.onLogout != null) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context)
                              .popUntil((route) => route.isFirst);
                          widget.onLogout!();
                        },
                        icon: const Icon(Icons.logout),
                        label: const Text('Cerrar sesión'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: TosabusColors.rojo,
                          side: const BorderSide(
                            color: TosabusColors.rojo,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}
