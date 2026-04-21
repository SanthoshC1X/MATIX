import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../providers/analytics_provider.dart';
import '../../models/analytics_model.dart';
import '../../widgets/common_widgets.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AnalyticsProvider>().loadAnalytics();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AnalyticsProvider>(
      builder: (context, provider, _) {
        if (provider.state == AnalyticsState.loading) {
          return const LoadingOverlay(message: 'Loading analytics...');
        }

        if (provider.state == AnalyticsState.error) {
          return ErrorView(
            message: provider.errorMessage ?? 'Failed to load analytics',
            onRetry: () => provider.loadAnalytics(),
          );
        }

        if (provider.summary == null) {
          return const EmptyState(
            message: 'No analytics data available',
            icon: Icons.bar_chart_outlined,
          );
        }

        return RefreshIndicator(
          onRefresh: provider.loadAnalytics,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _FilterBar(provider: provider),
              const SizedBox(height: 16),
              _SummaryCards(summary: provider.summary!),
              const SizedBox(height: 24),
              if (provider.summary!.products.isNotEmpty) ...[
                Text(
                  'Revenue by Product',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                _RevenueBarChart(products: provider.summary!.products),
                const SizedBox(height: 24),
                Text(
                  'Product Performance',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                ...provider.summary!.products
                    .map((p) => _ProductAnalyticsCard(analytics: p)),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _FilterBar extends StatelessWidget {
  final AnalyticsProvider provider;

  const _FilterBar({required this.provider});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: DropdownButtonFormField<String>(
            value: provider.filterStatus,
            decoration: const InputDecoration(
              labelText: 'Status Filter',
              border: OutlineInputBorder(),
              isDense: true,
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            items: const [
              DropdownMenuItem(value: null, child: Text('All')),
              DropdownMenuItem(
                  value: 'published', child: Text('Published')),
              DropdownMenuItem(value: 'draft', child: Text('Draft')),
              DropdownMenuItem(
                  value: 'archived', child: Text('Archived')),
            ],
            onChanged: (v) {
              provider.setFilter(
                status: v,
                start: provider.startDate,
                end: provider.endDate,
              );
              provider.loadAnalytics();
            },
          ),
        ),
        if (provider.filterStatus != null ||
            provider.startDate != null) ...[
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.clear),
            tooltip: 'Clear filters',
            onPressed: () {
              provider.clearFilters();
              provider.loadAnalytics();
            },
          ),
        ],
      ],
    );
  }
}

class _SummaryCards extends StatelessWidget {
  final AnalyticsSummary summary;

  const _SummaryCards({required this.summary});

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: '\$');
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.3,
      children: [
        StatCard(
          title: 'Total Revenue',
          value: currency.format(summary.totalRevenue),
          icon: Icons.attach_money,
          color: Colors.green,
        ),
        StatCard(
          title: 'Total Orders',
          value: summary.totalOrders.toString(),
          icon: Icons.shopping_bag_outlined,
          color: Colors.blue,
        ),
        StatCard(
          title: 'Total Views',
          value: summary.totalViews.toString(),
          icon: Icons.visibility_outlined,
          color: Colors.purple,
        ),
        StatCard(
          title: 'Active Products',
          value: summary.totalProducts.toString(),
          icon: Icons.inventory_2_outlined,
          color: Colors.orange,
        ),
      ],
    );
  }
}

class _RevenueBarChart extends StatelessWidget {
  final List<ProductAnalytics> products;

  const _RevenueBarChart({required this.products});

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) return const SizedBox.shrink();

    final maxRevenue =
        products.map((p) => p.revenue).fold<double>(0, (a, b) => a > b ? a : b);

    return SizedBox(
      height: 220,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: maxRevenue * 1.2,
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    return BarTooltipItem(
                      '\$${rod.toY.toStringAsFixed(2)}',
                      const TextStyle(color: Colors.white),
                    );
                  },
                ),
              ),
              titlesData: FlTitlesData(
                leftTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx < 0 || idx >= products.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          products[idx].productName.length > 8
                              ? '${products[idx].productName.substring(0, 8)}...'
                              : products[idx].productName,
                          style: const TextStyle(fontSize: 10),
                        ),
                      );
                    },
                  ),
                ),
              ),
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              barGroups: products.asMap().entries.map((entry) {
                return BarChartGroupData(
                  x: entry.key,
                  barRods: [
                    BarChartRodData(
                      toY: entry.value.revenue,
                      color: Theme.of(context).colorScheme.primary,
                      width: 20,
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4)),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProductAnalyticsCard extends StatelessWidget {
  final ProductAnalytics analytics;

  const _ProductAnalyticsCard({required this.analytics});

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: '\$');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        title: Text(
          analytics.productName,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
            'Revenue: ${currency.format(analytics.revenue)}'),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              children: [
                _MetricRow(
                    label: 'Views',
                    value: analytics.views.toString(),
                    icon: Icons.visibility_outlined),
                _MetricRow(
                    label: 'Clicks',
                    value: analytics.clicks.toString(),
                    icon: Icons.ads_click),
                _MetricRow(
                    label: 'Purchases',
                    value: analytics.purchases.toString(),
                    icon: Icons.shopping_bag_outlined),
                _MetricRow(
                    label: 'Conversion',
                    value:
                        '${analytics.conversionRate.toStringAsFixed(1)}%',
                    icon: Icons.trending_up),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _MetricRow(
      {required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey),
          const SizedBox(width: 8),
          Text(label,
              style: const TextStyle(color: Colors.grey)),
          const Spacer(),
          Text(value,
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
