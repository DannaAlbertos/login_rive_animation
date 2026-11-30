class Dress {
  final int id;
  final String name;
  final String description;
  final String category;
  final String size;
  final String color;
  final double price;
  final int stock;
  final String imageUrl;
  final bool available;

  const Dress({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.size,
    required this.color,
    required this.price,
    required this.stock,
    required this.imageUrl,
    required this.available,
  });

  /// Mismos nombres de campo que devuelve tu API Spring Boot (GET /dresses).
  /// La categoría puede venir como texto ("Fiesta") o como objeto {"category": "Fiesta"}.
  factory Dress.fromJson(Map<String, dynamic> json) => Dress(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: (json['name'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
        category: json['category'] is Map
            ? (json['category']['category'] ?? '').toString()
            : (json['category'] ?? '').toString(),
        size: (json['size'] ?? '').toString(),
        color: (json['color'] ?? '').toString(),
        price: (json['price'] as num?)?.toDouble() ?? 0,
        stock: (json['stock'] as num?)?.toInt() ?? 0,
        imageUrl: (json['imageUrl'] ?? '').toString(),
        available: json['available'] ?? true,
      );

  /// Cuerpo para POST / PUT hacia Spring Boot (el id va en la URL, no en el JSON).
  Map<String, dynamic> toJson() => {
        'name': name,
        'description': description,
        'category': category,
        'size': size,
        'color': color,
        'price': price,
        'stock': stock,
        'imageUrl': imageUrl,
        'available': available,
      };

  bool get inStock => available && stock > 0;
}
