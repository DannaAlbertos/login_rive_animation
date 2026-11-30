import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/dress.dart';
import 'dress_service.dart';

/// Alta (POST), edición (PUT) y baja (DELETE) de productos en Spring Boot.
class DressCrudService {
  static const _headers = {'Content-Type': 'application/json'};

  String get _base => '${ApiConfig.baseUrl}${ApiConfig.endpoint}';

  Future<Dress> create(Dress dress) async {
    final res = await _send(
      () => http.post(Uri.parse(_base),
          headers: _headers, body: jsonEncode(dress.toJson())),
    );
    if (res.statusCode != 201 && res.statusCode != 200) {
      throw ApiException('No se pudo crear el producto (${res.statusCode})');
    }
    return Dress.fromJson(jsonDecode(utf8.decode(res.bodyBytes)));
  }

  Future<Dress> update(int id, Dress dress) async {
    final res = await _send(
      () => http.put(Uri.parse('$_base/$id'),
          headers: _headers, body: jsonEncode(dress.toJson())),
    );
    if (res.statusCode == 404) {
      throw const ApiException('El producto ya no existe');
    }
    if (res.statusCode != 200) {
      throw ApiException('No se pudo actualizar el producto (${res.statusCode})');
    }
    return Dress.fromJson(jsonDecode(utf8.decode(res.bodyBytes)));
  }

  Future<void> delete(int id) async {
    final res = await _send(() => http.delete(Uri.parse('$_base/$id')));
    if (res.statusCode == 404) {
      throw const ApiException('El producto ya no existe');
    }
    if (res.statusCode != 200 && res.statusCode != 204) {
      throw ApiException('No se pudo eliminar el producto (${res.statusCode})');
    }
  }

  /// Envuelve la petición: cualquier fallo de red se vuelve "Servidor no disponible".
  Future<http.Response> _send(Future<http.Response> Function() call) async {
    try {
      return await call().timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw const ApiException.unavailable();
    } on http.ClientException {
      throw const ApiException.unavailable();
    }
  }
}
