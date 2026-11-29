import 'package:flutter/material.dart';
import 'color_wheel.dart';

class ColorPickerDialog extends StatefulWidget {
  final int? initialColor;
  
  const ColorPickerDialog({super.key, this.initialColor});

  @override
  State<ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<ColorPickerDialog> {
  int? selectedColor;
  late double _hue;
  late double _sat;
  late double _val;
  bool _showCustom = false;

  @override
  void initState() {
    super.initState();
    selectedColor = widget.initialColor;
    final hsv = HSVColor.fromColor(Color(selectedColor ?? 0xFFAFCBEE));
    _hue = hsv.hue;
    _sat = hsv.saturation;
    _val = hsv.value;
  }
  // Daftar warna yang menarik dan beragam untuk kategori
  final List<int> colors = [
    // Reds & Pinks
    0xFFEF4444, 0xFFFF1744, 0xFFD50000, 0xFFE91E63, 0xFFC2185B,
    0xFFEF4444, 0xFFFF80AB, 0xFFEF5350, 0xFFE57373,
    
    // Purples
    0xFF9C27B0, 0xFF7B1FA2, 0xFF4A148C, 0xFFAB47BC, 0xFF8E24AA,
    0xFFBA68C8, 0xFFCE93D8, 0xFFB8A5FF, 0xFF9575CD,
    
    // Blues
    0xFF2196F3, 0xFF1976D2, 0xFF0D47A1, 0xFF03A9F4, 0xFF0288D1,
    0xFF42A5F5, 0xFF64B5F6, 0xFF90CAF9, 0xFF4285F4,
    0xFFAFCBEE, 0xFF9EC8FF, 0xFF448AFF, 0xFF2979FF,
    
    // Cyans & Teals
    0xFF00BCD4, 0xFF0097A7, 0xFF006064, 0xFF00ACC1, 0xFF26C6DA,
    0xFF009688, 0xFF00796B, 0xFF004D40, 0xFF26A69A, 0xFF4DB6AC,
    
    // Greens
    0xFF19D600, 0xFF388E3C, 0xFF1B5E20, 0xFF43A047, 0xFF66BB6A,
    0xFF8BC34A, 0xFF689F38, 0xFF558B2F, 0xFF9CCC65, 0xFFAED581,
    0xFF00C853, 0xFF00E676,
    
    // Light Greens & Limes
    0xFFCDDC39, 0xFFAFB42B, 0xFF9E9D24, 0xFFD4E157, 0xFFDCE775,
    
    // Yellows & Ambers
    0xFFFFEB3B, 0xFFFBC02D, 0xFFF57F17, 0xFFFFF176, 0xFFFFF59D,
    0xFFFFC107, 0xFFFFB300, 0xFFFF8F00, 0xFFFFCA28, 0xFFFFD54F,
    0xFFFFD4A3,
    
    // Oranges
    0xFFF59E0B, 0xFFF57C00, 0xFFE65100, 0xFFFB8C00, 0xFFFF6F00,
    0xFFFFB74D, 0xFFFFCC80, 0xFFFF9E80,
    
    // Deep Oranges
    0xFFFF5722, 0xFFE64A19, 0xFFBF360C, 0xFFFF7043, 0xFFFF8A65,
    
    // Browns
    0xFF795548, 0xFF5D4037, 0xFF3E2723, 0xFF8D6E63, 0xFFA1887F,
    
    // Greys
    0xFF9E9E9E, 0xFF757575, 0xFF616161, 0xFF424242, 0xFF212121,
    0xFFBDBDBD, 0xFFE0E0E0, 0xFF78909C, 0xFF546E7A,
    
    // Blue Greys
    0xFF607D8B, 0xFF455A64, 0xFF37474F, 0xFF263238,
  ];

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF212121),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        padding: const EdgeInsets.all(16),
        constraints: const BoxConstraints(maxHeight: 500),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Pilih Warna',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFFFFFFF),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: const Color(0xFFB9B9B9)),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Divider(color: const Color(0xFFB9B9B9)),
            const SizedBox(height: 8),
            
            // Preview
            if (selectedColor != null) ...[
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Color(selectedColor!),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0x3DFFFFFF), width: 2),
                ),
              ),
              const SizedBox(height: 16),
            ],
            
            // Custom Color Toggle
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => setState(() => _showCustom = !_showCustom),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: _showCustom ? const Color(0xFF353535) : const Color(0xFF212121),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _showCustom ? const Color(0xFFAFCBEE) : const Color(0xFF353535),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.palette_outlined, size: 18, color: Color(0xFFAFCBEE)),
                    const SizedBox(width: 8),
                    const Text(
                      'Warna Custom (drag)',
                      style: TextStyle(color: const Color(0xFFFFFFFF), fontWeight: FontWeight.w600),
                    ),
                    const Spacer(),
                    Icon(
                      _showCustom ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                      size: 20,
                      color: const Color(0xFFB9B9B9),
                    ),
                  ],
                ),
              ),
            ),
            if (_showCustom) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF212121),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: ColorWheel(
                        hue: _hue,
                        saturation: _sat,
                        value: _val,
                        size: 180,
                        onChanged: (color) {
                          setState(() {
                            final hsv = HSVColor.fromColor(color);
                            _hue = hsv.hue;
                            _sat = hsv.saturation;
                            _val = hsv.value;
                            selectedColor = color.toARGB32();
                          });
                        },
                      ),
                    ),
                    // Brightness slider
                    Row(
                      children: [
                        const Icon(Icons.brightness_6_outlined, size: 16, color: const Color(0xFFB9B9B9)),
                        Expanded(
                          child: Slider(
                            value: _val,
                            onChanged: (v) {
                              setState(() {
                                _val = v;
                                selectedColor = HSVColor.fromAHSV(1, _hue, _sat, _val).toColor().toARGB32();
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),

            // Color Grid
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: colors.length,
                itemBuilder: (context, index) {
                  final color = colors[index];
                  final isSelected = selectedColor == color;
                  
                  return GestureDetector(
                    onTap: () {
                      setState(() => selectedColor = color);
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: Color(color),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected 
                              ? const Color(0xFFFFFFFF)
                              : Colors.transparent,
                          width: 3,
                        ),
                      ),
                      child: isSelected
                          ? const Icon(
                              Icons.check,
                              color: const Color(0xFFFFFFFF),
                              size: 24,
                            )
                          : null,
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
                      backgroundColor: const Color(0xFF212121)),
                    child: Text(
                      'Batal',
                      style: TextStyle(color: const Color(0xFFB9B9B9)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: selectedColor != null
                        ? () => Navigator.pop(context, selectedColor)
                        : null,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: const Color(0xFFAFCBEE)),
                    child: const Text(
                      'Pilih',
                      style: TextStyle(
                        color: const Color(0xFF0B0B0B),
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
