import 'package:flutter/material.dart';

import '../services/ai_chat_controller.dart';
import '../theme/sanity_theme.dart';

/// Bottom sheet untuk memilih ikon Asisten AI.
Future<void> showAiIconPicker(BuildContext context) async {
  final controller = AiChatController.instance;
  final selected = await showModalBottomSheet<int>(
    context: context,
    backgroundColor: SanityColors.surfaceCard,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: SanityColors.dividerDark,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Pilih ikon Asisten AI',
              style: TextStyle(
                color: SanityColors.ink,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Ikon ini dipakai di tombol AI, halaman chat, dan tab Minggu Ini.',
              style: TextStyle(color: SanityColors.body, fontSize: 12.5),
            ),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 4,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.92,
              children: [
                for (var i = 0; i < AiChatController.aiIcons.length; i++)
                  _iconOption(ctx, controller, i),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  if (selected != null) {
    await controller.setIconIndex(selected);
  }
}

Widget _iconOption(
    BuildContext context, AiChatController controller, int index) {
  final active = controller.iconIndex == index;
  return InkWell(
    onTap: () => Navigator.pop(context, index),
    borderRadius: BorderRadius.circular(16),
    child: Container(
      decoration: BoxDecoration(
        color: active ? SanityColors.primary.withOpacity(0.16) : SanityColors.canvas,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: active ? SanityColors.primary : SanityColors.dividerDark,
          width: active ? 1.4 : 1,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            AiChatController.aiIcons[index],
            size: 26,
            color: active ? SanityColors.primary : SanityColors.body,
          ),
          const SizedBox(height: 6),
          Text(
            AiChatController.aiIconLabels[index],
            style: TextStyle(
              color: active ? SanityColors.primary : SanityColors.body,
              fontSize: 11,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    ),
  );
}
