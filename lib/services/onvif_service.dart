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

  String _buildSoapEnvelope(String body, String username, String password) {
    final securityHeader = _createSecurityHeader(username, password);
    return '''<?xml version="1.0" encoding="UTF-8"?>
<s:Envelope xmlns:s="http://www.w3.org/2003/05/soap-envelope"
            xmlns:trt="http://www.onvif.org/ver10/media/wsdl"
            xmlns:tt="http://www.onvif.org/ver10/schema">
  $securityHeader
  <s:Body>
    $body
  </s:Body>
</s:Envelope>''';
  }

  Future<String> _sendRequest(String url, String soapBody) async {
    final response = await http.post(
      Uri.parse(url),
      headers: {'Content-Type': 'application/soap+xml; charset=utf-8'},
      body: soapBody,
    );

    if (response.statusCode != 200) {
      throw OnvifException(
        'ONVIF istegi basarisiz: ${response.statusCode}\n${response.body}',
      );
    }

    return response.body;
  }

  Future<List<OnvifProfile>> getProfiles(CameraSettings settings) async {
    final mediaUrl =
        'http://${settings.ipAddress}:${settings.port}/onvif/media_service';

    final body = _buildSoapEnvelope(
      '<trt:GetProfiles/>',
      settings.username,
      settings.password,
    );

    final responseXml = await _sendRequest(mediaUrl, body);
    final document = XmlDocument.parse(responseXml);

    final profiles = <OnvifProfile>[];
    final profileElements = document.findAllElements('Profiles',
        namespace: 'http://www.onvif.org/ver10/media/wsdl');

    if (profileElements.isEmpty) {
      final altElements = document.findAllElements('Profiles');
      for (final element in altElements) {
        profiles.add(_parseProfile(element));
      }
    } else {
      for (final element in profileElements) {
        profiles.add(_parseProfile(element));
      }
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

    return OnvifProfile(token: token, name: name, width: width, height: height);
  }

  Future<String> getStreamUri(
      CameraSettings settings, String profileToken) async {
    final mediaUrl =
        'http://${settings.ipAddress}:${settings.port}/onvif/media_service';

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

    final uriElement = document.findAllElements('Uri').firstOrNull;
    if (uriElement == null) {
      throw OnvifException('Stream URI bulunamadi');
    }

    var uri = uriElement.innerText;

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
      throw OnvifException('Kamera profili bulunamadi');
    }

    // Sort by resolution descending, pick the highest
    profiles.sort((a, b) => b.resolution.compareTo(a.resolution));
    final bestProfile = profiles.first;

    return getStreamUri(settings, bestProfile.token);
  }
}

class OnvifException implements Exception {
  final String message;
  OnvifException(this.message);

  @override
  String toString() => 'OnvifException: $message';
}
