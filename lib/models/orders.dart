class OrderItem {
  final String name;
  final String image;
  final double price;
  final int quantity;

  OrderItem({
    required this.name,
    required this.image,
    required this.price,
    required this.quantity,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      name: json['product']?['name'] ?? 'Unknown',
      image: (json['product']?['images']?.isNotEmpty ?? false)
          ? json['product']['images'][0]
          : 'https://via.placeholder.com/100',
      price: (json['price'] ?? 0).toDouble(),
      quantity: json['quantity'] ?? 1,
    );
  }
}

class Order {
  final String id;
  final List<OrderItem> items;
  final double totalAmount;
  final String status;
  final String paymentMethod;
  final String paymentStatus;
  final DateTime createdAt;
  final String? refundStatus;

  Order({
    required this.id,
    required this.items,
    required this.totalAmount,
    required this.status,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.createdAt,
    this.refundStatus,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    final itemsJson = json['orderItems'] as List? ?? [];
    return Order(
      id: json['_id'] ?? '',
      items: itemsJson.map((e) => OrderItem.fromJson(e)).toList(),
      totalAmount: (json['totalAmount'] ?? 0).toDouble(),
      status: json['orderStatus'] ?? 'Processing',
      paymentMethod: json['paymentMethod'] ?? 'COD',
      paymentStatus: json['paymentStatus'] ?? 'Pending',
      refundStatus: json['refundStatus'],
      createdAt: DateTime.parse(json['createdAt'] ?? DateTime.now().toString()),
    );
  }
}
