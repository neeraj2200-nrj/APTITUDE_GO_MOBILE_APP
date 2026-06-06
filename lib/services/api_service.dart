import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  final Map<String, String> _cookies = {};

  Map<String, String> _getHeaders() {
    Map<String, String> headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (_cookies.isNotEmpty) {
      String cookieHeader = _cookies.entries.map((e) => '${e.key}=${e.value}').join('; ');
      headers['Cookie'] = cookieHeader;
    }
    return headers;
  }

  void _updateCookies(http.Response response) {
    String? setCookieHeader = response.headers['set-cookie'];
    if (setCookieHeader != null) {
      // Split on comma, but watch out for commas in dates (e.g. Expires=Mon, 20-Jun-2026)
      // Standard HTTP clients look for commas followed by a cookie key name pattern.
      var cookieDirectives = setCookieHeader.split(RegExp(r',(?=[a-zA-Z0-9_\-]+=)'));
      for (var directive in cookieDirectives) {
        var cookiePair = directive.split(';')[0].trim();
        var eqIdx = cookiePair.indexOf('=');
        if (eqIdx != -1) {
          var key = cookiePair.substring(0, eqIdx).trim();
          var val = cookiePair.substring(eqIdx + 1).trim();
          _cookies[key] = val;
        }
      }
    }
  }

  void clearCookies() {
    _cookies.clear();
  }

  Future<http.Response> get(String url) async {
    try {
      final response = await http.get(Uri.parse(url), headers: _getHeaders());
      _updateCookies(response);
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<http.Response> post(String url, dynamic body) async {
    try {
      final response = await http.post(
        Uri.parse(url),
        headers: _getHeaders(),
        body: body is String ? body : jsonEncode(body),
      );
      _updateCookies(response);
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<http.Response> uploadFile(String url, String title, List<int> fileBytes, String filename) async {
    try {
      var uri = Uri.parse(url);
      var request = http.MultipartRequest('POST', uri);
      
      var headers = _getHeaders();
      headers.forEach((key, val) {
        // multipart content type is set automatically by MultipartRequest
        if (key.toLowerCase() != 'content-type') {
          request.headers[key] = val;
        }
      });
      
      request.fields['title'] = title;
      request.files.add(http.MultipartFile.fromBytes('file', fileBytes, filename: filename));
      
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);
      _updateCookies(response);
      return response;
    } catch (e) {
      rethrow;
    }
  }
}
