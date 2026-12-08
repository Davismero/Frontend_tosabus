import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';

/// Pantalla de Política de Privacidad accesible dentro de la app (Google Play).
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Política de Privacidad'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: const [
          _SeccionPrivacidad(
            titulo: '1. Responsable y aplicación',
            contenido:
                'Esta Política de Privacidad aplica a la aplicación móvil TosaBus (Android) '
                'y su panel administrativo en Tosagua, Manabí, Ecuador. '
                'Contacto de privacidad: soporte@tosabus.demo.',
          ),
          _SeccionPrivacidad(
            titulo: '2. Datos que recopilamos',
            contenido:
                '• Cuenta y perfil: correo electrónico, nombre, teléfono opcional y contraseña cifrada con bcrypt.\n'
                '• Reservas y boletos: viajes, asiento, código QR y comprobante de pago.\n'
                '• Ubicación GPS (solo conductores): coordenadas y velocidad únicamente durante un viaje en curso y con consentimiento explícito.\n'
                '• Notificaciones push: token técnico del dispositivo (FCM).\n'
                '• Pagos: TosaBus NO solicita, procesa ni almacena datos de tarjetas.',
          ),
          _SeccionPrivacidad(
            titulo: '3. Uso de los datos',
            contenido:
                'Utilizamos la información para autenticar usuarios, gestionar reservas y boletos QR, '
                'mostrar el bus en tiempo real, calcular tiempos estimados de llegada (ETA) '
                'y enviar notificaciones operativas.',
          ),
          _SeccionPrivacidad(
            titulo: '4. Terceros con los que compartimos datos',
            contenido:
                'No vendemos datos personales. Compartimos únicamente los datos necesarios con:\n'
                '• Supabase / PostgreSQL: almacenamiento seguro con aislamiento por compañía.\n'
                '• Firebase Cloud Messaging (Google): entrega de notificaciones push.\n'
                '• OpenStreetMap: visualización de mapas, rutas y paradas.\n'
                '• Pasarela de pagos externa: procesamiento seguro de transacciones.',
          ),
          _SeccionPrivacidad(
            titulo: '5. Seguridad y eliminación de datos',
            contenido:
                'El tráfico viaja cifrado por HTTPS. Puedes editar tu perfil, revocar el permiso de ubicación '
                'en los ajustes de Android o solicitar la eliminación de tu cuenta escribiendo a soporte@tosabus.demo.',
          ),
        ],
      ),
    );
  }
}

class _SeccionPrivacidad extends StatelessWidget {
  const _SeccionPrivacidad({required this.titulo, required this.contenido});

  final String titulo;
  final String contenido;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: TosabusColors.verdeTosaBus,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              contenido,
              style: const TextStyle(
                fontSize: 14,
                color: TosabusColors.carbonVerdoso,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
