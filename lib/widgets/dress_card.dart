import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/dress.dart';
import '../services/dress_service.dart';
import '../theme.dart';

/// Si el stock es menor a este valor se muestra "Poco stock" en naranja.
/// (El ejemplo de la rúbrica usa 50; tus vestidos tienen pocas piezas, por eso 5.)
const int kLowStockThreshold = 5;

/// Precio con formato de moneda: $1,350.00
String formatMoney(double value) =>
    NumberFormat.currency(locale: 'es_MX', symbol: '\$').format(value);

/// Imagen del vestido con placeholder si no hay foto o falla la carga.
class DressImage extends StatelessWidget {
  final Dress dress;
  final BoxFit fit;
  final AlignmentGeometry alignment;

  const DressImage({
    super.key,
    required this.dress,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
  });

  @override
  Widget build(BuildContext context) {
    final url = DressService.resolveImage(dress.imageUrl);
    final placeholder = Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.pinkSoft, Color(0xFFF7C6DD)],
        ),
      ),
      child: const Center(
        child: Icon(Icons.checkroom_rounded, size: 56, color: AppColors.pink),
      ),
    );
    if (url.isEmpty) return placeholder;

    return Container(
      color: AppColors.pinkSoft.withOpacity(0.45),
      child: Image.network(
        url,
        fit: fit,
        alignment: alignment,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : placeholder,
        // Si la URL falla (Supabase caído, URL mala) se muestra el placeholder
        errorBuilder: (context, error, stack) => placeholder,
      ),
    );
  }
}

class DressCard extends StatelessWidget {
  final Dress dress;
  final VoidCallback onTap;
  const DressCard({super.key, required this.dress, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.pink.withOpacity(0.10),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(20)),
                      child: DressImage(
                        dress: dress,
                        alignment: Alignment.topCenter,
                      ),
                    ),
                    if (dress.size.isNotEmpty)
                      Positioned(
                        top: 10,
                        left: 10,
                        child: _Badge(text: 'Talla ${dress.size}'),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      dress.category.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11,
                          letterSpacing: 1,
                          fontWeight: FontWeight.w600,
                          color: AppColors.pink),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dress.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          formatMoney(dress.price),
                          style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink),
                        ),
                        _StockChip(stock: dress.stock),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Indicador de stock: Agotado / Poco stock (naranja) / Stock: N.
class _StockChip extends StatelessWidget {
  final int stock;
  const _StockChip({required this.stock});

  @override
  Widget build(BuildContext context) {
    final String text;
    final Color fg;
    final Color bg;
    if (stock <= 0) {
      text = 'Agotado';
      fg = Colors.grey.shade700;
      bg = Colors.grey.shade200;
    } else if (stock < kLowStockThreshold) {
      text = 'Poco stock';
      fg = const Color(0xFFE65100); // naranja
      bg = const Color(0xFFFFF3E0);
    } else {
      text = 'Stock: $stock';
      fg = const Color(0xFF2E7D32);
      bg = const Color(0xFFE8F5E9);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text,
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  const _Badge({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text,
          style: const TextStyle(
              fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.ink)),
    );
  }
}
