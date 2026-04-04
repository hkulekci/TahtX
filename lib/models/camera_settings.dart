class CameraSettings {
  final String ipAddress;
  final int port;
  final String username;
  final String password;
  final String? manualRtspUrl;
  final String? selectedProfileToken;

  const CameraSettings({
    this.ipAddress = '',
    this.port = 80,
    this.username = 'admin',
    this.password = '',
    this.manualRtspUrl,
    this.selectedProfileToken,
  });

  CameraSettings copyWith({
    String? ipAddress,
    int? port,
    String? username,
    String? password,
    String? manualRtspUrl,
    String? selectedProfileToken,
  }) {
    return CameraSettings(
      ipAddress: ipAddress ?? this.ipAddress,
      port: port ?? this.port,
      username: username ?? this.username,
      password: password ?? this.password,
      manualRtspUrl: manualRtspUrl ?? this.manualRtspUrl,
      selectedProfileToken: selectedProfileToken ?? this.selectedProfileToken,
    );
  }

  String get onvifUrl => 'http://$ipAddress:$port/onvif/device_service';

  bool get isValid => ipAddress.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'ipAddress': ipAddress,
        'port': port,
        'username': username,
        'password': password,
        'manualRtspUrl': manualRtspUrl,
        'selectedProfileToken': selectedProfileToken,
      };

  factory CameraSettings.fromJson(Map<String, dynamic> json) {
    return CameraSettings(
      ipAddress: json['ipAddress'] as String? ?? '',
      port: json['port'] as int? ?? 80,
      username: json['username'] as String? ?? 'admin',
      password: json['password'] as String? ?? '',
      manualRtspUrl: json['manualRtspUrl'] as String?,
      selectedProfileToken: json['selectedProfileToken'] as String?,
    );
  }
}
