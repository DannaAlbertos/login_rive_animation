import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../models/dress.dart';
import '../services/dress_service.dart';
import '../theme.dart';
import '../widgets/dress_card.dart';
import '../widgets/server_error_view.dart';
import '../services/dress_crud_service.dart';
import 'dress_form_screen.dart';
import 'settings_screen.dart';
import 'chat_screen.dart';
import 'login_screen.dart';

/// Catálogo de productos (vestidos): buscador, filtros por categoría y tarjetas.
class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _service = DressService();
  late Future<List<Dress>> _future;
  String _query = '';
  String _category = 'Todos';
  List<String> _knownCategories = [];

  @override
  void initState() {
    super.initState();
    _future = _service.getAll();
  }

  // El botón "Reintentar" vuelve a disparar la petición a la API
  void _reload() => setState(() => _future = _service.getAll());

  Future<void> _logout() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  List<Dress> _filter(List<Dress> all) {
    return all.where((d) {
      final matchCat = _category == 'Todos' || d.category == _category;
      final q = _query.trim().toLowerCase();
      final matchQ = q.isEmpty ||
          d.name.toLowerCase().contains(q) ||
          d.color.toLowerCase().contains(q) ||
          d.size.toLowerCase() == q;
      return matchCat && matchQ;
    }).toList();
  }

  void _showMsg(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  // Crear (dress == null) o editar un producto existente
  Future<void> _openForm({Dress? dress}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DressFormScreen(dress: dress, categories: _knownCategories),
      ),
    );
    if (saved == true) _reload(); // refresca la lista con los datos de PostgreSQL
  }

  // Eliminar (DELETE) con confirmación
  Future<void> _confirmDelete(Dress d) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar producto'),
        content: Text('¿Seguro que quieres eliminar "${d.name}"? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await DressCrudService().delete(d.id);
      if (!mounted) return;
      _showMsg('Producto eliminado');
      _reload();
    } on ApiException catch (e) {
      if (!mounted) return;
      _showMsg(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.pink,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.checkroom_rounded,
                  color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            const Text('Catálogo Cherry',
                style: TextStyle(
                    fontWeight: FontWeight.w800, color: AppColors.ink)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Asistente de compras',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ChatScreen()),
            ),
            icon: const Icon(Icons.smart_toy_rounded, color: AppColors.ink),
          ),
          IconButton(
            tooltip: 'Configuración',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
            icon: const Icon(Icons.settings_rounded, color: AppColors.ink),
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded, color: AppColors.ink),
          ),
          const SizedBox(width: 8),
        ],
      ),
      // Alta de producto (POST)
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: AppColors.pink,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nuevo'),
      ),
      body: FutureBuilder<List<Dress>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const _LottieState(message: 'Cargando catálogo...');
          }
          // Error de red: vista amigable con botón "Reintentar"
          if (snap.hasError) {
            return ServerErrorView(error: snap.error!, onRetry: _reload);
          }
          final all = snap.data ?? [];
          final categories = [
            'Todos',
            ...{for (final d in all) d.category}
          ];
          _knownCategories = categories.where((c) => c != 'Todos').toList();
          final shown = _filter(all);

          return Column(
            children: [
              // Buscador por nombre / color / talla
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'Buscar por nombre, color o talla',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                          const BorderSide(color: AppColors.pink, width: 2),
                    ),
                  ),
                ),
              ),
              // Chips de categoría
              SizedBox(
                height: 42,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final c = categories[i];
                    final selected = c == _category;
                    return ChoiceChip(
                      label: Text(c),
                      selected: selected,
                      onSelected: (_) => setState(() => _category = c),
                      selectedColor: AppColors.pink,
                      backgroundColor: Colors.white,
                      showCheckmark: false,
                      side: BorderSide(
                          color:
                              selected ? AppColors.pink : Colors.grey.shade300),
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : AppColors.ink,
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                child: Row(
                  children: [
                    Text('${shown.length} vestidos',
                        style: const TextStyle(color: AppColors.muted)),
                    const Spacer(),
                    if (ApiConfig.useMock)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.pinkSoft,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text('Modo demo',
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.pinkDark)),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: shown.isEmpty
                    ? const _LottieState(
                        message: 'No encontramos vestidos con ese filtro')
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 280,
                          mainAxisSpacing: 18,
                          crossAxisSpacing: 18,
                          childAspectRatio: 0.6,
                        ),
                        itemCount: shown.length,
                        itemBuilder: (_, i) => DressCard(
                          dress: shown[i],
                          onTap: () => _showDetail(shown[i]),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showDetail(Dress d) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) => ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: DressImage(dress: d),
                ),
              ),
              const SizedBox(height: 18),
              Text(d.category.toUpperCase(),
                  style: const TextStyle(
                      fontSize: 12,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w700,
                      color: AppColors.pink)),
              const SizedBox(height: 4),
              Text(d.name,
                  style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink)),
              const SizedBox(height: 10),
              Text(d.description,
                  style: const TextStyle(
                      height: 1.4, color: AppColors.muted, fontSize: 15)),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _InfoChip(
                      icon: Icons.straighten_rounded, text: 'Talla ${d.size}'),
                  _InfoChip(icon: Icons.palette_rounded, text: d.color),
                  _InfoChip(
                      icon: Icons.inventory_2_rounded,
                      text: d.inStock ? '${d.stock} disponibles' : 'Agotado'),
                ],
              ),
              const SizedBox(height: 20),
              Text(formatMoney(d.price),
                  style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink)),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        _openForm(dress: d);
                      },
                      icon: const Icon(Icons.edit_rounded),
                      label: const Text('Editar'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.pinkDark,
                        side: const BorderSide(color: AppColors.pink),
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        _confirmDelete(d);
                      },
                      icon: const Icon(Icons.delete_rounded),
                      label: const Text('Eliminar'),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.red.shade400,
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.pinkSoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.pinkDark),
          const SizedBox(width: 6),
          Text(text,
              style: const TextStyle(
                  fontWeight: FontWeight.w600, color: AppColors.pinkDark)),
        ],
      ),
    );
  }
}

/// Estado con animación Lottie (cargando / lista vacía).
/// El archivo assets/vacio.json puede reemplazarse por cualquier animación de LottieFiles.
class _LottieState extends StatelessWidget {
  final String message;
  const _LottieState({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Lottie.asset(
            'assets/vacio.json',
            width: 160,
            height: 160,
            repeat: true,
            errorBuilder: (_, __, ___) => const Icon(
                Icons.checkroom_rounded,
                size: 64,
                color: AppColors.pink),
          ),
          const SizedBox(height: 8),
          Text(message, style: const TextStyle(color: AppColors.muted)),
        ],
      ),
    );
  }
}
