import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/dress.dart';
import '../services/dress_crud_service.dart';
import '../services/dress_service.dart';
import '../services/storage_service.dart';
import '../theme.dart';
import '../widgets/cloud_image_picker.dart';

/// Formulario para crear (dress == null) o editar un producto.
/// Si se elige una foto nueva, se sube a Supabase Storage y se guarda su URL en imageUrl.
class DressFormScreen extends StatefulWidget {
  final Dress? dress;
  final List<String> categories;

  const DressFormScreen({super.key, this.dress, this.categories = const []});

  @override
  State<DressFormScreen> createState() => _DressFormScreenState();
}

class _DressFormScreenState extends State<DressFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _category;
  late final TextEditingController _size;
  late final TextEditingController _color;
  late final TextEditingController _price;
  late final TextEditingController _stock;

  bool _available = true;
  bool _saving = false;
  String _imageUrl = '';
  Uint8List? _newImageBytes;
  String? _newImageName;

  bool get _isEdit => widget.dress != null;

  @override
  void initState() {
    super.initState();
    final d = widget.dress;
    _name = TextEditingController(text: d?.name ?? '');
    _description = TextEditingController(text: d?.description ?? '');
    _category = TextEditingController(text: d?.category ?? '');
    _size = TextEditingController(text: d?.size ?? '');
    _color = TextEditingController(text: d?.color ?? '');
    _price = TextEditingController(text: d == null ? '' : d.price.toString());
    _stock = TextEditingController(text: d == null ? '' : d.stock.toString());
    _available = d?.available ?? true;
    _imageUrl = d?.imageUrl ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _category.dispose();
    _size.dispose();
    _color.dispose();
    _price.dispose();
    _stock.dispose();
    super.dispose();
  }

  // Al tocar la foto: elegir entre la nube (Supabase) o el dispositivo
  Future<void> _pickImage() async {
    final option = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.cloud_rounded, color: AppColors.pink),
              title: const Text('Elegir de la nube'),
              subtitle: const Text('Fotos que ya están en Supabase'),
              onTap: () => Navigator.pop(ctx, 'cloud'),
            ),
            ListTile(
              leading:
                  const Icon(Icons.folder_open_rounded, color: AppColors.pink),
              title: const Text('Galería del dispositivo'),
              subtitle: const Text('Fotos guardadas en el emulador o celular'),
              onTap: () => Navigator.pop(ctx, 'device'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (option == 'cloud') await _pickFromCloud();
    if (option == 'device') await _pickFromDevice();
  }

  // Foto que ya está en el bucket: solo se guarda su URL, no se vuelve a subir
  Future<void> _pickFromCloud() async {
    final url = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const CloudImagePicker(),
    );
    if (url == null) return;
    setState(() {
      _imageUrl = url;
      _newImageBytes = null;
      _newImageName = null;
    });
  }

  // Galería del dispositivo. La foto se sube a Supabase al presionar "Guardar".
  Future<void> _pickFromDevice() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (bytes.length > 8 * 1024 * 1024) {
      _showMsg('La imagen pesa más de 8 MB');
      return;
    }
    setState(() {
      _newImageBytes = bytes;
      _newImageName = file.name;
    });
  }

  void _showMsg(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    try {
      var url = _imageUrl;
      if (_newImageBytes != null) {
        try {
          url = await StorageService()
              .uploadImage(_newImageBytes!, _newImageName ?? 'foto.jpg');
        } catch (_) {
          throw const ApiException(
              'No se pudo subir la imagen. Revisa tu conexión y las políticas del bucket.');
        }
      }

      final dress = Dress(
        id: widget.dress?.id ?? 0,
        name: _name.text.trim(),
        description: _description.text.trim(),
        category: _category.text.trim(),
        size: _size.text.trim(),
        color: _color.text.trim(),
        price: double.parse(_price.text.trim().replaceAll(',', '.')),
        stock: int.parse(_stock.text.trim()),
        imageUrl: url,
        available: _available,
      );

      final crud = DressCrudService();
      if (_isEdit) {
        await crud.update(dress.id, dress); // PUT
      } else {
        await crud.create(dress); // POST
      }

      if (!mounted) return;
      _showMsg(_isEdit ? 'Producto actualizado' : 'Producto creado');
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      _showMsg(e.message);
    } catch (_) {
      if (!mounted) return;
      _showMsg('No se pudo guardar. Intenta de nuevo.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _dec(String label) {
    OutlineInputBorder b(Color c, [double w = 1.5]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c, width: w),
        );
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      border: b(Colors.transparent),
      enabledBorder: b(Colors.transparent),
      focusedBorder: b(AppColors.pink, 2),
      errorBorder: b(Colors.redAccent),
      focusedErrorBorder: b(Colors.redAccent, 2),
    );
  }

  Widget _imagePlaceholder() => Container(
        color: AppColors.pinkSoft,
        child: const Center(
          child: Icon(Icons.add_photo_alternate_rounded,
              size: 56, color: AppColors.pink),
        ),
      );

  Widget _imagePreview() {
    final Widget image;
    if (_newImageBytes != null) {
      image = Image.memory(_newImageBytes!, fit: BoxFit.cover);
    } else if (_imageUrl.isNotEmpty) {
      image = Image.network(
        DressService.resolveImage(_imageUrl),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _imagePlaceholder(),
      );
    } else {
      image = _imagePlaceholder();
    }

    return GestureDetector(
      onTap: _saving ? null : _pickImage,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: 220,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              image,
              Positioned(
                right: 10,
                bottom: 10,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.photo_library_rounded,
                          color: Colors.white, size: 16),
                      SizedBox(width: 6),
                      Text('Elegir foto',
                          style: TextStyle(color: Colors.white, fontSize: 12)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _required(String? v, String label) =>
      (v == null || v.trim().isEmpty) ? 'Escribe $label' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.ink),
        title: Text(_isEdit ? 'Editar producto' : 'Nuevo producto',
            style: const TextStyle(
                fontWeight: FontWeight.w800, color: AppColors.ink)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            _imagePreview(),
            const SizedBox(height: 18),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: _dec('Nombre'),
              validator: (v) => _required(v, 'el nombre'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: _dec('Descripción'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _category,
              textCapitalization: TextCapitalization.words,
              decoration: _dec('Categoría'),
              validator: (v) => _required(v, 'la categoría'),
            ),
            if (widget.categories.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final c in widget.categories)
                    ActionChip(
                      label: Text(c),
                      backgroundColor: AppColors.pinkSoft,
                      side: BorderSide.none,
                      onPressed: () => setState(() => _category.text = c),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _size,
                    textCapitalization: TextCapitalization.characters,
                    decoration: _dec('Talla'),
                    validator: (v) => _required(v, 'la talla'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _color,
                    textCapitalization: TextCapitalization.words,
                    decoration: _dec('Color'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _price,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: _dec('Precio'),
                    validator: (v) {
                      final n =
                          double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                      if (n == null || n < 0) return 'Precio no válido';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _stock,
                    keyboardType: TextInputType.number,
                    decoration: _dec('Stock'),
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      if (n == null || n < 0) return 'Stock no válido';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SwitchListTile(
              value: _available,
              activeColor: AppColors.pink,
              contentPadding: EdgeInsets.zero,
              title: const Text('Disponible'),
              onChanged: (v) => setState(() => _available = v),
            ),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.pink,
                minimumSize: const Size.fromHeight(56),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white),
                    )
                  : Text(_isEdit ? 'Guardar cambios' : 'Crear producto',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}