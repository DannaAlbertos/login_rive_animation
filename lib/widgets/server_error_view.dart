import 'package:flutter/material.dart';

import '../services/dress_service.dart';
import '../theme.dart';

/// Vista amigable cuando Spring Boot no responde (en vez de
/// "ClientException: Failed to fetch"), con botón para reintentar.
class ServerErrorView extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;

  const ServerErrorView({super.key, required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final e = error;
    final unavailable = e is ApiException && e.unavailable;
    final title =
        unavailable ? 'Servidor no disponible' : 'No se pudo cargar el catálogo';
    final detail = unavailable
        ? 'No pudimos conectarnos con el servidor. Verifica que Spring Boot esté encendido y vuelve a intentarlo.'
        : (e is ApiException ? e.message : 'Ocurrió un problema inesperado.');

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: const BoxDecoration(
                color: AppColors.pinkSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.cloud_off_rounded,
                  size: 52, color: AppColors.pink),
            ),
            const SizedBox(height: 20),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink)),
            const SizedBox(height: 8),
            Text(detail,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, height: 1.4)),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.pink,
                minimumSize: const Size(180, 50),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}
