class Product {
  final int? id;
  final int categoryId;
  final String name;
  final int price;
  final String? imagePath;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? categoryName;

  const Product({
    this.id,
    required this.categoryId,
    required this.name,
    required this.price,
    this.imagePath,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
    this.categoryName,
  });

  Product copyWith({
    int? id,
    int? categoryId,
    String? name,
    int? price,
    String? imagePath,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? categoryName,
  }) {
    return Product(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      price: price ?? this.price,
      imagePath: imagePath ?? this.imagePath,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      categoryName: categoryName ?? this.categoryName,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'category_id': categoryId,
        'name': name,
        'price': price,
        'image_path': imagePath,
        'is_active': isActive ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory Product.fromMap(Map<String, dynamic> map) => Product(
        id: map['id'] as int?,
        categoryId: map['category_id'] as int,
        name: map['name'] as String,
        price: map['price'] as int,
        imagePath: map['image_path'] as String?,
        isActive: (map['is_active'] as int) == 1,
        createdAt: DateTime.parse(map['created_at'] as String),
        updatedAt: DateTime.parse(map['updated_at'] as String),
        categoryName: map['category_name'] as String?,
      );
}
