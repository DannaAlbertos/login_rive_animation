import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Datos del perfil, vengan de Firebase (correo, Google) o de Supabase (Discord).
class ProfileData {
  final String email;
  final String? name;
  final String? photoUrl;
  final String uid;
  final DateTime? createdAt;
  final String provider;

  const ProfileData({
    required this.email,
    required this.uid,
    required this.provider,
    this.name,
    this.photoUrl,
    this.createdAt,
  });
}

/// Une las dos sesiones posibles de la app:
///  - Firebase Auth: correo/contraseña y Google
///  - Supabase Auth: Discord
class AuthService {
  static ProfileData? currentProfile() {
    final f = fb.FirebaseAuth.instance.currentUser;
    if (f != null) {
      final isGoogle = f.providerData.any((p) => p.providerId == 'google.com');
      return ProfileData(
        email: f.email ?? 'Sin correo',
        name: f.displayName,
        photoUrl: f.photoURL,
        uid: f.uid,
        createdAt: f.metadata.creationTime,
        provider: isGoogle ? 'Cuenta de Google' : 'Correo y contraseña',
      );
    }

    final s = Supabase.instance.client.auth.currentUser;
    if (s != null) {
      final meta = s.userMetadata ?? <String, dynamic>{};
      final provider = s.appMetadata['provider']?.toString();
      return ProfileData(
        email: s.email ?? (meta['email']?.toString() ?? 'Sin correo'),
        name: (meta['full_name'] ?? meta['name'])?.toString(),
        photoUrl: (meta['avatar_url'] ?? meta['picture'])?.toString(),
        uid: s.id,
        createdAt: DateTime.tryParse(s.createdAt),
        provider: provider == 'discord' ? 'Cuenta de Discord' : 'Supabase',
      );
    }
    return null;
  }

  /// Cierra la sesión en ambos sistemas.
  static Future<void> signOutAll() async {
    try {
      await fb.FirebaseAuth.instance.signOut();
    } catch (_) {}
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (_) {}
  }
}
