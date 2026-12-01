import 'package:flutter/material.dart';

import '../services/storage_service.dart';
import '../theme.dart';

/// Galería de las fotos que ya están en Supabase Storage.
/// Al tocar una, regresa su URL pública con Navigator.pop(context, url).
class CloudImagePicker extends StatefulWidget {
  const CloudImagePicker({super.key});

  @override
  State<CloudImagePicker> createState() => _CloudImagePickerState();
}

class _CloudImagePickerState extends State<CloudImagePicker> {
  late Future<List<String>> _future;

  @override
  void initState() {
    super.initState();
    _future = StorageService().listImageUrls();
  }

  void _reload() => setState(() => _future = StorageService().listImageUrls());

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.75,
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 2),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Fotos en la nube',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink)),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Toca una foto para usarla en el producto',
                  style: TextStyle(color: AppColors.muted)),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<String>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(
                      child: CircularProgressIndicator(color: AppColors.pink));
                }
                if (snap.hasError) {
                  return _Message(
                    icon: Icons.cloud_off_rounded,
                    text:
                        'No se pudieron cargar las fotos. Revisa tu conexión y las políticas del bucket.',
                    onRetry: _reload,
                  );
                }
                final urls = snap.data ?? [];
                if (urls.isEmpty) {
                  return _Message(
                    icon: Icons.photo_library_outlined,
                    text:
                        'Aún no hay fotos en el bucket. Súbelas desde Supabase (Storage → productos → Upload file).',
                    onRetry: _reload,
                  );
                }
                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemCount: urls.length,
                  itemBuilder: (_, i) => InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.pop(context, urls[i]),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        urls[i],
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, progress) =>
                            progress == null
                                ? child
                                : Container(color: AppColors.pinkSoft),
                        errorBuilder: (_, __, ___) => Container(
                          color: AppColors.pinkSoft,
                          child: const Icon(Icons.broken_image_rounded,
                              color: AppColors.pink),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback onRetry;
  const _Message({required this.icon, required this.text, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: AppColors.pink),
            const SizedBox(height: 14),
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, height: 1.4)),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Actualizar'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.pinkDark,
                side: const BorderSide(color: AppColors.pink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}