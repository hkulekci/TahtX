import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';
import '../models/camera_settings.dart';

class OnvifProfile {
  final String token;
  final String name;
  final int? width;
  final int? height;

  OnvifProfile({
    required this.token,
    required this.name,
    this.width,
    this.height,
  });

  int get resolution => (width ?? 0) * (height ?? 0);

  @override
  String toString() => '$name (${width}x$height)';
}

class OnvifService {
  String? _mediaServiceUrl;

  // Common ONVIF device service paths to try
  static const _devicePaths = [
    '/onvif/device_service',
    '/onvif/devices',
    '/onvif/service',
    '/onvif',
  ];

  String _createNonce() {
    final random = Random.secure();
    final nonceBytes = List<int>.generate(20, (_) => random.nextInt(256));
    return base64Encode(nonceBytes);
  }

  String _createSecurityHeader(String username, String password) {
    final nonce = _createNonce();
    final created = DateTime.now().toUtc().toIso8601String();
    final nonceBytes = base64Decode(nonce);
    final createdBytes = utf8.encode(created);
    final passwordBytes = utf8.encode(password);

    final combined = <int>[...nonceBytes, ...createdBytes, ...passwordBytes];
    final digest = sha1.convert(combined);
    final passwordDigest = base64Encode(digest.bytes);

    return '''
    <s:Header>
      <Security xmlns="http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-wssecurity-secext-1.0.xsd">
        <UsernameToken>
          <Username>$username</Username>
          <Password Type="http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-username-token-profile-1.0#PasswordDigest">$passwordDigest</Password>
          <Nonce EncodingType="http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-soap-message-security-1.0#Base64Binary">$nonce</Nonce>
          <Created xmlns="http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-wssecurity-utility-1.0.xsd">$created</Created>
        </UsernameToken>
      </Security>
    </s:Header>''';
  }

  String _buildSoapEnvelope(String body, String username, String password,
      {String extraNamespaces = ''}) {
    final securityHeader = _createSecurityHeader(username, password);
    return '''<?xml version="1.0" encoding="UTF-8"?>
<s:Envelope xmlns:s="http://www.w3.org/2003/05/soap-envelope"
            xmlns:trt="http://www.onvif.org/ver10/media/wsdl"
            xmlns:tt="http://www.onvif.org/ver10/schema"
            xmlns:tds="http://www.onvif.org/ver10/device/wsdl"
            $extraNamespaces>
  $securityHeader
  <s:Body>
    $body
  </s:Body>
</s:Envelope>''';
  }

  Future<String> _sendRequest(String url, String soapBody) async {
    final response = await http
        .post(
          Uri.parse(url),
          headers: {'Content-Type': 'application/soap+xml; charset=utf-8'},
          body: soapBody,
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      final bodySnippet = response.body.length > 200
          ? response.body.substring(0, 200)
          : response.body;
      throw OnvifException(
        'HTTP ${response.statusCode}: $bodySnippet',
      );
    }

    return response.body;
  }

  /// Discover the correct device service URL by trying common paths
  Future<String> _findDeviceServiceUrl(CameraSettings settings) async {
    final baseUrl = 'http://${settings.ipAddress}:${settings.port}';
    final errors = <String>[];

    for (final path in _devicePaths) {
      final url = '$baseUrl$path';
      try {
        final body = _buildSoapEnvelope(
          '<tds:GetCapabilities><tds:Category>All</tds:Category></tds:GetCapabilities>',
          settings.username,
          settings.password,
        );
        await _sendRequest(url, body);
        return url; // This path works
      } catch (e) {
        errors.add('$path: $e');
      }
    }

    throw OnvifException(
      'ONVIF servisi bulunamadi. Kamerada ONVIF aktif mi?\n'
      'Denenen yollar:\n${errors.join('\n')}',
    );
  }

  /// Get the media service URL from camera capabilities
  Future<String> _getMediaServiceUrl(CameraSettings settings) async {
    if (_mediaServiceUrl != null) return _mediaServiceUrl!;

    final deviceUrl = await _findDeviceServiceUrl(settings);

    final body = _buildSoapEnvelope(
      '<tds:GetCapabilities><tds:Category>Media</tds:Category></tds:GetCapabilities>',
      settings.username,
      settings.password,
    );

    final responseXml = await _sendRequest(deviceUrl, body);
    final document = XmlDocument.parse(responseXml);

    // Look for Media XAddr in capabilities
    final mediaElements = document.findAllElements('Media');
    for (final media in mediaElements) {
      final xAddr = media.findAllElements('XAddr').firstOrNull;
      if (xAddr != null && xAddr.innerText.isNotEmpty) {
        _mediaServiceUrl = xAddr.innerText;
        return _mediaServiceUrl!;
      }
    }

    // Fallback: try common media service paths
    final baseUrl = 'http://${settings.ipAddress}:${settings.port}';
    final mediaPaths = [
      '/onvif/media_service',
      '/onvif/media',
      '/onvif/Media',
    ];

    for (final path in mediaPaths) {
      final mediaUrl = '$baseUrl$path';
      try {
        final testBody = _buildSoapEnvelope(
          '<trt:GetProfiles/>',
          settings.username,
          settings.password,
        );
        await _sendRequest(mediaUrl, testBody);
        _mediaServiceUrl = mediaUrl;
        return _mediaServiceUrl!;
      } catch (_) {}
    }

    // Last resort: use device URL for media requests too
    _mediaServiceUrl = deviceUrl;
    return _mediaServiceUrl!;
  }

  Future<List<OnvifProfile>> getProfiles(CameraSettings settings) async {
    final mediaUrl = await _getMediaServiceUrl(settings);

    final body = _buildSoapEnvelope(
      '<trt:GetProfiles/>',
      settings.username,
      settings.password,
    );

    final responseXml = await _sendRequest(mediaUrl, body);
    final document = XmlDocument.parse(responseXml);

    final profiles = <OnvifProfile>[];

    // Try with namespace first, then without
    var profileElements = document.findAllElements('Profiles',
        namespace: 'http://www.onvif.org/ver10/media/wsdl');

    if (profileElements.isEmpty) {
      profileElements = document.findAllElements('Profiles');
    }

    for (final element in profileElements) {
      profiles.add(_parseProfile(element));
    }

    return profiles;
  }

  OnvifProfile _parseProfile(XmlElement element) {
    final token = element.getAttribute('token') ?? '';
    final name =
        element.findAllElements('Name').firstOrNull?.innerText ?? token;

    int? width;
    int? height;

    final resolution = element.findAllElements('Resolution').firstOrNull;
    if (resolution != null) {
      width = int.tryParse(
          resolution.findAllElements('Width').firstOrNull?.innerText ?? '');
      height = int.tryParse(
          resolution.findAllElements('Height').firstOrNull?.innerText ?? '');
    }

    return OnvifProfile(
        token: token, name: name, width: width, height: height);
  }

  Future<String> getStreamUri(
      CameraSettings settings, String profileToken) async {
    final mediaUrl = await _getMediaServiceUrl(settings);

    final body = _buildSoapEnvelope(
      '''<trt:GetStreamUri>
        <trt:StreamSetup>
          <tt:Stream>RTP-Unicast</tt:Stream>
          <tt:Transport>
            <tt:Protocol>RTSP</tt:Protocol>
          </tt:Transport>
        </trt:StreamSetup>
        <trt:ProfileToken>$profileToken</trt:ProfileToken>
      </trt:GetStreamUri>''',
      settings.username,
      settings.password,
    );

    final responseXml = await _sendRequest(mediaUrl, body);
    final document = XmlDocument.parse(responseXml);

    // Try multiple ways to find the URI element
    String? uri;

    // 1. Try "Uri" element
    uri = document.findAllElements('Uri').firstOrNull?.innerText;

    // 2. Try "MediaUri" > "Uri"
    if (uri == null || uri.isEmpty) {
      final mediaUri = document.findAllElements('MediaUri').firstOrNull;
      uri = mediaUri?.findAllElements('Uri').firstOrNull?.innerText;
    }

    // 3. Try "GetStreamUriResponse" > any element containing rtsp://
    if (uri == null || uri.isEmpty) {
      final allElements = document.findAllElements('*');
      for (final el in allElements) {
        if (el.innerText.contains('rtsp://')) {
          uri = el.innerText;
          break;
        }
      }
    }

    // 4. Search raw XML for rtsp:// as last resort
    if (uri == null || uri.isEmpty) {
      final rtspMatch = RegExp(r'rtsp://[^\s<>"]+').firstMatch(responseXml);
      if (rtspMatch != null) {
        uri = rtspMatch.group(0);
      }
    }

    if (uri == null || uri.isEmpty) {
      // Include response snippet for debugging
      final snippet = responseXml.length > 500
          ? responseXml.substring(0, 500)
          : responseXml;
      throw OnvifException(
        'Stream URI bulunamadi.\nKamera yaniti:\n$snippet',
      );
    }

    // Add credentials to RTSP URL if not present
    if (uri.startsWith('rtsp://') &&
        !uri.contains('@') &&
        settings.username.isNotEmpty) {
      uri = uri.replaceFirst(
        'rtsp://',
        'rtsp://${Uri.encodeComponent(settings.username)}:${Uri.encodeComponent(settings.password)}@',
      );
    }

    return uri;
  }

  Future<String> getBestStreamUri(CameraSettings settings) async {
    final profiles = await getProfiles(settings);
    if (profiles.isEmpty) {
      // Profiles empty - try common RTSP URLs as fallback
      return _tryCommonRtspUrls(settings);
    }

    // Sort by resolution descending, pick the highest
    profiles.sort((a, b) => b.resolution.compareTo(a.resolution));
    final bestProfile = profiles.first;

    try {
      return await getStreamUri(settings, bestProfile.token);
    } catch (_) {
      // GetStreamUri failed, try common RTSP URLs
      return _tryCommonRtspUrls(settings);
    }
  }

  /// Try common RTSP URL patterns as fallback
  Future<String> _tryCommonRtspUrls(CameraSettings settings) async {
    final cred = settings.username.isNotEmpty
        ? '${Uri.encodeComponent(settings.username)}:${Uri.encodeComponent(settings.password)}@'
        : '';
    final ip = settings.ipAddress;

    final commonUrls = [
      'rtsp://$cred$ip:554/stream1',
      'rtsp://$cred$ip:554/cam/realmonitor?channel=1&subtype=0',
      'rtsp://$cred$ip:554/h264/ch1/main/av_stream',
      'rtsp://$cred$ip:554/Streaming/Channels/101',
      'rtsp://$cred$ip:554/live/ch00_0',
      'rtsp://$cred$ip:554/ch0_0.h264',
      'rtsp://$cred$ip:554/live0',
      'rtsp://$cred$ip:554/',
    ];

    // We can't easily test RTSP URLs without VLC, so return the most common one
    // The user can override with manual RTSP URL if needed
    throw OnvifException(
      'ONVIF ile stream URL alinamadi.\n\n'
      'Manuel RTSP URL deneyin:\n'
      '${commonUrls.take(4).join('\n')}',
    );
  }

  /// Reset cached URLs (call when camera settings change)
  void resetCache() {
    _mediaServiceUrl = null;
  }
}

class OnvifException implements Exception {
  final String message;
  OnvifException(this.message);

  @override
  String toString() => 'OnvifException: $message';
}
