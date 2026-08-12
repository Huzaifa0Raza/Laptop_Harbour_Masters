import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';
import '../widgets/glass_button.dart';
import 'checkout_screen.dart';

class CartScreen extends StatefulWidget {
  final bool showAppBar;

  const CartScreen({
    super.key,
    this.showAppBar = false,
  });

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Helper function to safely parse price (String, int, double all supported)
  double _parsePrice(dynamic priceVal) {
    if (priceVal == null) return 0.0;
    if (priceVal is num) return priceVal.toDouble();
    if (priceVal is String) {
      String cleaned = priceVal.replaceAll(RegExp(r'[^0-9.]'), '');
      return double.tryParse(cleaned) ?? 0.0;
    }
    return 0.0;
  }

  // Helper function to safely parse quantity
  int _parseQuantity(dynamic qtyVal) {
    if (qtyVal == null) return 1;
    if (qtyVal is num) return qtyVal.toInt();
    if (qtyVal is String) return int.tryParse(qtyVal) ?? 1;
    return 1;
  }

  String _formatCurrency(double amount) {
    final int val = amount.toInt();
    final String str = val.toString();
    final RegExp reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return str.replaceAllMapped(reg, (Match m) => '${m[1]},');
  }

  Future<void> _updateQuantity(String docId, int currentQuantity, int change) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final newQuantity = currentQuantity + change;
    final cartRef = _firestore.collection('users').doc(user.uid).collection('cart').doc(docId);

    if (newQuantity < 1) {
      await cartRef.delete();
    } else {
      await cartRef.update({'quantity': newQuantity});
    }
  }

  Future<void> _removeItem(String docId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore.collection('users').doc(user.uid).collection('cart').doc(docId).delete();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Item removed from cart'),
          backgroundColor: AppColors.coralRed,
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  Future<void> _clearAllCart() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.bgDarkNavy,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.glassBorder),
        ),
        title: const Text('Clear Shopping Cart?', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
        content: const Text('Kiya aap tamam items cart se remove karna chahte hain?', style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.coralRed),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear All', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final snapshot = await _firestore.collection('users').doc(user.uid).collection('cart').get();
      final batch = _firestore.batch();
      for (var doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _auth.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        backgroundColor: AppColors.bgDarkNavy,
        body: Center(
          child: Text('Please log in to view cart', style: TextStyle(color: AppColors.textPrimary, fontSize: 16)),
        ),
      );
    }

    return Scaffold(
      appBar: widget.showAppBar
          ? AppBar(
        title: const Text('Shopping Cart', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.bgDarkNavy,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      )
          : null,
      body: Container(
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.bgDarkNavy, AppColors.bgIndigo, AppColors.bgSlate],
          ),
        ),
        child: StreamBuilder<QuerySnapshot>(
          stream: _firestore
              .collection('users')
              .doc(currentUser.uid)
              .collection('cart')
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: AppColors.neonTeal));
            }

            final docs = snapshot.data?.docs ?? [];

            if (docs.isEmpty) {
              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Container(
                  height: MediaQuery.of(context).size.height * 0.75,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.neonTeal.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.shopping_cart_outlined, size: 70, color: AppColors.neonTeal),
                      ),
                      const SizedBox(height: 20),
                      const Text('Your Cart is Empty', style: TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      const Text(
                        'Aap ne abhi tak koi laptop cart me add nahi kiya.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: 200,
                        child: GradientButton(
                          text: 'EXPLORE LAPTOPS',
                          onPressed: () {
                            if (Navigator.canPop(context)) {
                              Navigator.pop(context);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            // Calculate Total Price safely
            double totalPrice = 0.0;
            for (var doc in docs) {
              final data = doc.data() as Map<String, dynamic>;
              final price = _parsePrice(data['price']);
              final qty = _parseQuantity(data['quantity']);
              totalPrice += (price * qty);
            }

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${docs.length} ${docs.length == 1 ? 'Item' : 'Items'} in Cart',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                      ),
                      TextButton.icon(
                        onPressed: _clearAllCart,
                        icon: const Icon(Icons.delete_sweep_outlined, color: AppColors.coralRed, size: 18),
                        label: const Text('Clear All', style: TextStyle(color: AppColors.coralRed, fontSize: 12)),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      final item = doc.data() as Map<String, dynamic>;
                      final docId = doc.id;

                      final itemPrice = _parsePrice(item['price']);
                      final itemQty = _parseQuantity(item['quantity']);
                      final itemTotal = itemPrice * itemQty;

                      final String title = item['title'] ?? item['name'] ?? item['productName'] ?? 'Laptop Product';
                      final String imageUrl = item['imageUrl'] ?? item['image_url'] ?? item['image'] ?? '';

                      return Dismissible(
                        key: Key(docId),
                        direction: DismissDirection.endToStart,
                        confirmDismiss: (_) async {
                          return await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              backgroundColor: AppColors.bgDarkNavy,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              title: const Text('Remove Item?', style: TextStyle(color: AppColors.textPrimary)),
                              content: Text('Remove "$title" from cart?', style: const TextStyle(color: AppColors.textSecondary)),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context, false),
                                  child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
                                ),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.coralRed),
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Remove', style: TextStyle(color: Colors.white)),
                                ),
                              ],
                            ),
                          );
                        },
                        onDismissed: (_) => _removeItem(docId),
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: AppColors.coralRed.withOpacity(0.8),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(Icons.delete, color: Colors.white, size: 28),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: GlassCard(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    color: Colors.black.withOpacity(0.3),
                                    child: imageUrl.isNotEmpty
                                        ? Image.network(
                                      imageUrl,
                                      width: 75,
                                      height: 75,
                                      fit: BoxFit.cover,
                                      errorBuilder: (c, e, s) => Container(
                                        width: 75,
                                        height: 75,
                                        color: Colors.black26,
                                        child: const Icon(Icons.laptop, color: AppColors.neonTeal, size: 36),
                                      ),
                                    )
                                        : Container(
                                      width: 75,
                                      height: 75,
                                      color: Colors.black26,
                                      child: const Icon(Icons.laptop, color: AppColors.neonTeal, size: 36),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 14),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Rs. ${_formatCurrency(itemPrice)} each',
                                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Rs. ${_formatCurrency(itemTotal)}',
                                        style: const TextStyle(color: AppColors.neonTeal, fontWeight: FontWeight.bold, fontSize: 15),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.3),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: AppColors.glassBorder, width: 0.5),
                                  ),
                                  child: Row(
                                    children: [
                                      InkWell(
                                        onTap: () => _updateQuantity(docId, itemQty, -1),
                                        child: const Padding(
                                          padding: EdgeInsets.all(6),
                                          child: Icon(Icons.remove, color: AppColors.textPrimary, size: 16),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 8),
                                        child: Text(
                                          '$itemQty',
                                          style: const TextStyle(color: AppColors.neonTeal, fontWeight: FontWeight.bold, fontSize: 14),
                                        ),
                                      ),
                                      InkWell(
                                        onTap: () => _updateQuantity(docId, itemQty, 1),
                                        child: const Padding(
                                          padding: EdgeInsets.all(6),
                                          child: Icon(Icons.add, color: AppColors.textPrimary, size: 16),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Checkout Section
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  decoration: BoxDecoration(
                    color: AppColors.bgDarkNavy.withOpacity(0.95),
                    border: const Border(top: BorderSide(color: AppColors.glassBorder, width: 0.8)),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Total Price', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                          Text(
                            'Rs. ${_formatCurrency(totalPrice)}',
                            style: const TextStyle(color: AppColors.neonTeal, fontWeight: FontWeight.bold, fontSize: 18),
                          ),
                        ],
                      ),
                      SizedBox(
                        width: 150,
                        child: GradientButton(
                          text: 'CHECKOUT',
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CheckoutScreen(totalAmount: totalPrice),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}