import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../ai_config.dart';
import '../models/dress.dart';

class ChatMessage {
  final String text;
  final bool fromUser;
  final bool isError;
  const ChatMessage(this.text, {required this.fromUser, this.isError = false});
}

class ChatException implements Exception {
  final String message;
  const ChatException(this.message);

  @override
  String toString() => message;
}

/// Chatbot asistente de compras: consume la API de Gemini y le inyecta
/// el catálogo real de productos como contexto.
class ChatService {
  /// Instrucciones + catálogo que se envían al modelo en cada petición.
  static String buildSystemPrompt(List<Dress> dresses) {
    final lines = dresses.map((d) {
      final stock = d.inStock ? 'stock: ${d.stock}' : 'AGOTADO';
      return '- ${d.name} | categoría: ${d.category} | talla: ${d.size} | '
          'color: ${d.color} | precio: \$${d.price.toStringAsFixed(2)} MXN | $stock';
    }).join('\n');

    return 'Eres el asistente de compras de "Catálogo Cherry", una boutique de vestidos. '
        'Responde SIEMPRE en español, de forma amable y breve. '
        'Usa únicamente los productos del catálogo de abajo; no inventes productos ni precios. '
        'Si algo no está en el catálogo, dilo con honestidad. '
        'Cuando recomiendes, menciona el nombre, el precio y la talla.\n\n'
        'CATÁLOGO:\n$lines';
  }

  Future<String> ask({
    required String systemPrompt,
    required List<ChatMessage> history,
  }) async {
    if (AiConfig.apiKey.startsWith('TU_')) {
      throw const ChatException(
          'Falta configurar la llave de Gemini en lib/ai_config.dart');
    }

    // Gemini pide turnos alternados user/model: se unen los consecutivos
    final contents = <Map<String, dynamic>>[];
    for (final m in history.where((m) => !m.isError)) {
      final role = m.fromUser ? 'user' : 'model';
      if (contents.isNotEmpty && contents.last['role'] == role) {
        final part = (contents.last['parts'] as List).first as Map<String, dynamic>;
        part['text'] = '${part['text']}\n${m.text}';
      } else {
        contents.add({
          'role': role,
          'parts': [
            {'text': m.text}
          ],
        });
      }
    }

    final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/${AiConfig.model}:generateContent');
    final body = {
      'systemInstruction': {
        'parts': [
          {'text': systemPrompt}
        ],
      },
      'contents': contents,
      'generationConfig': {'temperature': 0.4, 'maxOutputTokens': 700},
    };

    try {
      final res = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': AiConfig.apiKey,
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));

      if (res.statusCode == 429) {
        throw const ChatException(
            'Se alcanzó el límite gratuito de la IA. Espera un minuto e intenta de nuevo.');
      }
      if (res.statusCode == 400 || res.statusCode == 401 || res.statusCode == 403) {
        throw const ChatException(
            'La llave de Gemini no es válida o no tiene permiso. Revisa lib/ai_config.dart.');
      }
      if (res.statusCode == 404) {
        throw const ChatException(
            'El modelo de IA no está disponible. Cambia AiConfig.model por otro vigente.');
      }
      if (res.statusCode != 200) {
        throw ChatException('La IA respondió con error ${res.statusCode}.');
      }

      final data = jsonDecode(utf8.decode(res.bodyBytes));
      final candidates = data['candidates'] as List?;
      final parts = (candidates != null && candidates.isNotEmpty)
          ? (candidates[0]['content']?['parts'] as List?)
          : null;
      final text = parts?.map((p) => p['text'] ?? '').join() ?? '';
      if (text.trim().isEmpty) {
        throw const ChatException(
            'La IA no devolvió respuesta. Intenta reformular tu pregunta.');
      }
      return text.trim();
    } on ChatException {
      rethrow;
    } on TimeoutException {
      throw const ChatException('La IA tardó demasiado en responder. Intenta de nuevo.');
    } on http.ClientException {
      throw const ChatException('Sin conexión a internet. Revisa tu red e intenta de nuevo.');
    } on FormatException {
      throw const ChatException('No se pudo leer la respuesta de la IA.');
    }
  }
}
