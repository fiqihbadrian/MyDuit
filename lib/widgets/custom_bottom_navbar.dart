import 'package:flutter/material.dart';
import '../theme/sanity_theme.dart';

class CustomBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const CustomBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: SanitySpacing.lg,
        vertical: SanitySpacing.md,
      ),
      decoration: BoxDecoration(
        color: SanityColors.surfaceCard,
        borderRadius: SanityRadius.fullAll,
        border: Border.all(color: SanityColors.hairline, width: 1),
      ),
      child: ClipRRect(
        borderRadius: SanityRadius.fullAll,
        child: SizedBox(
          height: 60,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(0, Icons.home_rounded),
              _buildNavItem(1, Icons.bar_chart_rounded),
              _buildNavItem(2, Icons.wallet_rounded),
              _buildNavItem(3, Icons.flag_rounded),
              _buildNavItem(4, Icons.more_horiz_rounded),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon) {
    final isSelected = currentIndex == index;

    return Expanded(
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Semantics(
          button: true,
          selected: isSelected,
          child: GestureDetector(
            onTap: () => onTap(index),
            behavior: HitTestBehavior.opaque,
            child: Center(
              child: AnimatedContainer(
                duration: SanityMotion.normal,
                curve: Curves.easeInOut,
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color:
                      isSelected ? SanityColors.secondary : Colors.transparent,
                  borderRadius: SanityRadius.fullAll,
                ),
                child: Icon(
                  icon,
                  color:
                      isSelected ? SanityColors.onPrimary : SanityColors.stone,
                  size: 22,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
