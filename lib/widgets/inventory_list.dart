import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';
import '../services/database_helper.dart';
import 'product_dialog.dart';

class InventoryList extends StatelessWidget {
  final List<Map<String, dynamic>> products;
  final VoidCallback onRefresh;

  const InventoryList({
    Key? key,
    required this.products,
    required this.onRefresh,
  }) : super(key: key);

  Future<void> _deleteProduct(BuildContext context, int id) async {
    await DatabaseHelper.instance.deleteProduct(id);
    onRefresh();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Product deleted'), backgroundColor: AppColors.coralRed),
    );
  }

  void _showEditProductDialog(BuildContext context, Map<String, dynamic> product) {
    showDialog(
      context: context,
      builder: (context) => ProductDialog(
        product: product,
        onSuccess: onRefresh,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GlassCard(
            padding: const EdgeInsets.all(10),
            child: ListTile(
              leading: Image.network(
                product['image_url'],
                width: 50,
                errorBuilder: (c, e, s) => const Icon(Icons.laptop, color: Colors.white),
              ),
              title: Text(product['name'], style: const TextStyle(color: Colors.white, fontSize: 14)),
              subtitle: Text('\$${product['price']} - Stock: ${product['stock']}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit, color: AppColors.neonTeal),
                    onPressed: () => _showEditProductDialog(context, product),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, color: AppColors.coralRed),
                    onPressed: () => _deleteProduct(context, product['id']),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}