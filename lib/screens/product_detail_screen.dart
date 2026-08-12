import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';
import '../widgets/glass_button.dart';
import '../services/database_helper.dart';
import 'cart_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final Map<String, dynamic> product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<Map<String, dynamic>> _reviews = [];
  bool _isWishlisted = false;
  int _quantity = 1;
  int _selectedRating = 5;
  final TextEditingController _commentController = TextEditingController();

  String get _currentUserId => _auth.currentUser?.uid ?? 'guest_user';

  @override
  void initState() {
    super.initState();
    _loadData();
    _checkWishlistStatus();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  String _getProductId() {
    return widget.product['id']?.toString() ??
        widget.product['productId']?.toString() ??
        widget.product['name']?.toString() ??
        widget.product['title']?.toString() ??
        'unknown_product';
  }

  String _getProductName() {
    return (widget.product['name'] ?? widget.product['title'] ?? 'Laptop Product').toString().trim();
  }

  String _getProductImage() {
    return (widget.product['image_url'] ?? widget.product['imageUrl'] ?? '').toString().trim();
  }

  double _parsePrice(dynamic priceVal) {
    if (priceVal == null) return 0.0;
    if (priceVal is num) return priceVal.toDouble();
    if (priceVal is String) {
      String cleaned = priceVal.replaceAll(RegExp(r'[^0-9.]'), '');
      return double.tryParse(cleaned) ?? 0.0;
    }
    return 0.0;
  }

  // --- Check Firestore Wishlist Status ---
  Future<void> _checkWishlistStatus() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final productId = _getProductId();
    final doc = await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('wishlist')
        .doc(productId)
        .get();

    if (mounted) {
      setState(() {
        _isWishlisted = doc.exists;
      });
    }
  }

  Future<void> _loadData() async {
    final productId = _getProductId();
    final reviews = await DatabaseHelper.instance.getReviews(productId);

    if (mounted) {
      setState(() {
        _reviews = reviews;
      });
    }
  }

  Future<void> _submitReview() async {
    if (_commentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please write a comment before submitting.'),
          backgroundColor: AppColors.coralRed,
        ),
      );
      return;
    }

    final productId = _getProductId();

    await DatabaseHelper.instance.addReview(
      productId,
      _currentUserId,
      _selectedRating.toDouble(),
      _commentController.text.trim(),
    );

    _commentController.clear();
    _loadData();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Review Added!'), backgroundColor: AppColors.neonTeal),
      );
    }
  }

  // --- Toggle Wishlist in Cloud Firestore ---
  Future<void> _toggleWishlist() async {
    final user = _auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login to modify wishlist')),
      );
      return;
    }

    final productId = _getProductId();
    final productName = _getProductName();
    final imageUrl = _getProductImage();
    final price = _parsePrice(widget.product['price']);

    final ref = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('wishlist')
        .doc(productId);

    if (_isWishlisted) {
      await ref.delete();
      if (mounted) {
        setState(() {
          _isWishlisted = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$productName Wishlist se remove ho gaya!'),
            backgroundColor: AppColors.coralRed,
            duration: const Duration(seconds: 1),
          ),
        );
      }
    } else {
      final Map<String, dynamic> wishlistData = {
        'productId': productId,
        'title': productName,
        'name': productName,
        'price': price,
        'imageUrl': imageUrl,
        'image_url': imageUrl,
        'brand': widget.product['brand'] ?? 'Laptop',
        'addedAt': FieldValue.serverTimestamp(),
      };

      await ref.set(wishlistData);
      if (mounted) {
        setState(() {
          _isWishlisted = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$productName Wishlist me add ho gaya hai!'),
            backgroundColor: AppColors.neonTeal,
            duration: const Duration(seconds: 1),
          ),
        );
      }
    }
  }

  // --- Dynamic Firestore Add To Cart Logic ---
  Future<void> _addToCart() async {
    final user = _auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login to add items to cart')),
      );
      return;
    }

    final productId = _getProductId();
    final productName = _getProductName();
    final imageUrl = _getProductImage();
    final price = _parsePrice(widget.product['price']);

    final cartRef = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('cart')
        .doc(productId);

    final cartDoc = await cartRef.get();

    if (cartDoc.exists) {
      // If item exists, update the quantity with selected _quantity
      final currentQty = (cartDoc.data()?['quantity'] as num?)?.toInt() ?? 1;
      await cartRef.update({'quantity': currentQty + _quantity});
    } else {
      // If new item, create document
      final Map<String, dynamic> cartData = {
        'productId': productId,
        'title': productName,
        'name': productName,
        'price': price,
        'imageUrl': imageUrl,
        'image_url': imageUrl,
        'brand': widget.product['brand'] ?? 'Laptop',
        'quantity': _quantity,
        'addedAt': FieldValue.serverTimestamp(),
      };
      await cartRef.set(cartData);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added $_quantity "$productName" to Cart!'),
          backgroundColor: AppColors.neonTeal,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final double price = _parsePrice(widget.product['price']);
    final String productId = _getProductId();
    final String imageUrl = _getProductImage();

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _isWishlisted ? Icons.favorite : Icons.favorite_border,
              color: AppColors.coralRed,
            ),
            onPressed: _toggleWishlist,
          ),
          IconButton(
            icon: const Icon(Icons.shopping_cart, color: AppColors.textPrimary),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen(showAppBar: true)));
            },
          )
        ],
      ),
      body: Container(
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.bgDarkNavy,
              AppColors.bgIndigo,
              AppColors.bgSlate,
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 10.0, bottom: 100.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product Image Container
                Center(
                  child: Hero(
                    tag: 'product-$productId',
                    child: imageUrl.isNotEmpty
                        ? Image.network(
                      imageUrl,
                      height: 230,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) =>
                      const Icon(Icons.laptop_mac, size: 100, color: Colors.white),
                    )
                        : const Icon(Icons.laptop_mac, size: 100, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 20),

                // Product Info Glass Card
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            (widget.product['brand'] ?? 'Brand').toString().toUpperCase(),
                            style: const TextStyle(
                              color: AppColors.neonTeal,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Row(
                            children: [
                              const Icon(Icons.star, color: AppColors.goldAmber, size: 18),
                              const SizedBox(width: 4),
                              Text(
                                '${widget.product['rating'] ?? '4.5'} (${_reviews.length} Reviews)',
                                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _getProductName(),
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Rs. ${price.toInt()}',
                        style: const TextStyle(
                          color: AppColors.neonTeal,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        widget.product['description'] ?? 'No description available for this product.',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Specifications
                      const Text(
                        'Specifications',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildSpecRow('Processor', widget.product['processor'] ?? 'Core i7 / Ryzen 7'),
                      _buildSpecRow('RAM', widget.product['ram'] ?? '16 GB'),
                      _buildSpecRow('Storage', widget.product['storage'] ?? '512 GB SSD'),
                      _buildSpecRow('Display', widget.product['display'] ?? '15.6" FHD'),
                    ],
                  ),
                ),

                const SizedBox(height: 30),
                const Text(
                  'Customer Reviews',
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 15),

                // Write Review Form
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Add Your Rating:', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 8),
                      Row(
                        children: List.generate(5, (index) {
                          return GestureDetector(
                            onTap: () => setState(() => _selectedRating = index + 1),
                            child: Icon(
                              index < _selectedRating ? Icons.star : Icons.star_border,
                              color: AppColors.goldAmber,
                              size: 28,
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _commentController,
                        style: const TextStyle(color: AppColors.textPrimary),
                        maxLines: 2,
                        decoration: const InputDecoration(
                          hintText: 'Share your thoughts about this product...',
                          hintStyle: TextStyle(color: AppColors.textSecondary),
                          border: InputBorder.none,
                        ),
                      ),
                      const Divider(color: AppColors.glassBorder),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: _submitReview,
                          icon: const Icon(Icons.send, size: 16, color: AppColors.neonTeal),
                          label: const Text('Submit', style: TextStyle(color: AppColors.neonTeal, fontWeight: FontWeight.bold)),
                        ),
                      )
                    ],
                  ),
                ),

                const SizedBox(height: 15),

                // Review List
                if (_reviews.isEmpty)
                  const GlassCard(
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Center(
                        child: Text('No reviews yet. Be the first to review!', style: TextStyle(color: AppColors.textSecondary)),
                      ),
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _reviews.length,
                    itemBuilder: (context, index) {
                      final review = _reviews[index];
                      final String userText = (review['userId'] ?? 'User').toString();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10.0),
                        child: GlassCard(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    userText.length > 6 ? userText.substring(0, 6) : userText,
                                    style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
                                  ),
                                  Row(
                                    children: [
                                      const Icon(Icons.star, color: AppColors.goldAmber, size: 14),
                                      const SizedBox(width: 4),
                                      Text(review['rating']?.toString() ?? '5.0', style: const TextStyle(color: AppColors.textSecondary)),
                                    ],
                                  )
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(review['comment'] ?? '', style: const TextStyle(color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),

      // Fixed Bottom Bar for Purchase
      bottomSheet: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.bgDarkNavy.withOpacity(0.95),
          border: const Border(top: BorderSide(color: AppColors.glassBorder, width: 1)),
        ),
        child: Row(
          children: [
            // Quantity Selector
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.glassBorder),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove, size: 18, color: AppColors.textPrimary),
                    onPressed: () {
                      if (_quantity > 1) setState(() => _quantity--);
                    },
                  ),
                  Text('$_quantity', style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 16)),
                  IconButton(
                    icon: const Icon(Icons.add, size: 18, color: AppColors.textPrimary),
                    onPressed: () => setState(() => _quantity++),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 15),

            // Sticky Add To Cart Button
            Expanded(
              child: GradientButton(
                text: 'ADD TO CART (Rs. ${(price * _quantity).toInt()})',
                onPressed: _addToCart,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpecRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
          Text(value, style: const TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}