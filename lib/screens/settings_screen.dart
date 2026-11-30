import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../services/dress_service.dart';
import '../theme.dart';
import 'login_screen.dart';

/// Pantalla de Configuración: aloja el gafete de perfil del usuario autenticado.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Usuario autenticado en Firebase
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.ink),
        title: const Text('Configuración',
            style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
      ),
      body: user == null
          ? const Center(child: Text('No hay una sesión activa'))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _ProfileBadge(user: user),
                const SizedBox(height: 20),
                _Card(
                  child: ListTile(
                    leading: const Icon(Icons.dns_rounded, color: AppColors.pink),
                    title: const Text('Servidor API'),
                    subtitle: Text(ApiConfig.baseUrl),
                  ),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: () => _logout(context),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Cerrar sesión'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red.shade600,
                    side: BorderSide(color: Colors.red.shade300),
                    minimumSize: const Size.fromHeight(54),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ],
            ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.pink.withOpacity(0.10),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Gafete de perfil: correo, foto o avatar, UID y fecha de creación.
class _ProfileBadge extends StatelessWidget {
  final User user;
  const _ProfileBadge({required this.user});

  @override
  Widget build(BuildContext context) {
    final email = user.email ?? 'Sin correo';
    final photo = user.photoURL;
    final initial = (user.displayName ?? email).trim().isEmpty
        ? '?'
        : (user.displayName ?? email).trim()[0].toUpperCase();
    final isGoogle = user.providerData.any((p) => p.providerId == 'google.com');
    final created = user.metadata.creationTime;
    final createdText = created == null
        ? 'No disponible'
        : DateFormat('dd/MM/yyyy, HH:mm').format(created.toLocal());

    return _Card(
      child: Column(
        children: [
          SizedBox(
            height: 150,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 96,
                  child: Container(
                    decoration: const BoxDecoration(
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(20)),
                      gradient: LinearGradient(
                        colors: [Color(0xFFFF5C9E), AppColors.pink],
                      ),
                    ),
                    alignment: Alignment.topRight,
                    padding: const EdgeInsets.all(14),
                    child: const Text(
                      'PERFIL',
                      style: TextStyle(
                          color: Colors.white70,
                          letterSpacing: 2,
                          fontWeight: FontWeight.w800,
                          fontSize: 12),
                    ),
                  ),
                ),
                Positioned(
                  top: 48,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: CircleAvatar(
                        radius: 44,
                        backgroundColor: AppColors.pinkSoft,
                        backgroundImage:
                            photo != null ? NetworkImage(photo) : null,
                        onBackgroundImageError:
                            photo != null ? (_, __) {} : null,
                        child: photo == null
                            ? Text(initial,
                                style: const TextStyle(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.pink))
                            : null,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              children: [
                Text(email,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink)),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.pinkSoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isGoogle ? 'Cuenta de Google' : 'Correo y contraseña',
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.pinkDark),
                  ),
                ),
                const Divider(height: 28),
                _InfoRow(
                  icon: Icons.mail_rounded,
                  label: 'Correo',
                  value: email,
                ),
                _InfoRow(
                  icon: Icons.fingerprint_rounded,
                  label: 'UID',
                  value: user.uid,
                  onCopy: () {
                    Clipboard.setData(ClipboardData(text: user.uid));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('UID copiado')),
                    );
                  },
                ),
                _InfoRow(
                  icon: Icons.calendar_month_rounded,
                  label: 'Cuenta creada',
                  value: createdText,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onCopy;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: AppColors.pink, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.muted)),
                const SizedBox(height: 2),
                Text(value,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, color: AppColors.ink)),
              ],
            ),
          ),
          if (onCopy != null)
            IconButton(
              tooltip: 'Copiar',
              onPressed: onCopy,
              icon: const Icon(Icons.copy_rounded, size: 20),
            ),
        ],
      ),
    );
  }
}
