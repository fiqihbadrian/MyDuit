import 'package:flutter/material.dart';

import '../services/icon_catalog.dart';

class IconPickerDialog extends StatefulWidget {
  final int? initialIcon;

  const IconPickerDialog({super.key, this.initialIcon});

  @override
  State<IconPickerDialog> createState() => _IconPickerDialogState();
}

class _IconPickerDialogState extends State<IconPickerDialog> {
  int? selectedIcon;
  final TextEditingController _search = TextEditingController();
  String _query = '';
  bool _showAll = false;
  bool _catalogReady = false;

  // Daftar icon yang banyak dan berguna untuk kategori keuangan & wallet
  final List<IconData> icons = [
    // Wallet & Money - BANYAK PILIHAN UNTUK WALLET
    Icons.account_balance_wallet,
    Icons.wallet,
    Icons.savings,
    Icons.account_balance,
    Icons.attach_money, Icons.monetization_on, Icons.paid, Icons.payments,
    Icons.currency_exchange,
    Icons.money,
    Icons.money_off,
    Icons.wallet_giftcard,
    Icons.credit_card, Icons.credit_score, Icons.payment, Icons.price_check,
    Icons.account_balance_rounded, Icons.account_box, Icons.password,
    Icons.shield, Icons.vpn_key, Icons.lock, Icons.lock_open, Icons.security,

    // Banks & Financial
    Icons.business, Icons.business_center, Icons.corporate_fare,
    Icons.domain, Icons.apartment, Icons.location_city,

    // Digital & Crypto
    Icons.currency_bitcoin, Icons.generating_tokens, Icons.token,
    Icons.qr_code, Icons.qr_code_scanner, Icons.mobile_friendly,

    // Food & Drink
    Icons.restaurant, Icons.local_cafe, Icons.local_bar, Icons.fastfood,
    Icons.lunch_dining, Icons.dinner_dining, Icons.breakfast_dining,
    Icons.local_pizza, Icons.icecream, Icons.cake, Icons.coffee,
    Icons.ramen_dining, Icons.rice_bowl, Icons.tapas, Icons.wine_bar,

    // Transportation
    Icons.directions_car, Icons.directions_bus, Icons.train, Icons.flight,
    Icons.directions_bike, Icons.motorcycle, Icons.local_taxi, Icons.subway,
    Icons.directions_boat, Icons.airport_shuttle, Icons.electric_scooter,
    Icons.local_shipping, Icons.local_gas_station, Icons.ev_station,
    Icons.car_rental, Icons.car_repair, Icons.two_wheeler,

    // Shopping
    Icons.shopping_bag, Icons.shopping_cart, Icons.local_mall,
    Icons.shopping_basket, Icons.store, Icons.storefront,
    Icons.local_grocery_store, Icons.local_convenience_store,

    // Entertainment
    Icons.movie, Icons.theaters, Icons.music_note, Icons.sports_esports,
    Icons.videogame_asset, Icons.casino, Icons.celebration, Icons.sports_soccer,
    Icons.sports_basketball, Icons.sports_tennis, Icons.stadium,
    Icons.attractions, Icons.festival, Icons.nightlife, Icons.park,

    // Bills & Utilities
    Icons.receipt, Icons.receipt_long, Icons.electric_bolt, Icons.water_drop,
    Icons.wifi, Icons.phone_android, Icons.laptop, Icons.tv,
    Icons.router, Icons.devices, Icons.phonelink, Icons.tablet_mac,

    // Health & Fitness
    Icons.fitness_center, Icons.medical_services, Icons.local_hospital,
    Icons.healing, Icons.medication, Icons.favorite, Icons.spa,
    Icons.self_improvement, Icons.sports_gymnastics, Icons.monitor_heart,
    Icons.psychology, Icons.accessible,

    // Education
    Icons.school, Icons.book, Icons.library_books, Icons.menu_book,
    Icons.auto_stories, Icons.history_edu, Icons.backpack,
    Icons.calculate, Icons.science, Icons.biotech,

    // Work & Income
    Icons.work, Icons.work_outline, Icons.engineering, Icons.construction,
    Icons.handyman, Icons.agriculture, Icons.factory, Icons.warehouse,

    // Home & Living
    Icons.home, Icons.house, Icons.bed, Icons.weekend, Icons.chair,
    Icons.kitchen, Icons.bathtub, Icons.shower, Icons.checkroom,
    Icons.countertops, Icons.microwave, Icons.blender, Icons.coffee_maker,

    // Gifts & Donations
    Icons.card_giftcard, Icons.redeem, Icons.volunteer_activism,
    Icons.favorite_border, Icons.loyalty, Icons.local_offer,

    // Travel & Vacation
    Icons.luggage, Icons.beach_access, Icons.hotel, Icons.apartment,
    Icons.holiday_village, Icons.tour, Icons.map, Icons.explore,
    Icons.hiking, Icons.sailing, Icons.kayaking,

    // Pets
    Icons.pets, Icons.cruelty_free,

    // Technology
    Icons.computer, Icons.phone_iphone, Icons.headphones, Icons.camera,
    Icons.videocam, Icons.mouse, Icons.keyboard, Icons.tablet,
    Icons.watch, Icons.smart_display, Icons.speaker, Icons.headset,

    // Beauty & Care
    Icons.face, Icons.face_retouching_natural, Icons.face_2,
    Icons.content_cut, Icons.brush,

    // Children & Baby
    Icons.child_care, Icons.child_friendly, Icons.baby_changing_station,
    Icons.stroller, Icons.toys,

    // Emergency & Safety
    Icons.emergency, Icons.local_fire_department, Icons.local_police,
    Icons.verified_user, Icons.health_and_safety,

    // Miscellaneous
    Icons.category, Icons.label, Icons.bookmark, Icons.star,
    Icons.lightbulb, Icons.emoji_emotions, Icons.mood, Icons.thumb_up,
    Icons.check_circle, Icons.cancel, Icons.help, Icons.info,
    Icons.warning, Icons.priority_high, Icons.trending_up, Icons.trending_down,
    Icons.swap_horiz, Icons.swap_vert, Icons.compare_arrows,
    Icons.sync, Icons.loop, Icons.autorenew, Icons.all_inclusive,
    Icons.diamond, Icons.stars, Icons.cloud, Icons.wb_sunny,
  ];

  @override
  void initState() {
    super.initState();
    selectedIcon = widget.initialIcon;
    IconCatalog.ensureLoaded().then((_) {
      if (mounted) setState(() => _catalogReady = true);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<String> _catalogNames() {
    final q = _query.trim();
    if (q.isEmpty) return IconCatalog.names;
    return IconCatalog.search(q);
  }

  @override
  Widget build(BuildContext context) {
    final useCatalog = _query.trim().isNotEmpty || _showAll;
    final catalogNames = useCatalog ? _catalogNames() : const <String>[];
    final loading = useCatalog && !_catalogReady;
    final itemCount = useCatalog ? catalogNames.length : icons.length;
    return Dialog(
      backgroundColor: const Color(0xFF1C1C1E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(16),
        constraints: const BoxConstraints(maxHeight: 620),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Pilih Icon',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFFFFFFF),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Color(0xFFA1A1A6)),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 4),
            TextField(
              controller: _search,
              style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 14),
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Cari icon (kopi, rocket, pets...)',
                hintStyle: const TextStyle(
                  color: Color(0xFF8E8E93),
                  fontSize: 13,
                ),
                prefixIcon: const Icon(
                  Icons.search,
                  color: Color(0xFFA1A1A6),
                  size: 20,
                ),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(
                          Icons.close,
                          color: Color(0xFFA1A1A6),
                          size: 18,
                        ),
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                        },
                      ),
                filled: true,
                fillColor: const Color(0xFF2C2C2E),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 11),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFAFCBEE)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _query.trim().isNotEmpty
                        ? '${catalogNames.length} icon ditemukan'
                        : (_showAll
                              ? 'Semua icon (${IconCatalog.count})'
                              : 'Icon populer'),
                    style: const TextStyle(
                      color: Color(0xFFA1A1A6),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (_query.trim().isEmpty && _catalogReady)
                  TextButton(
                    onPressed: () => setState(() => _showAll = !_showAll),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFAFCBEE),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      _showAll ? 'Populer' : 'Semua (${IconCatalog.count})',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),

            // Icon Grid
            Expanded(
              child: loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFFAFCBEE),
                      ),
                    )
                  : itemCount == 0
                  ? const Center(
                      child: Text(
                        'Icon tidak ditemukan. Coba nama lain.',
                        style: TextStyle(
                          color: Color(0xFFA1A1A6),
                          fontSize: 12.5,
                        ),
                      ),
                    )
                  : GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 5,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                      itemCount: itemCount,
                      itemBuilder: (context, index) {
                        final IconData icon;
                        final String name;
                        if (useCatalog) {
                          name = catalogNames[index];
                          icon = IconData(
                            IconCatalog.codePointForName(name) ?? 0,
                            fontFamily: 'MaterialIcons',
                          );
                        } else {
                          icon = icons[index];
                          name =
                              IconCatalog.nameForCodePoint(icon.codePoint) ??
                              icon.codePoint.toRadixString(16);
                        }
                        final isSelected = selectedIcon == icon.codePoint;
                        return Tooltip(
                          message: name.replaceAll('_', ' '),
                          waitDuration: const Duration(milliseconds: 400),
                          child: GestureDetector(
                            onTap: () {
                              setState(() => selectedIcon = icon.codePoint);
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFFAFCBEE).withOpacity(0.2)
                                    : const Color(0xFF1C1C1E),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFFAFCBEE)
                                      : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                              child: Icon(
                                icon,
                                color: isSelected
                                    ? const Color(0xFFAFCBEE)
                                    : const Color(0xFFA1A1A6),
                                size: 28,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),

            const SizedBox(height: 16),

            // Buttons
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: const Color(0xFF1C1C1E),
                    ),
                    child: Text(
                      'Batal',
                      style: TextStyle(color: const Color(0xFFA1A1A6)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: selectedIcon != null
                        ? () => Navigator.pop(context, selectedIcon)
                        : null,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: const Color(0xFFAFCBEE),
                    ),
                    child: const Text(
                      'Pilih',
                      style: TextStyle(
                        color: const Color(0xFF000000),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
