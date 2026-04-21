class OrderModel {
  final String? id;
  final String productId;
  final String productName;
  final double price;
  final int quantity;
  final String buyerName;
  final String buyerEmail;
  final String buyerAddress;
  final String? status;
  final DateTime? createdAt;

  const OrderModel({
    this.id,
    required this.productId,
    required this.productName,
    required this.price,
    required this.quantity,
    required this.buyerName,
    required this.buyerEmail,
    required this.buyerAddress,
    this.status,
    this.createdAt,
  });

  double get total => price * quantity;

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      id: json['_id'] as String? ?? json['id'] as String?,
      productId: json['productId'] as String? ?? '',
      productName: json['productName'] as String? ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      buyerName: json['buyerName'] as String? ?? '',
      buyerEmail: json['buyerEmail'] as String? ?? '',
      buyerAddress: json['buyerAddress'] as String? ?? '',
      status: json['status'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'productName': productName,
        'price': price,
        'quantity': quantity,
        'buyerName': buyerName,
        'buyerEmail': buyerEmail,
        'buyerAddress': buyerAddress,
      };
}

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final bool isError;

  ChatMessage({
    required this.text,
    required this.isUser,
    DateTime? timestamp,
    this.isError = false,
  }) : timestamp = timestamp ?? DateTime.now();
}
