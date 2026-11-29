import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/sanity_theme.dart';
import 'color_wheel.dart';

/// Colour block for the wallet form.
///
/// Presets cover the common case and stay one tap away. Anything else opens a
/// wheel in its own sheet: a wheel parked permanently on the form invites
/// fiddling with a colour that was already fine, and it pushes the fields that
/// actually matter off the screen.
class WalletColorSection extends StatefulWidget {
  final Color color;
  final ValueChanged<Color> onChanged;
  final List<Color> presets;

  const WalletColorSection({
    super.key,
    required this.color,
    required this.onChanged,
    required this.presets,
  });

  @override
  State<WalletColorSection> createState() => _WalletColorSectionState();
}

class _WalletColorSectionState extends State<WalletColorSection> {
  static const String _recentKey = 'recent_wallet_colors';
  static const String _customKey = 'custom_wallet_color';
  static const int _maxRecent = 6;

  /// The custom colour last settled on, held separately from [widget.color] so
  /// that picking a preset afterwards does not erase it from the row.
  Color? _custom;
  List<Color> _recent = const [];

  @override
  void initState() {
    super.initState();
    if (!_isPreset(widget.color)) _custom = widget.color;
    _load();
  }

  @override
  void didUpdateWidget(covariant WalletColorSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.color != widget.color && !_isPreset(widget.color)) {
      _custom = widget.color;
    }
  }

  bool _isPreset(Color color) =>
      widget.presets.any((preset) => preset.toARGB32() == color.toARGB32());

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getStringList(_recentKey) ?? const [];
      final custom = _parseHex(prefs.getString(_customKey) ?? '');
      if (!mounted) return;
      setState(() {
        _recent = stored.map(_parseHex).whereType<Color>().toList();
        _custom ??= custom;
      });
    } catch (_) {
      // Both are conveniences; a storage failure just leaves the row shorter.
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_recentKey, _recent.map(_hexOf).toList());
      if (_custom != null) await prefs.setString(_customKey, _hexOf(_custom!));
    } catch (_) {
      // The in-memory row is still correct for this session.
    }
  }

  void _remember(Color color) {
    final value = _hexOf(color);
    _recent = <Color>[
      color,
      ..._recent.where((c) => _hexOf(c) != value),
    ].take(_maxRecent).toList();
    _persist();
  }

  Future<void> _openCustom() async {
    final picked = await showModalBottomSheet<Color>(
      context: context,
      isScrollControlled: true,
      backgroundColor: SanityColors.bone,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(SanityRadius.lg)),
      ),
      builder: (context) => _CustomColorSheet(
        initial: _custom ?? widget.color,
        recents: _recent,
      ),
    );

    if (picked == null || !mounted) return;
    setState(() => _custom = picked);
    widget.onChanged(picked);
    _remember(picked);
  }

  void _choose(Color color) {
    widget.onChanged(color);
    _remember(color);
  }

  static String _hexOf(Color color) => '#'
      '${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';

  static Color? _parseHex(String raw) {
    final cleaned = raw.replaceAll('#', '').trim();
    if (cleaned.length != 6) return null;
    final value = int.tryParse(cleaned, radix: 16);
    return value == null ? null : Color(0xFF000000 | value);
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color;
    final customActive = !_isPreset(color);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Warna',
          style: SanityType.bodySm().copyWith(
            color: SanityColors.body,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: SanitySpacing.md),
        Wrap(
          spacing: SanitySpacing.md,
          runSpacing: SanitySpacing.md,
          children: [
            for (final preset in widget.presets)
              _Swatch(
                color: preset,
                selected: preset.toARGB32() == color.toARGB32(),
                onTap: () => _choose(preset),
              ),
            _customTile(active: customActive),
          ],
        ),
        const SizedBox(height: SanitySpacing.sm),
        Text(
          'Ketuk Custom untuk memilih warna sendiri.',
          style: SanityType.caption().copyWith(color: SanityColors.stone),
        ),
      ],
    );
  }

  /// The entry point to the wheel. It doubles as the custom swatch once a
  /// colour has been chosen, so the row shows what is selected either way.
  Widget _customTile({required bool active}) {
    final custom = _custom;
    final filled = custom != null;

    return Semantics(
      button: true,
      label: 'Pilih warna custom',
      child: GestureDetector(
        onTap: _openCustom,
        child: AnimatedContainer(
          duration: SanityMotion.fast,
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: filled ? custom : SanityColors.surface,
            borderRadius: SanityRadius.lgAll,
            border: Border.all(
              color: active
                  ? SanityColors.ink
                  : (filled ? const Color(0x22FFFFFF) : SanityColors.dividerDark),
              width: active ? 2 : 1,
            ),
          ),
          child: active
              ? Icon(
                  Icons.check,
                  size: 18,
                  color: ThemeData.estimateBrightnessForColor(
                              filled ? custom : SanityColors.surface) ==
                          Brightness.light
                      ? SanityColors.canvas
                      : SanityColors.ink,
                )
              : Icon(
                  Icons.palette_outlined,
                  size: 18,
                  color: filled ? const Color(0xCCFFFFFF) : SanityColors.stone,
                ),
        ),
      ),
    );
  }
}

/// The wheel, in its own sheet. Edits are local until "Pakai warna ini" is
/// pressed, so the wallet only ever holds a colour the user committed to.
class _CustomColorSheet extends StatefulWidget {
  final Color initial;
  final List<Color> recents;

  const _CustomColorSheet({required this.initial, required this.recents});

  @override
  State<_CustomColorSheet> createState() => _CustomColorSheetState();
}

class _CustomColorSheetState extends State<_CustomColorSheet> {
  late double _hue;
  late double _sat;
  late double _val;
  late final TextEditingController _hex;
  late final FocusNode _hexFocus;

  @override
  void initState() {
    super.initState();
    _adopt(widget.initial);
    _hex = TextEditingController(text: _hexOf(widget.initial));
    _hexFocus = FocusNode();
    _hexFocus.addListener(() {
      // Re-sync on blur, so a half-typed value that never became a colour does
      // not linger in the field.
      if (!_hexFocus.hasFocus) _syncHex();
    });
  }

  @override
  void dispose() {
    _hex.dispose();
    _hexFocus.dispose();
    super.dispose();
  }

  void _adopt(Color color) {
    final hsv = HSVColor.fromColor(color);
    _hue = hsv.hue;
    _sat = hsv.saturation;
    _val = hsv.value;
  }

  Color get _color => HSVColor.fromAHSV(1, _hue, _sat, _val).toColor();

  /// Repaints and rewrites the hex as the wheel moves, which is the whole point
  /// of showing a code next to a wheel.
  void _emit(Color color) {
    setState(() => _adopt(color));
    _syncHex();
  }

  static String _hexOf(Color color) => '#'
      '${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';

  static Color? _parseHex(String raw) {
    final cleaned = raw.replaceAll('#', '').trim();
    if (cleaned.length != 6) return null;
    final value = int.tryParse(cleaned, radix: 16);
    return value == null ? null : Color(0xFF000000 | value);
  }

  void _syncHex() {
    final text = _hexOf(_color);
    if (_hex.text == text) return;
    _hex.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  /// Typing a complete hex moves the wheel too, so the two inputs stay one
  /// control. An incomplete value is left alone rather than rewritten —
  /// resyncing mid-keystroke would delete what the user is still typing.
  void _onHexChanged(String raw) {
    final parsed = _parseHex(raw);
    if (parsed != null) _emit(parsed);
  }

  void _submitHex(String raw) {
    final parsed = _parseHex(raw);
    if (parsed == null) {
      _syncHex();
      return;
    }
    _emit(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final color = _color;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: SanitySpacing.xl,
          right: SanitySpacing.xl,
          top: SanitySpacing.lg,
          bottom: MediaQuery.of(context).viewInsets.bottom + SanitySpacing.lg,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: SanityColors.dividerDark,
                    borderRadius: SanityRadius.fullAll,
                  ),
                ),
              ),
              const SizedBox(height: SanitySpacing.lg),
              Text('Warna Custom', style: SanityType.headingMd()),
              const SizedBox(height: SanitySpacing.lg),

              _preview(color),
              const SizedBox(height: SanitySpacing.lg),

              Center(
                child: ColorWheel(
                  hue: _hue,
                  saturation: _sat,
                  value: _val,
                  size: 200,
                  onChanged: _emit,
                ),
              ),
              const SizedBox(height: SanitySpacing.lg),

              _brightnessRow(),
              const SizedBox(height: SanitySpacing.md),
              _hexField(),

              if (widget.recents.isNotEmpty) ...[
                const SizedBox(height: SanitySpacing.lg),
                Text(
                  'Terakhir dipakai',
                  style: SanityType.caption().copyWith(color: SanityColors.stone),
                ),
                const SizedBox(height: SanitySpacing.sm),
                Wrap(
                  spacing: SanitySpacing.sm,
                  children: [
                    for (final recent in widget.recents)
                      _Swatch(
                        color: recent,
                        selected: recent.toARGB32() == color.toARGB32(),
                        size: 36,
                        onTap: () => _emit(recent),
                      ),
                  ],
                ),
              ],

              const SizedBox(height: SanitySpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: SanitySpacing.md),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context, color),
                      child: const Text('Pakai warna ini'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Swatch, hex, and channels together: the colour as pigment and as data.
  Widget _preview(Color color) {
    final argb = color.toARGB32();
    final r = (argb >> 16) & 0xFF;
    final g = (argb >> 8) & 0xFF;
    final b = argb & 0xFF;

    return Container(
      padding: const EdgeInsets.all(SanitySpacing.md),
      decoration: BoxDecoration(
        color: SanityColors.surface,
        borderRadius: SanityRadius.lgAll,
        border: Border.all(color: SanityColors.dividerDark),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: color,
              borderRadius: SanityRadius.lgAll,
              border: Border.all(color: const Color(0x33FFFFFF)),
            ),
          ),
          const SizedBox(width: SanitySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _hexOf(color),
                  style: SanityType.codeMd().copyWith(color: SanityColors.ink),
                ),
                const SizedBox(height: SanitySpacing.xxs),
                Text(
                  'R $r  ·  G $g  ·  B $b',
                  style: SanityType.codeSm().copyWith(color: SanityColors.stone),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _brightnessRow() {
    return Row(
      children: [
        const Icon(Icons.brightness_6_outlined, size: 16, color: SanityColors.body),
        const SizedBox(width: SanitySpacing.sm),
        Text(
          'Kecerahan',
          style: SanityType.caption().copyWith(color: SanityColors.body),
        ),
        Expanded(
          child: Slider(
            value: _val,
            onChanged: (value) => _emit(HSVColor.fromAHSV(1, _hue, _sat, value).toColor()),
          ),
        ),
      ],
    );
  }

  Widget _hexField() {
    return Row(
      children: [
        Text('Hex', style: SanityType.caption().copyWith(color: SanityColors.body)),
        const SizedBox(width: SanitySpacing.md),
        Expanded(
          child: TextField(
            controller: _hex,
            focusNode: _hexFocus,
            textCapitalization: TextCapitalization.characters,
            style: SanityType.codeMd().copyWith(color: SanityColors.ink),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[#0-9a-fA-F]')),
              LengthLimitingTextInputFormatter(7),
            ],
            onChanged: _onHexChanged,
            onSubmitted: _submitHex,
            decoration: const InputDecoration(
              isDense: true,
              hintText: '#AFCBEE',
              prefixIcon: Icon(Icons.tag, size: 16),
            ),
          ),
        ),
      ],
    );
  }
}

/// One tappable colour. Shared by the preset row, the custom tile, and the
/// recent row so a swatch always looks and behaves the same.
class _Swatch extends StatelessWidget {
  final Color color;
  final bool selected;
  final double size;
  final VoidCallback onTap;

  const _Swatch({
    required this.color,
    required this.selected,
    required this.onTap,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    final isLight = ThemeData.estimateBrightnessForColor(color) == Brightness.light;

    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: SanityMotion.fast,
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color,
            borderRadius: SanityRadius.lgAll,
            border: Border.all(
              color: selected ? SanityColors.ink : const Color(0x22FFFFFF),
              width: selected ? 2 : 1,
            ),
          ),
          child: selected
              ? Icon(
                  Icons.check,
                  size: size * 0.42,
                  color: isLight ? SanityColors.canvas : SanityColors.ink,
                )
              : null,
        ),
      ),
    );
  }
}
