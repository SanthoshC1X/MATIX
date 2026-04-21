class ProductAnalytics {
  final String productId;
  final String productName;
  final int views;
  final int clicks;
  final int purchases;
  final double revenue;
  final double conversionRate;
  final List<DailyMetric> dailyMetrics;

  const ProductAnalytics({
    required this.productId,
    required this.productName,
    required this.views,
    required this.clicks,
    required this.purchases,
    required this.revenue,
    required this.conversionRate,
    this.dailyMetrics = const [],
  });

  factory ProductAnalytics.fromJson(Map<String, dynamic> json) {
    return ProductAnalytics(
      productId: json['productId'] as String? ?? '',
      productName: json['productName'] as String? ?? '',
      views: (json['views'] as num?)?.toInt() ?? 0,
      clicks: (json['clicks'] as num?)?.toInt() ?? 0,
      purchases: (json['purchases'] as num?)?.toInt() ?? 0,
      revenue: (json['revenue'] as num?)?.toDouble() ?? 0.0,
      conversionRate: (json['conversionRate'] as num?)?.toDouble() ?? 0.0,
      dailyMetrics: (json['dailyMetrics'] as List<dynamic>?)
              ?.map((e) => DailyMetric.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class DailyMetric {
  final DateTime date;
  final int views;
  final int purchases;
  final double revenue;

  const DailyMetric({
    required this.date,
    required this.views,
    required this.purchases,
    required this.revenue,
  });

  factory DailyMetric.fromJson(Map<String, dynamic> json) {
    return DailyMetric(
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      views: (json['views'] as num?)?.toInt() ?? 0,
      purchases: (json['purchases'] as num?)?.toInt() ?? 0,
      revenue: (json['revenue'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class AnalyticsSummary {
  final int totalProducts;
  final int totalOrders;
  final double totalRevenue;
  final int totalViews;
  final List<ProductAnalytics> products;

  const AnalyticsSummary({
    required this.totalProducts,
    required this.totalOrders,
    required this.totalRevenue,
    required this.totalViews,
    required this.products,
  });

  factory AnalyticsSummary.fromJson(Map<String, dynamic> json) {
    return AnalyticsSummary(
      totalProducts: (json['totalProducts'] as num?)?.toInt() ?? 0,
      totalOrders: (json['totalOrders'] as num?)?.toInt() ?? 0,
      totalRevenue: (json['totalRevenue'] as num?)?.toDouble() ?? 0.0,
      totalViews: (json['totalViews'] as num?)?.toInt() ?? 0,
      products: (json['products'] as List<dynamic>?)
              ?.map((e) => ProductAnalytics.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}
