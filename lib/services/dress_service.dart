import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/dress.dart';

class ApiConfig {
  /// Cambia esta URL cuando conectes con tu backend (puerto 8090 en tu caso).
  /// 10.0.2.2 es la PC vista desde el emulador de Android.
  static const baseUrl = 'http://10.0.2.2:8090';

  /// Ruta del listado de productos en Spring Boot.
  static const endpoint = '/dresses';

  /// true = usa datos de ejemplo (sin backend). Ponlo en false al conectar.
  static const useMock = false;
}

/// Error "amigable" que la interfaz puede mostrar tal cual.
class ApiException implements Exception {
  final String message;
  final bool unavailable;

  const ApiException(this.message, {this.unavailable = false});

  /// Spring Boot apagado, sin red o sin respuesta a tiempo.
  const ApiException.unavailable()
      : message = 'Servidor no disponible',
        unavailable = true;

  @override
  String toString() => message;
}

class DressService {
  Future<List<Dress>> getAll() async {
    if (ApiConfig.useMock) {
      await Future.delayed(const Duration(milliseconds: 700));
      return _mock;
    }
    try {
      final res = await http
          .get(Uri.parse('${ApiConfig.baseUrl}${ApiConfig.endpoint}'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) {
        throw ApiException('El servidor respondió con error ${res.statusCode}');
      }
      final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
      return list
          .map((e) => Dress.fromJson(e as Map<String, dynamic>))
          .toList();
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException.unavailable();
    } on http.ClientException {
      throw const ApiException.unavailable();
    } on FormatException {
      throw const ApiException('La respuesta del servidor no es válida');
    }
  }

  /// Convierte "/images/abc.jpg" en "http://.../images/abc.jpg".
  /// Las URLs de Supabase (https://...) se devuelven tal cual.
  static String resolveImage(String url) {
    if (url.isEmpty) return '';
    if (url.startsWith('http')) return url;
    return '${ApiConfig.baseUrl}$url';
  }

  static const _mock = [
    Dress(id: 1, name: 'Vestido Rosa Floral', description: 'Vestido midi con estampado floral, ideal para primavera.', category: 'Casual', size: 'M', color: 'Rosa', price: 899, stock: 10, imageUrl: '', available: true),
    Dress(id: 2, name: 'Vestido Negro Elegante', description: 'Vestido largo de noche con espalda descubierta.', category: 'Fiesta', size: 'S', color: 'Negro', price: 1850, stock: 4, imageUrl: '', available: true),
    Dress(id: 3, name: 'Vestido Rojo Cocktail', description: 'Vestido corto entallado para eventos.', category: 'Cocktail', size: 'L', color: 'Rojo', price: 1290.5, stock: 6, imageUrl: '', available: true),
  ];
}
