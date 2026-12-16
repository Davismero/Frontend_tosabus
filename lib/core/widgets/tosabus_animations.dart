import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';

/// Animación de entrada suave (fade + desplazamiento vertical), inspirada en transiciones móviles fluidas.
class TosabusFadeSlideIn extends StatelessWidget {
  const TosabusFadeSlideIn({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.durationMs = 280,
    this.offsetY = 14,
  });

  final Widget child;
  final int delayMs;
  final int durationMs;
  final double offsetY;

  @override
  Widget build(BuildContext context) {
    final totalMs = durationMs + delayMs.clamp(0, 240);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: totalMs),
      curve: Curves.easeOutCubic,
      builder: (context, valor, childWidget) {
        return Opacity(
          opacity: valor,
          child: Transform.translate(
            offset: Offset(0, (1 - valor) * offsetY),
            child: childWidget,
          ),
        );
      },
      child: child,
    );
  }
}

/// Contenedor squircle estilo Gojek para iconos de rutas, viajes y accesos rápidos.
class TosabusSquircleIcon extends StatelessWidget {
  const TosabusSquircleIcon({
    super.key,
    required this.icon,
    this.size = 46,
    this.iconSize = 22,
    this.backgroundColor = TosabusColors.verdeMentaSuave,
    this.iconColor = TosabusColors.verdeTosaBus,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final Color backgroundColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TosabusColors.bordeMenta.withValues(alpha: 0.5)),
      ),
      child: Icon(icon, size: iconSize, color: iconColor),
    );
  }
}

/// Efecto de escala sutil al presionar tarjetas o burbujas interactivas.
class TosabusScaleTap extends StatefulWidget {
  const TosabusScaleTap({
    super.key,
    required this.child,
    this.onTap,
  });

  final Widget child;
  final VoidCallback? onTap;

  @override
  State<TosabusScaleTap> createState() => _TosabusScaleTapState();
}

class _TosabusScaleTapState extends State<TosabusScaleTap> {
  bool _presionado = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _presionado = true),
      onTapUp: (_) {
        setState(() => _presionado = false);
        widget.onTap?.call();
      },
      onTapCancel: () => setState(() => _presionado = false),
      child: AnimatedScale(
        scale: _presionado ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
