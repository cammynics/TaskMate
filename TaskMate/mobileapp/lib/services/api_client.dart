import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.code, this.details});

  final String message;
  final int? statusCode;
  final String? code;
  final dynamic details;

  @override
  String toString() {
    if (details is! Map || details.isEmpty) return message;
    final fields = <String>[];
    for (final entry in (details as Map).entries) {
      final value = entry.value;
      if (value is String) {
        fields.add('${entry.key}: $value');
      } else if (value is List && value.isNotEmpty) {
        fields.add('${entry.key}: ${value.join(', ')}');
      }
    }
    return fields.isEmpty ? message : '$message ${fields.join(' ')}';
  }
}

class ApiPage<T> {
  const ApiPage({required this.items, required this.page, required this.total});

  final List<T> items;
  final int page;
  final int total;
}

class ApiClient {
  ApiClient({required this.baseUrl})
      : _client = http.Client(),
        _storage = const FlutterSecureStorage();

  final String baseUrl;
  final http.Client _client;
  final FlutterSecureStorage _storage;
  String? _token;
  void Function()? onUnauthorized;

  Future<String?> readStoredToken() async {
    _token = await _storage.read(key: 'taskmate_api_token');
    return _token;
  }

  Future<void> saveToken(String token) async {
    _token = token;
    await _storage.write(key: 'taskmate_api_token', value: token);
  }

  Future<void> clearToken() async {
    _token = null;
    await _storage.delete(key: 'taskmate_api_token');
  }

  Future<dynamic> get(
    String route, {
    Map<String, String>? query,
  }) =>
      _request('GET', route, query: query);

  Future<dynamic> post(String route, [Map<String, dynamic>? body]) =>
      _request('POST', route, body: body);

  Future<dynamic> put(String route, [Map<String, dynamic>? body]) =>
      _request('PUT', route, body: body);

  Future<dynamic> patch(String route, [Map<String, dynamic>? body]) =>
      _request('PATCH', route, body: body);

  Future<dynamic> delete(String route) => _request('DELETE', route);

  Future<dynamic> _request(
    String method,
    String route, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$baseUrl/$route').replace(queryParameters: query);
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (_token != null && _token!.isNotEmpty)
        'Authorization': 'Bearer $_token',
    };

    late final http.Response response;
    try {
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      final streamed = await _client.send(request).timeout(
            const Duration(seconds: 20),
          );
      response = await http.Response.fromStream(streamed).timeout(
        const Duration(seconds: 20),
      );
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on http.ClientException {
      throw const ApiException(
        'Could not connect to TaskMate. Check the API URL and network connection.',
      );
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw ApiException(
        'The server returned an invalid response (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw ApiException(
        'The server returned an unexpected response (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode == 401) {
      await clearToken();
      onUnauthorized?.call();
    }
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        decoded['success'] != true) {
      final error = decoded['error'];
      throw ApiException(
        decoded['message']?.toString() ?? 'Request failed.',
        statusCode: response.statusCode,
        code: error is Map ? error['code']?.toString() : null,
        details: error is Map ? error['details'] : null,
      );
    }
    return decoded;
  }

  void dispose() => _client.close();
}
