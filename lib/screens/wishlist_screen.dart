import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';
import 'product_detail_screen.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  double _parsePrice(dynamic priceVal) {
    if (priceVal == null) return 0.0;
    if (priceVal is num) return priceVal.toDouble();
    if (priceVal is String) {
      String cleaned = priceVal.replaceAll(RegExp(r'[^0-9.]'), '');
      return double.tryParse(cleaned) ?? 0.0;
    }
    return 0.0;
  }

  String _formatCurrency(double amount) {
    final int val = amount.toInt();
    final String str = val.toString();
    final RegExp reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return str.replaceAllMapped(reg, (Match m) => '${m[1]},');
  }

  Future<void> _removeFromWishlist(String docId, String productName) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      // Direct delete from user subcollection
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('wishlist')
          .doc(docId)
          .delete();

      // Also try deleting from global wishlist collection if present
      final globalDocs = await _firestore
          .collection('wishlist')
          .where('userId', isEqualTo: user.uid)
          .where('productId', isEqualTo: docId)
          .get();

      for (var doc in globalDocs.docs) {
        await doc.reference.delete();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$productName wishlist se remove ho gaya!'),
            backgroundColor: AppColors.coralRed,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error removing item from Wishlist: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _auth.currentUser;

    if (currentUser == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('My Wishlist', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
          backgroundColor: AppColors.bgDarkNavy,
          elevation: 0,
        ),
        body: const Center(
          child: Text('Please log in to view wishlist', style: TextStyle(color: AppColors.textPrimary, fontSize: 16)),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Wishlist',
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
        ),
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
        child: StreamBuilder<QuerySnapshot>(
          stream: _firestore
              .collection('users')
              .doc(currentUser.uid)
              .collection('wishlist')
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: AppColors.neonTeal));
            }

            final docs = snapshot.data?.docs ?? [];

            if (docs.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.favorite_border, size: 80, color: AppColors.textSecondary),
                    SizedBox(height: 16),
                    Text(
                      'Aap ki wishlist khaali hai!',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 18),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: docs.length,
              itemBuilder: (context, index) {
                final doc = docs[index];
                final item = doc.data() as Map<String, dynamic>;
                final String docId = doc.id;

                final String productName = item['title'] ?? item['name'] ?? item['productName'] ?? 'Laptop';
                final String imageUrl = item['imageUrl'] ?? item['image_url'] ?? item['image'] ?? '';
                final double price = _parsePrice(item['price']);
                final String brand = (item['brand'] ?? 'LAPTOP').toString().toUpperCase();

                // Prepare standard product map for detail screen navigation
                final Map<String, dynamic> productData = Map<String, dynamic>.from(item);
                productData['id'] = docId;
                productData['title'] = productName;
                productData['imageUrl'] = imageUrl;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 15),
                  child: GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProductDetailScreen(product: productData),
                        ),
                      );
                    },
                    child: GlassCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          // Product Image
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: imageUrl.isNotEmpty
                                ? Image.network(
                              imageUrl,
                              width: 80,
                              height: 80,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(
                                    width: 80,
                                    height: 80,
                                    color: Colors.black26,
                                    child: const Icon(Icons.laptop, color: AppColors.neonTeal, size: 40),
                                  ),
                            )
                                : Container(
                              width: 80,
                              height: 80,
                              color: Colors.black26,
                              child: const Icon(Icons.laptop, color: AppColors.neonTeal, size: 40),
                            ),
                          ),
                          const SizedBox(width: 15),

                          // Details Section
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  brand,
                                  style: const TextStyle(
                                    color: AppColors.neonTeal,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  productName,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Rs. ${_formatCurrency(price)}',
                                  style: const TextStyle(
                                    color: AppColors.neonTeal,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Remove Button
                          IconButton(
                            icon: const Icon(Icons.favorite, color: AppColors.coralRed),
                            onPressed: () => _removeFromWishlist(docId, productName),
                          ),
                        ],
                      ),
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