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

  static const List<String> _labels = <String>[
    'Home',
    'Minggu',
    'Analytics',
    'Wallet',
    'Goals',
    'More',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(
        SanitySpacing.md,
        SanitySpacing.xs,
        SanitySpacing.md,
        SanitySpacing.sm,
      ),
      decoration: BoxDecoration(
        color: SanityColors.surfaceCard,
        borderRadius: SanityRadius.lgAll,
        border: Border.all(color: SanityColors.dividerDark, width: 0.8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 20,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: SanityRadius.lgAll,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              for (var i = 0; i < _icons.length; i++)
                _buildNavItem(i, _icons[i], _labels[i]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final isSelected = currentIndex == index;

    return Expanded(
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Semantics(
          button: true,
          selected: isSelected,
          label: label,
          child: GestureDetector(
            onTap: () => onTap(index),
            behavior: HitTestBehavior.opaque,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: SanityMotion.fast,
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? SanityColors.primary.withOpacity(0.14)
                        : Colors.transparent,
                    borderRadius: SanityRadius.fullAll,
                  ),
                  child: Icon(
                    icon,
                    color: isSelected
                        ? SanityColors.primary
                        : SanityColors.stone,
                    size: 21,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isSelected
                        ? SanityColors.primary
                        : SanityColors.stone,
                    fontSize: 10,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
