import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../supabase_config.dart';

/// Sube imágenes al bucket público "productos" de Supabase Storage
/// y devuelve la URL pública que se guarda en la columna imageUrl.
class StorageService {
  SupabaseStorageClient get _storage => Supabase.instance.client.storage;

  Future<String> uploadImage(Uint8List bytes, String originalName) async {
    final ext = originalName.contains('.')
        ? originalName.split('.').last.toLowerCase()
        : 'jpg';
    // Nombre único para no pisar otras imágenes
    final path = 'dress_${DateTime.now().millisecondsSinceEpoch}.$ext';

    await _storage.from(SupabaseConfig.bucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: _mime(ext), upsert: false),
        );

    return _storage.from(SupabaseConfig.bucket).getPublicUrl(path);
  }

  static String _mime(String ext) {
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      default:
        return 'image/jpeg';
    }
  }
}
