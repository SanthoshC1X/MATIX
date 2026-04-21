import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/analytics_provider.dart';
import '../../widgets/common_widgets.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductProvider>().loadProducts();
      context.read<AnalyticsProvider>().loadAnalytics();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final products = context.watch<ProductProvider>();
    final analytics = context.watch<AnalyticsProvider>();
    final currency = NumberFormat.currency(symbol: '\$');

    return RefreshIndicator(
      onRefresh: () async {
        await products.loadProducts();
        await analytics.loadAnalytics();
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Greeting
          Text(
            'Hello, ${auth.user?.displayName.split(' ').first ?? 'Seller'}!',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          Text(
            DateFormat('EEEE, MMMM d').format(DateTime.now()),
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: Colors.grey),
          ),
          const SizedBox(height: 24),

          // Summary Cards
          Text(
            'Overview',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          if (analytics.state == AnalyticsState.loading)
            const SizedBox(
              height: 120,
              child: Center(child: CircularProgressIndicator()),
            )
          else if (analytics.summary != null) ...[
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.3,
              children: [
                StatCard(
                  title: 'Total Revenue',
                  value: currency
                      .format(analytics.summary!.totalRevenue),
                  icon: Icons.attach_money,
                  color: Colors.green,
                ),
                StatCard(
                  title: 'Total Orders',
                  value: analytics.summary!.totalOrders.toString(),
                  icon: Icons.shopping_bag_outlined,
                  color: Colors.blue,
                ),
                StatCard(
                  title: 'Total Views',
                  value: analytics.summary!.totalViews.toString(),
                  icon: Icons.visibility_outlined,
                  color: Colors.purple,
                ),
                StatCard(
                  title: 'Products',
                  value: analytics.summary!.totalProducts.toString(),
                  icon: Icons.inventory_2_outlined,
                  color: Colors.orange,
                ),
              ],
            ),
          ],

          const SizedBox(height: 24),

          // Products Summary
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'My Products',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: () {},
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (products.state == ProductState.loading)
            const Center(child: CircularProgressIndicator())
          else if (products.products.isEmpty)
            const EmptyState(
              message: 'No products yet.\nCreate your first product!',
              icon: Icons.inventory_2_outlined,
            )
          else
            ...products.products.take(3).map((product) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: product.imageUrl != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              product.imageUrl!,
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.image_outlined,
                                size: 48,
                              ),
                            ),
                          )
                        : const Icon(Icons.image_outlined, size: 48),
                    title: Text(product.name),
                    subtitle:
                        Text(currency.format(product.price)),
                    trailing: StatusBadge(status: product.status),
                  ),
                )),
        ],
      ),
    );
  }
}
