import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../providers/camera_provider.dart';
import '../models/camera_settings.dart';
import '../models/app_settings.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _ipController;
  late TextEditingController _portController;
  late TextEditingController _usernameController;
  late TextEditingController _passwordController;
  late TextEditingController _rtspController;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    final settings = context.read<SettingsProvider>().cameraSettings;
    _ipController = TextEditingController(text: settings.ipAddress);
    _portController = TextEditingController(text: settings.port.toString());
    _usernameController = TextEditingController(text: settings.username);
    _passwordController = TextEditingController(text: settings.password);
    _rtspController =
        TextEditingController(text: settings.manualRtspUrl ?? '');
  }

  @override
  void dispose() {
    _ipController.dispose();
    _portController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _rtspController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SettingsProvider>();
    final scale = provider.scaleFactor;

    return Scaffold(
      appBar: AppBar(
        title: Text('Ayarlar', style: TextStyle(fontSize: 18 * scale)),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: 24 * scale),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16 * scale),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 700;

            if (isNarrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildCameraSection(scale),
                  SizedBox(height: 16 * scale),
                  _buildUiSection(provider, scale),
                  SizedBox(height: 16 * scale),
                  _buildResetSection(provider, scale),
                ],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    children: [
                      _buildCameraSection(scale),
                      SizedBox(height: 16 * scale),
                      _buildResetSection(provider, scale),
                    ],
                  ),
                ),
                SizedBox(width: 24 * scale),
                Expanded(
                  child: _buildUiSection(provider, scale),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildCameraSection(double scale) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16 * scale),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kamera Ayarları',
              style: TextStyle(
                fontSize: 16 * scale,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 16 * scale),
            _buildTextField(
              controller: _ipController,
              label: 'IP Adresi',
              hint: '192.168.1.100',
              icon: Icons.router,
              scale: scale,
            ),
            SizedBox(height: 12 * scale),
            _buildTextField(
              controller: _portController,
              label: 'Port',
              hint: '80',
              icon: Icons.settings_ethernet,
              scale: scale,
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: 12 * scale),
            _buildTextField(
              controller: _usernameController,
              label: 'Kullanıcı Adı',
              hint: 'admin',
              icon: Icons.person,
              scale: scale,
            ),
            SizedBox(height: 12 * scale),
            _buildTextField(
              controller: _passwordController,
              label: 'Şifre',
              hint: '********',
              icon: Icons.lock,
              scale: scale,
              obscure: true,
            ),
            SizedBox(height: 20 * scale),
            const Divider(),
            SizedBox(height: 12 * scale),
            Text(
              'Manuel RTSP URL (opsiyonel)',
              style: TextStyle(
                fontSize: 13 * scale,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 8 * scale),
            _buildTextField(
              controller: _rtspController,
              label: 'RTSP URL',
              hint: 'rtsp://192.168.1.100:554/stream1',
              icon: Icons.link,
              scale: scale,
            ),
            SizedBox(height: 20 * scale),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _saveSettings,
                    icon: Icon(Icons.save, size: 20 * scale),
                    label: Text('Kaydet',
                        style: TextStyle(fontSize: 14 * scale)),
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 12 * scale),
                    ),
                  ),
                ),
                SizedBox(width: 12 * scale),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _testConnection,
                    icon: Icon(Icons.wifi_find, size: 20 * scale),
                    label: Text('Test Et',
                        style: TextStyle(fontSize: 14 * scale)),
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 12 * scale),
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

  Widget _buildUiSection(SettingsProvider provider, double scale) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16 * scale),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Görünüm Ayarları',
              style: TextStyle(
                fontSize: 16 * scale,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 16 * scale),
            Text('UI Boyutu', style: TextStyle(fontSize: 13 * scale)),
            SizedBox(height: 8 * scale),
            LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 360;
                return SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<UiSize>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: UiSize.small,
                        label: Text(
                          'Küçük',
                          style: TextStyle(fontSize: 11 * scale),
                          overflow: TextOverflow.ellipsis,
                        ),
                        icon: compact
                            ? null
                            : Icon(Icons.text_fields, size: 16 * scale),
                      ),
                      ButtonSegment(
                        value: UiSize.medium,
                        label: Text(
                          'Orta',
                          style: TextStyle(fontSize: 11 * scale),
                          overflow: TextOverflow.ellipsis,
                        ),
                        icon: compact
                            ? null
                            : Icon(Icons.text_fields, size: 20 * scale),
                      ),
                      ButtonSegment(
                        value: UiSize.large,
                        label: Text(
                          'Büyük',
                          style: TextStyle(fontSize: 11 * scale),
                          overflow: TextOverflow.ellipsis,
                        ),
                        icon: compact
                            ? null
                            : Icon(Icons.text_fields, size: 24 * scale),
                      ),
                      ButtonSegment(
                        value: UiSize.extraLarge,
                        label: Text(
                          compact ? 'Çok B.' : 'Çok Büyük',
                          style: TextStyle(fontSize: 11 * scale),
                          overflow: TextOverflow.ellipsis,
                        ),
                        icon: compact
                            ? null
                            : Icon(Icons.text_fields, size: 28 * scale),
                      ),
                    ],
                    selected: {provider.uiSize},
                    onSelectionChanged: (set) =>
                        provider.updateUiSize(set.first),
                  ),
                );
              },
            ),
            SizedBox(height: 24 * scale),
            Text(
              'Görüntü Preset',
              style: TextStyle(fontSize: 13 * scale),
            ),
            SizedBox(height: 8 * scale),
            ..._buildPresetTiles(provider, scale),
          ],
        ),
      ),
    );
  }

  Widget _buildResetSection(SettingsProvider provider, double scale) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16 * scale),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sıfırlama',
              style: TextStyle(
                fontSize: 16 * scale,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 12 * scale),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: provider.cropRegion.isActive
                    ? () {
                        provider.resetCrop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Bölge seçimi sıfırlandı')),
                        );
                      }
                    : null,
                icon: Icon(Icons.crop_free, size: 20 * scale),
                label: Text(
                  'Bölge Seçimini Sıfırla',
                  style: TextStyle(fontSize: 14 * scale),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.orange,
                  padding: EdgeInsets.symmetric(vertical: 12 * scale),
                ),
              ),
            ),
            SizedBox(height: 8 * scale),
            Text(
              provider.cropRegion.isActive
                  ? 'Aktif bölge seçimi var'
                  : 'Bölge seçimi yok',
              style: TextStyle(
                fontSize: 11 * scale,
                color: provider.cropRegion.isActive
                    ? Colors.yellow
                    : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildPresetTiles(SettingsProvider provider, double scale) {
    final presets = {
      FilterPreset.normal: ('Normal', Icons.brightness_auto, 'Varsayılan ayarlar'),
      FilterPreset.highContrast: (
        'Yüksek Kontrast',
        Icons.contrast,
        'Yazı okunurluğunu artırır'
      ),
      FilterPreset.inverted: (
        'Ters Renk',
        Icons.invert_colors,
        'Beyaz tahta → siyah arka plan'
      ),
      FilterPreset.nightMode: (
        'Gece Modu',
        Icons.nightlight,
        'Göz yorgunluğunu azaltır'
      ),
    };

    return presets.entries.map((entry) {
      final isActive = provider.appSettings.activePreset == entry.key;
      final (title, icon, subtitle) = entry.value;

      return Card(
        color: isActive
            ? Theme.of(context).colorScheme.primaryContainer
            : null,
        child: ListTile(
          leading: Icon(icon, size: 24 * scale),
          title: Text(title, style: TextStyle(fontSize: 14 * scale)),
          subtitle: Text(subtitle, style: TextStyle(fontSize: 11 * scale)),
          trailing: isActive
              ? Icon(Icons.check_circle, color: Colors.green, size: 24 * scale)
              : null,
          onTap: () => provider.applyPreset(entry.key),
          dense: true,
        ),
      );
    }).toList();
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required double scale,
    bool obscure = false,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      style: TextStyle(fontSize: 14 * scale),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 20 * scale),
        labelStyle: TextStyle(fontSize: 13 * scale),
        hintStyle: TextStyle(fontSize: 12 * scale),
        border: const OutlineInputBorder(),
        contentPadding: EdgeInsets.symmetric(
          horizontal: 12 * scale,
          vertical: 10 * scale,
        ),
      ),
    );
  }

  void _saveSettings() {
    final provider = context.read<SettingsProvider>();
    final rtspUrl = _rtspController.text.trim();

    provider.updateCameraSettings(CameraSettings(
      ipAddress: _ipController.text.trim(),
      port: int.tryParse(_portController.text.trim()) ?? 80,
      username: _usernameController.text.trim(),
      password: _passwordController.text.trim(),
      manualRtspUrl: rtspUrl.isEmpty ? null : rtspUrl,
    ));

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ayarlar kaydedildi')),
    );
  }

  void _testConnection() async {
    _saveSettings();
    final cameraProvider = context.read<CameraProvider>();
    final settingsProvider = context.read<SettingsProvider>();

    await cameraProvider.connect(settingsProvider.cameraSettings);

    if (!mounted) return;

    if (cameraProvider.isConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Bağlantı başarılı! URL: ${cameraProvider.streamUrl}'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.error, color: Colors.red),
              SizedBox(width: 8),
              Text('Bağlantı Hatası'),
            ],
          ),
          content: SingleChildScrollView(
            child: SelectableText(
              cameraProvider.errorMessage ?? 'Bilinmeyen hata',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tamam'),
            ),
          ],
        ),
      );
    }
  }
}
