import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../models/app_settings.dart';

class ImageFilterControls extends StatelessWidget {
  const ImageFilterControls({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SettingsProvider>();
    final filters = provider.filterSettings;
    final scale = provider.scaleFactor;

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 1.0,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Column(
            children: [
              // Drag handle
              Padding(
                padding: EdgeInsets.symmetric(vertical: 10 * scale),
                child: Container(
                  width: 40 * scale,
                  height: 4 * scale,
                  decoration: BoxDecoration(
                    color: Colors.grey,
                    borderRadius: BorderRadius.circular(2 * scale),
                  ),
                ),
              ),
              // Title
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16 * scale),
                child: Row(
                  children: [
                    Icon(Icons.tune, size: 24 * scale),
                    SizedBox(width: 8 * scale),
                    Text(
                      'Görüntü Filtreleri',
                      style: TextStyle(
                        fontSize: 18 * scale,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: Icon(Icons.close, size: 24 * scale),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, indent: 16 * scale, endIndent: 16 * scale),
              // Scrollable content
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: EdgeInsets.all(16 * scale),
                  children: [
                    // Presets section
                    Text(
                      'Hazır Ayarlar',
                      style: TextStyle(
                        fontSize: 16 * scale,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 12 * scale),
                    _buildPresetGrid(context, provider, scale),
                    SizedBox(height: 24 * scale),
                    // Color themes section
                    Text(
                      'Renk Temaları',
                      style: TextStyle(
                        fontSize: 16 * scale,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 12 * scale),
                    _buildColorThemeGrid(context, provider, scale),
                    SizedBox(height: 24 * scale),
                    // Whiteboard enhancement section
                    Text(
                      'Tahta Netleştirme',
                      style: TextStyle(
                        fontSize: 16 * scale,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8 * scale),
                    Card(
                      color: filters.whiteboardMode
                          ? Theme.of(context).colorScheme.primaryContainer
                          : null,
                      child: ListTile(
                        leading: Icon(Icons.auto_fix_high, size: 28 * scale),
                        title: Text(
                          'Tahta Modu',
                          style: TextStyle(
                              fontSize: 15 * scale,
                              fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'Yazıları siyah-beyaz netleştirir (GPU shader)',
                          style: TextStyle(fontSize: 12 * scale),
                        ),
                        trailing: Switch(
                          value: filters.whiteboardMode,
                          onChanged: (_) => provider.toggleWhiteboardMode(),
                        ),
                        onTap: () => provider.toggleWhiteboardMode(),
                      ),
                    ),
                    if (filters.whiteboardMode) ...[
                      SizedBox(height: 8 * scale),
                      _FilterSlider(
                        label: 'Eşik',
                        icon: Icons.tonality,
                        value: filters.wbThreshold,
                        min: 0.3,
                        max: 0.8,
                        scale: scale,
                        onChanged: (v) => provider.updateWbThreshold(v),
                      ),
                      SizedBox(height: 8 * scale),
                      _FilterSlider(
                        label: 'Sertlik',
                        icon: Icons.tune,
                        value: filters.wbSharpness,
                        min: 2.0,
                        max: 30.0,
                        scale: scale,
                        onChanged: (v) => provider.updateWbSharpness(v),
                      ),
                      SizedBox(height: 8 * scale),
                      _FilterSlider(
                        label: 'Aydınlık',
                        icon: Icons.wb_sunny,
                        value: filters.wbBrightness,
                        min: -0.15,
                        max: 0.2,
                        scale: scale,
                        onChanged: (v) => provider.updateWbBrightness(v),
                      ),
                      SizedBox(height: 8 * scale),
                      // Quick presets
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _wbPreset(context, provider, scale,
                                'Varsayılan', 0.55, 10.0, 0.05),
                            SizedBox(width: 8 * scale),
                            _wbPreset(context, provider, scale,
                                'Sert', 0.50, 25.0, 0.0),
                            SizedBox(width: 8 * scale),
                            _wbPreset(context, provider, scale,
                                'Yumuşak', 0.60, 5.0, 0.1),
                            SizedBox(width: 8 * scale),
                            _wbPreset(context, provider, scale,
                                'Koyu Tahta', 0.40, 15.0, 0.0),
                          ],
                        ),
                      ),
                    ],
                    SizedBox(height: 24 * scale),
                    // Sliders section
                    Text(
                      'Manuel Ayarlar',
                      style: TextStyle(
                        fontSize: 16 * scale,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 16 * scale),
                    _FilterSlider(
                      label: 'Kontrast',
                      icon: Icons.contrast,
                      value: filters.contrast,
                      min: 0.0,
                      max: 3.0,
                      scale: scale,
                      onChanged: (v) => provider.updateContrast(v),
                    ),
                    SizedBox(height: 12 * scale),
                    _FilterSlider(
                      label: 'Parlaklık',
                      icon: Icons.brightness_6,
                      value: filters.brightness,
                      min: 0.0,
                      max: 2.0,
                      scale: scale,
                      onChanged: (v) => provider.updateBrightness(v),
                    ),
                    SizedBox(height: 12 * scale),
                    _FilterSlider(
                      label: 'Keskinlik',
                      icon: Icons.deblur,
                      value: filters.sharpness,
                      min: 0.0,
                      max: 2.0,
                      scale: scale,
                      onChanged: (v) => provider.updateSharpness(v),
                    ),
                    SizedBox(height: 12 * scale),
                    _FilterSlider(
                      label: 'Renk Sıcaklığı',
                      icon: Icons.palette,
                      value: filters.hue,
                      min: -180.0,
                      max: 180.0,
                      scale: scale,
                      onChanged: (v) => provider.updateHue(v),
                    ),
                    SizedBox(height: 20 * scale),
                    // Invert toggle
                    _InvertTile(
                      isActive: filters.inverted,
                      scale: scale,
                      onPressed: () => provider.toggleInverted(),
                    ),
                    SizedBox(height: 32 * scale),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPresetGrid(
      BuildContext context, SettingsProvider provider, double scale) {
    final presets = [
      (FilterPreset.normal, 'Normal', Icons.brightness_auto, 'Varsayılan'),
      (FilterPreset.highContrast, 'Yüksek Kontrast', Icons.contrast,
          'Yazı okunurluğunu artırır'),
      (FilterPreset.inverted, 'Ters Renk', Icons.invert_colors,
          'Beyaz tahta → siyah arka plan'),
      (FilterPreset.nightMode, 'Gece Modu', Icons.nightlight,
          'Göz yorgunluğunu azaltır'),
    ];

    return Wrap(
      spacing: 8 * scale,
      runSpacing: 8 * scale,
      children: presets.map((preset) {
        final (value, title, icon, subtitle) = preset;
        final isActive = provider.appSettings.activePreset == value;

        return SizedBox(
          width: (MediaQuery.of(context).size.width / 2) - 24 * scale,
          child: Card(
            color: isActive
                ? Theme.of(context).colorScheme.primaryContainer
                : null,
            elevation: isActive ? 4 : 1,
            child: InkWell(
              onTap: () => provider.applyPreset(value),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: EdgeInsets.all(12 * scale),
                child: Row(
                  children: [
                    Icon(icon, size: 28 * scale),
                    SizedBox(width: 10 * scale),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: 14 * scale,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            subtitle,
                            style: TextStyle(
                              fontSize: 11 * scale,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isActive)
                      Icon(Icons.check_circle,
                          color: Colors.green, size: 22 * scale),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildColorThemeGrid(
      BuildContext context, SettingsProvider provider, double scale) {
    return Wrap(
      spacing: 8 * scale,
      runSpacing: 8 * scale,
      children: ColorTheme.values.map((theme) {
        final data = ColorThemeData.themes[theme]!;
        final isActive = provider.colorTheme == theme;
        final fgColor = Color(data.fgColor);
        final bgColor = Color(data.bgColor);

        return GestureDetector(
          onTap: () => provider.updateColorTheme(theme),
          child: Container(
            width: 90 * scale,
            height: 70 * scale,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(8 * scale),
              border: Border.all(
                color: isActive ? Colors.yellow : Colors.grey.shade600,
                width: isActive ? 3 * scale : 1,
              ),
            ),
            child: Stack(
              children: [
                Center(
                  child: Text(
                    'Aa',
                    style: TextStyle(
                      color: fgColor,
                      fontSize: 22 * scale,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (isActive)
                  Positioned(
                    top: 2,
                    right: 2,
                    child: Icon(Icons.check_circle,
                        color: Colors.yellow, size: 16 * scale),
                  ),
                Positioned(
                  bottom: 2 * scale,
                  left: 0,
                  right: 0,
                  child: Text(
                    data.name,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: fgColor,
                      fontSize: 8 * scale,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _wbPreset(BuildContext context, SettingsProvider provider,
      double scale, String label, double t, double s, double b) {
    return OutlinedButton(
      onPressed: () async {
        await provider.updateWbThreshold(t);
        await provider.updateWbSharpness(s);
        await provider.updateWbBrightness(b);
      },
      child: Text(label, style: TextStyle(fontSize: 12 * scale)),
    );
  }
}

class _InvertTile extends StatelessWidget {
  final bool isActive;
  final double scale;
  final VoidCallback onPressed;

  const _InvertTile({
    required this.isActive,
    required this.scale,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: isActive
          ? Theme.of(context).colorScheme.primaryContainer
          : null,
      child: ListTile(
        leading: Icon(Icons.invert_colors, size: 28 * scale),
        title: Text(
          'Renk İnversiyonu',
          style: TextStyle(fontSize: 15 * scale, fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'Siyah-beyaz renkleri tersine çevirir',
          style: TextStyle(fontSize: 12 * scale),
        ),
        trailing: Switch(
          value: isActive,
          onChanged: (_) => onPressed(),
        ),
        onTap: onPressed,
      ),
    );
  }
}

class _FilterSlider extends StatelessWidget {
  final String label;
  final IconData icon;
  final double value;
  final double min;
  final double max;
  final double scale;
  final ValueChanged<double> onChanged;

  const _FilterSlider({
    required this.label,
    required this.icon,
    required this.value,
    required this.min,
    required this.max,
    required this.scale,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 24 * scale),
        SizedBox(width: 8 * scale),
        SizedBox(
          width: 100 * scale,
          child: Text(
            label,
            style: TextStyle(fontSize: 14 * scale),
          ),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4 * scale,
              thumbShape:
                  RoundSliderThumbShape(enabledThumbRadius: 10 * scale),
              overlayShape:
                  RoundSliderOverlayShape(overlayRadius: 20 * scale),
            ),
            child: Slider(
              value: value,
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
        ),
        SizedBox(
          width: 48 * scale,
          child: Text(
            value.toStringAsFixed(1),
            style: TextStyle(fontSize: 13 * scale),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}
