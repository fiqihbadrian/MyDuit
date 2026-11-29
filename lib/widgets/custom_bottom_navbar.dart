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

  /// Six destinations, not five: the weekly view is the one screen that
  /// answers the question this app exists for, and it has to be reachable
  /// without opening a menu first.
  static const List<IconData> _icons = <IconData>[
    Icons.home_rounded,
    Icons.event_repeat_rounded,
    Icons.bar_chart_rounded,
    Icons.wallet_rounded,
    Icons.flag_rounded,
    Icons.more_horiz_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: SanitySpacing.md,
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
              for (var i = 0; i < _icons.length; i++) _buildNavItem(i, _icons[i]),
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
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color:
                      isSelected ? SanityColors.secondary : Colors.transparent,
                  borderRadius: SanityRadius.fullAll,
                ),
                child: Icon(
                  icon,
                  color:
                      isSelected ? SanityColors.onPrimary : SanityColors.stone,
                  size: 21,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
