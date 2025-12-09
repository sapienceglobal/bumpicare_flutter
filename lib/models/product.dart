// models/product.dart

class Spec {
  final String title;
  final String value;

  Spec({required this.title, required this.value});

  factory Spec.fromJson(Map<String, dynamic> json) => Spec(
        title: json['title'] ?? '',
        value: json['value'] ?? '',
      );
}

// ✅ Return Policy Model
class ReturnPolicy {
  final bool allowed;
  final int days;
  final String? conditions;

  ReturnPolicy({
    required this.allowed,
    required this.days,
    this.conditions,
  });

  factory ReturnPolicy.fromJson(Map<String, dynamic> json) => ReturnPolicy(
        allowed: json['allowed'] ?? true,
        days: json['days'] ?? 7,
        conditions: json['conditions'],
      );
}

// ✅ Dimensions Model
class Dimensions {
  final double? length;
  final double? width;
  final double? height;
  final String unit;

  Dimensions({
    this.length,
    this.width,
    this.height,
    this.unit = 'cm',
  });

  factory Dimensions.fromJson(Map<String, dynamic> json) => Dimensions(
        length: json['length']?.toDouble(),
        width: json['width']?.toDouble(),
        height: json['height']?.toDouble(),
        unit: json['unit'] ?? 'cm',
      );

  // ✅ Helper to check if dimensions exist
  bool get isValid => length != null && width != null && height != null;
}

class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final double? discountPrice;
  final int stock;
  final String brand;
  final String category;
  final List<String> images;
  final List<String> colors;
  final List<String> sizes;
  final List<Spec> specifications;
  final List<Spec> keyInfo;
  final String sizeGuide;
  final double ratings;
  final int reviewsCount;
  final String? seller;

  // ✅ NEW FIELDS
  final double? weight; // in grams
  final Dimensions? dimensions;
  final ReturnPolicy? returnPolicy;
  final bool isFeatured;
  final int lowStockThreshold;
  final String status;
  final String? metaTitle;
  final String? metaDescription;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    this.discountPrice,
    required this.stock,
    required this.brand,
    required this.category,
    required this.images,
    required this.colors,
    required this.sizes,
    required this.specifications,
    required this.keyInfo,
    required this.sizeGuide,
    required this.ratings,
    required this.reviewsCount,
    this.seller,
    this.weight,
    this.dimensions,
    this.returnPolicy,
    this.isFeatured = false,
    this.lowStockThreshold = 5,
    this.status = 'published',
    this.metaTitle,
    this.metaDescription,
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json['_id'] ?? '',
        name: json['name'] ?? '',
        description: json['description'] ?? '',
        price: (json['price'] ?? 0).toDouble(),
        discountPrice: json['discountPrice'] != null
            ? (json['discountPrice'] as num).toDouble()
            : null,
        stock: json['stock'] ?? 0,
        brand: json['brand'] ?? '',
        category: json['category']?.toString() ?? '',
        images: List<String>.from(json['images'] ?? []),
        colors: List<String>.from(json['colors'] ?? []),
        sizes: List<String>.from(json['sizes'] ?? []),
        specifications: (json['specifications'] as List? ?? [])
            .map((e) => Spec.fromJson(e))
            .toList(),
        keyInfo: (json['keyInfo'] as List? ?? [])
            .map((e) => Spec.fromJson(e))
            .toList(),
        sizeGuide: json['sizeGuide'] ?? '',
        ratings: (json['ratings'] ?? 0).toDouble(),
        reviewsCount: json['reviewsCount'] ?? 0,
        seller: json['seller'],
        // ✅ NEW FIELDS
        weight: json['weight']?.toDouble(),
        dimensions: json['dimensions'] != null
            ? Dimensions.fromJson(json['dimensions'])
            : null,
        returnPolicy: json['returnPolicy'] != null
            ? ReturnPolicy.fromJson(json['returnPolicy'])
            : null,
        isFeatured: json['isFeatured'] ?? false,
        lowStockThreshold: json['lowStockThreshold'] ?? 5,
        status: json['status'] ?? 'published',
        metaTitle: json['metaTitle'],
        metaDescription: json['metaDescription'],
      );

  // ✅ Helper to check low stock
  bool get isLowStock => stock > 0 && stock <= lowStockThreshold;
}