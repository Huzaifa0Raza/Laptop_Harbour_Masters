import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';
import '../services/database_helper.dart';

class RecentOrdersList extends StatelessWidget {
  final List<Map<String, dynamic>> orders;
  final VoidCallback onStatusChanged;

  const RecentOrdersList({
    Key? key,
    required this.orders,
    required this.onStatusChanged,
  }) : super(key: key);

  Future<void> _updateOrderStatus(BuildContext context, int id, String currentStatus) async {
    String? newStatus = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Update Status', style: TextStyle(color: Colors.white)),
        backgroundColor: AppColors.bgSlate,
        children: ['Processing', 'Shipped', 'Delivered', 'Cancelled'].map((status) {
          return SimpleDialogOption(
            onPressed: () => Navigator.pop(context, status),
            child: Text(
              status,
              style: TextStyle(color: status == currentStatus ? AppColors.neonTeal : Colors.white),
            ),
          );
        }).toList(),
      ),
    );

    if (newStatus != null && newStatus != currentStatus) {
      await DatabaseHelper.instance.updateOrderStatus(id, newStatus);
      onStatusChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return const Text('No orders yet.', style: TextStyle(color: AppColors.textSecondary));
    }

    final recentOrders = orders.length > 5 ? orders.sublist(0, 5) : orders;

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: recentOrders.length,
      itemBuilder: (context, index) {
        final order = recentOrders[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GlassCard(
            padding: const EdgeInsets.all(15),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Order #${order['id']}', style: const TextStyle(color: AppColors.neonTeal, fontWeight: FontWeight.bold)),
                    Text('User: ${order['userId']}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  ],
                ),
                GestureDetector(
                  onTap: () => _updateOrderStatus(context, order['id'], order['status']),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('\$${order['total']}', style: const TextStyle(color: AppColors.primaryAction, fontWeight: FontWeight.bold)),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(order['status'], style: const TextStyle(color: AppColors.goldAmber, fontSize: 12)),
                          const SizedBox(width: 4),
                          const Icon(Icons.edit, color: AppColors.goldAmber, size: 12),
                        ],
                      ),
                    ],
                  ),
                )
              ],
            ),
          ),
        );
      },
    );
  }
}