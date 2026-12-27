import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({required this.auth, http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUri = Uri.parse(baseUrl ?? postgresApiBaseUrl);

  final FirebaseAuth auth;
  final http.Client _client;
  final Uri _baseUri;

  Future<Object?> getJson(String path) => _send('GET', path);

  Future<Object?> postJson(String path, [Object? body]) =>
      _send('POST', path, body: body);

  Future<Object?> patchJson(String path, [Object? body]) =>
      _send('PATCH', path, body: body);

  Future<Object?> putJson(String path, [Object? body]) =>
      _send('PUT', path, body: body);

  Future<void> delete(String path) async {
    await _send('DELETE', path);
  }

  Future<Object?> postBytes(
    String path, {
    required Uint8List bytes,
    required String contentType,
  }) async {
    final request = http.Request('POST', _resolve(path))
      ..headers.addAll(await _headers())
      ..headers['Content-Type'] = contentType
      ..bodyBytes = bytes;
    return _decodeResponse(await _client.send(request));
  }

  Stream<T> poll<T>(
    Future<T> Function() load, {
    Duration interval = const Duration(seconds: 20),
  }) async* {
    yield await load();
    yield* Stream.periodic(interval).asyncMap((_) => load());
  }

  Future<Object?> _send(
    String method,
    String path, {
    Object? body,
  }) async {
    final headers = await _headers();
    if (body != null) headers['Content-Type'] = 'application/json';
    final request = http.Request(method, _resolve(path))
      ..headers.addAll(headers);
    if (body != null) request.body = jsonEncode(body);
    return _decodeResponse(await _client.send(request));
  }

  Future<Map<String, String>> _headers() async {
    final user = auth.currentUser;
    if (user == null) throw const ApiException(401, 'Sign in to continue.');
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) {
      throw const ApiException(401, 'Your sign-in has expired.');
    }
    return {'Authorization': 'Bearer $token', 'Accept': 'application/json'};
  }

  Uri _resolve(String path) {
    final base = _baseUri.toString().endsWith('/')
        ? _baseUri.toString()
        : '${_baseUri.toString()}/';
    return Uri.parse(base).resolve(path.replaceFirst(RegExp(r'^/+'), ''));
  }

  Future<Object?> _decodeResponse(http.StreamedResponse response) async {
    final text = await response.stream.bytesToString();
    Object? body;
    if (text.isNotEmpty) {
      try {
        body = jsonDecode(text);
      } on FormatException {
        if (response.statusCode < 200 || response.statusCode >= 300) {
          throw ApiException(response.statusCode, 'The API request failed.');
        }
        throw const ApiException(502, 'The API returned invalid data.');
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = body is Map<String, dynamic> && body['error'] is String
          ? body['error'] as String
          : 'The API request failed.';
      throw ApiException(response.statusCode, message);
    }
    return body;
  }

  void close() => _client.close();
}
