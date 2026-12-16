import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';

class TosabusNavItem {
  const TosabusNavItem({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

/// Barra de navegación inferior inspirada en Gojek con línea indicadora verde animada.
class TosabusAnimatedBottomNav extends StatelessWidget {
  const TosabusAnimatedBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<TosabusNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: TosabusColors.blanco,
        border: const Border(
          top: BorderSide(color: TosabusColors.grisBorde, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth = constraints.maxWidth / items.length;
            final indicatorWidth = (itemWidth * 0.52).clamp(24.0, 56.0);
            final indicatorLeft =
                currentIndex * itemWidth + (itemWidth - indicatorWidth) / 2;

            return SizedBox(
              height: 62,
              child: Stack(
                children: [
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    top: 0,
                    left: indicatorLeft,
                    width: indicatorWidth,
                    height: 3,
                    child: Container(
                      decoration: BoxDecoration(
                        color: TosabusColors.verdeTosaBus,
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: List.generate(items.length, (i) {
                      final item = items[i];
                      final activo = i == currentIndex;
                      return Expanded(
                        child: InkWell(
                          onTap: () => onTap(i),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedScale(
                                scale: activo ? 1.12 : 1.0,
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutBack,
                                child: Icon(
                                  item.icon,
                                  size: 22,
                                  color: activo
                                      ? TosabusColors.verdeTosaBus
                                      : TosabusColors.grisMusgo,
                                ),
                              ),
                              const SizedBox(height: 3),
                              AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 200),
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 10.5,
                                  fontWeight:
                                      activo ? FontWeight.w700 : FontWeight.w500,
                                  color: activo
                                      ? TosabusColors.verdeTosaBus
                                      : TosabusColors.grisMusgo,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      item.label,
                                      maxLines: 1,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
