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
    final theme = Theme.of(context);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12 * scale, vertical: 4 * scale),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(color: theme.dividerColor),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Preset buttons row
          Row(
            children: [
              Text(
                'Preset:',
                style: TextStyle(fontSize: 12 * scale, fontWeight: FontWeight.bold),
              ),
              SizedBox(width: 8 * scale),
              ..._buildPresetChips(context, provider, scale),
              const Spacer(),
              // Invert toggle
              _InvertButton(
                isActive: filters.inverted,
                scale: scale,
                onPressed: () => provider.toggleInverted(),
              ),
            ],
          ),
          SizedBox(height: 4 * scale),
          // Sliders row
          Row(
            children: [
              Expanded(
                child: _FilterSlider(
                  label: 'Kontrast',
                  value: filters.contrast,
                  min: 0.0,
                  max: 3.0,
                  scale: scale,
                  onChanged: (v) => provider.updateContrast(v),
                ),
              ),
              Expanded(
                child: _FilterSlider(
                  label: 'Parlaklik',
                  value: filters.brightness,
                  min: 0.0,
                  max: 2.0,
                  scale: scale,
                  onChanged: (v) => provider.updateBrightness(v),
                ),
              ),
              Expanded(
                child: _FilterSlider(
                  label: 'Keskinlik',
                  value: filters.sharpness,
                  min: 0.0,
                  max: 2.0,
                  scale: scale,
                  onChanged: (v) => provider.updateSharpness(v),
                ),
              ),
              Expanded(
                child: _FilterSlider(
                  label: 'Renk',
                  value: filters.hue,
                  min: -180.0,
                  max: 180.0,
                  scale: scale,
                  onChanged: (v) => provider.updateHue(v),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _buildPresetChips(
      BuildContext context, SettingsProvider provider, double scale) {
    final presets = {
      FilterPreset.normal: 'Normal',
      FilterPreset.highContrast: 'Yuksek Kontrast',
      FilterPreset.inverted: 'Ters Renk',
      FilterPreset.nightMode: 'Gece Modu',
    };

    return presets.entries.map((entry) {
      final isActive = provider.appSettings.activePreset == entry.key;
      return Padding(
        padding: EdgeInsets.only(right: 4 * scale),
        child: ChoiceChip(
          label: Text(
            entry.value,
            style: TextStyle(fontSize: 10 * scale),
          ),
          selected: isActive,
          onSelected: (_) => provider.applyPreset(entry.key),
          visualDensity: VisualDensity.compact,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      );
    }).toList();
  }
}

class _InvertButton extends StatelessWidget {
  final bool isActive;
  final double scale;
  final VoidCallback onPressed;

  const _InvertButton({
    required this.isActive,
    required this.scale,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(
        Icons.invert_colors,
        size: 20 * scale,
        color: isActive ? Theme.of(context).colorScheme.primary : null,
      ),
      onPressed: onPressed,
      tooltip: 'Renk Inversiyonu',
      visualDensity: VisualDensity.compact,
    );
  }
}

class _FilterSlider extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final double scale;
  final ValueChanged<double> onChanged;

  const _FilterSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.scale,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 10 * scale),
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 3 * scale,
            thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6 * scale),
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
