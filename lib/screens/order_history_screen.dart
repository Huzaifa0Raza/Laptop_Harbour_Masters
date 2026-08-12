import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'delivered':
      case 'completed':
        return AppColors.neonTeal;
      case 'shipped':
      case 'processing':
      case 'pending':
        return AppColors.goldAmber;
      case 'cancelled':
      case 'rejected':
        return AppColors.coralRed;
      default:
        return AppColors.textSecondary;
    }
  }

  String _formatOrderId(String rawId, int index) {
    if (rawId.isEmpty) return 'Order #${index + 1}';
    if (rawId.length > 8) {
      return 'Order #${rawId.substring(0, 8).toUpperCase()}';
    }
    return 'Order #$rawId';
  }

  String _formatDate(dynamic dateValue) {
    if (dateValue == null) return 'N/A';
    try {
      DateTime parsed;
      if (dateValue is Timestamp) {
        parsed = dateValue.toDate();
      } else if (dateValue is String) {
        parsed = DateTime.parse(dateValue);
      } else {
        return 'N/A';
      }
      final day = parsed.day.toString().padLeft(2, '0');
      final month = parsed.month.toString().padLeft(2, '0');
      return '$day/$month/${parsed.year}';
    } catch (_) {
      return 'N/A';
    }
  }

  String _formatPrice(dynamic priceValue) {
    final num price = num.tryParse(priceValue?.toString() ?? '0') ?? 0;
    return price.toInt().toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order History', style: TextStyle(color: AppColors.textPrimary)),
        backgroundColor: AppColors.bgDarkNavy,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: Container(
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.bgDarkNavy, AppColors.bgIndigo, AppColors.bgSlate],
          ),
        ),
        child: user == null
            ? const Center(
          child: Text(
            'Please login to view your order history',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        )
            : StreamBuilder<QuerySnapshot>(
          // Fetch orders from Firestore for the current user
          stream: _firestore
              .collection('orders')
              .where('userId', isEqualTo: user.uid)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: AppColors.neonTeal));
            }

            if (snapshot.hasError) {
              return Center(
                child: Text(
                  'Error loading orders: ${snapshot.error}',
                  style: const TextStyle(color: AppColors.coralRed),
                ),
              );
            }

            final docs = snapshot.data?.docs ?? [];

            // Sort local list by createdAt timestamp if available
            final List<QueryDocumentSnapshot> sortedDocs = List.from(docs)
              ..sort((a, b) {
                final dataA = a.data() as Map<String, dynamic>;
                final dataB = b.data() as Map<String, dynamic>;
                final timeA = dataA['createdAt'] ?? dataA['date'];
                final timeB = dataB['createdAt'] ?? dataB['date'];

                if (timeA is Timestamp && timeB is Timestamp) {
                  return timeB.compareTo(timeA);
                }
                return 0;
              });

            if (sortedDocs.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 150),
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.receipt_long_outlined, size: 70, color: AppColors.textSecondary),
                        SizedBox(height: 16),
                        Text(
                          'No orders placed yet',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Your past orders will appear here',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: sortedDocs.length,
              itemBuilder: (context, index) {
                final doc = sortedDocs[index];
                final order = doc.data() as Map<String, dynamic>;
                order['id'] = doc.id;

                final status = (order['status'] ?? 'Processing').toString();
                final statusColor = _getStatusColor(status);
                final dynamic totalAmount = order['totalAmount'] ?? order['total'] ?? 0;
                final List items = order['items'] is List ? order['items'] : [];
                final dynamic orderDate = order['createdAt'] ?? order['date'];

                return Padding(
                  padding: const EdgeInsets.only(bottom: 15),
                  child: GlassCard(
                    padding: const EdgeInsets.all(16),
                    child: ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: const EdgeInsets.only(top: 10),
                      iconColor: AppColors.neonTeal,
                      collapsedIconColor: AppColors.textSecondary,
                      title: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatOrderId(doc.id, index),
                            style: const TextStyle(
                              color: AppColors.neonTeal,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: statusColor.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: statusColor.withOpacity(0.5)),
                            ),
                            child: Text(
                              status.toUpperCase(),
                              style: TextStyle(
                                color: statusColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Date: ${_formatDate(orderDate)}',
                              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                            ),
                            Text(
                              'Rs. ${_formatPrice(totalAmount)}',
                              style: const TextStyle(
                                color: AppColors.primaryAction,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                      children: [
                        const Divider(color: AppColors.glassBorder, height: 20),

                        // Shipping Address Section
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.location_on_outlined, size: 16, color: AppColors.textSecondary),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Address: ${order['shippingAddress'] ?? order['address'] ?? 'N/A'}',
                                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                              ),
                            ),
                          ],
                        ),

                        // Items List inside Order
                        if (items.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Ordered Items:',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          ...items.map((item) {
                            final itemMap = Map<String, dynamic>.from(item is Map ? item : {});
                            final dynamic price = itemMap['price'] ?? 0;
                            final int qty = int.tryParse(itemMap['quantity']?.toString() ?? '1') ?? 1;
                            final String itemName = (itemMap['name'] ?? itemMap['title'] ?? 'Laptop').toString();

                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4.0),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '• $itemName x$qty',
                                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                                    ),
                                  ),
                                  Text(
                                    'Rs. ${_formatPrice(price)}',
                                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ]
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}