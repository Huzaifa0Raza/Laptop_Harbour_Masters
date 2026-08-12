import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/seed_service.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';
import 'product_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  StreamSubscription<QuerySnapshot>? _laptopsSubscription;
  StreamSubscription<QuerySnapshot>? _cartSubscription;
  StreamSubscription<QuerySnapshot>? _wishlistSubscription;

  final TextEditingController _searchController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<Map<String, dynamic>> _allProducts = [];
  List<Map<String, dynamic>> _filteredProducts = [];

  // Track item IDs present in User's Cart and Wishlist
  Set<String> _cartProductIds = {};
  Set<String> _wishlistProductIds = {};

  bool _isLoading = true;
  String _selectedBrand = 'All';
  String _searchQuery = '';
  double _maxPriceFilter = 1000000; // PKR max price range (Rs. 1,000,000)

  @override
  void initState() {
    super.initState();
    _fetchLaptopsFromFirestore();
    _listenToUserCartAndWishlist();
  }

  @override
  void dispose() {
    _laptopsSubscription?.cancel();
    _cartSubscription?.cancel();
    _wishlistSubscription?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  // Real-time listener for Cart & Wishlist from Firestore (Subcollection sync)
  void _listenToUserCartAndWishlist() {
    final user = _auth.currentUser;
    if (user == null) return;

    // Listen Cart
    _cartSubscription = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('cart')
        .snapshots()
        .listen((snapshot) {
      if (!mounted) return;
      setState(() {
        _cartProductIds = snapshot.docs.map((doc) => doc.id).toSet();
      });
    });

    // Listen Wishlist
    _wishlistSubscription = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('wishlist')
        .snapshots()
        .listen((snapshot) {
      if (!mounted) return;
      setState(() {
        _wishlistProductIds = snapshot.docs.map((doc) => doc.id).toSet();
      });
    });
  }

  // --- Fetch Approved Laptops from Cloud Firestore ---
  void _fetchLaptopsFromFirestore() {
    _laptopsSubscription = _firestore
        .collection('products')
        .snapshots()
        .listen((snapshot) async {
      if (!mounted) return;

      if (snapshot.docs.isEmpty) {
        await _addDummyLaptopsToFirestore();
        return;
      }

      List<Map<String, dynamic>> loadedLaptops = [];

      for (var doc in snapshot.docs) {
        final data = doc.data();
        data['id'] = doc.id;

        // Ensure title/name & imageUrl/image_url fallbacks
        data['name'] = data['name'] ?? data['title'] ?? 'Laptop Product';
        data['title'] = data['name'];
        data['image_url'] = data['image_url'] ?? data['imageUrl'] ?? '';
        data['imageUrl'] = data['image_url'];

        // Show only APPROVED items or items without status (legacy items)
        final String status = data['status'] ?? 'approved';
        if (status == 'approved') {
          loadedLaptops.add(data);
        }
      }

      setState(() {
        _allProducts = loadedLaptops;
        _isLoading = false;
        _applyFilters();
      });
    }, onError: (error) {
      debugPrint('Error fetching laptops: $error');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    });
  }

  // Initial dummy laptops upload to Firestore
  Future<void> _addDummyLaptopsToFirestore() async {
    List<Map<String, dynamic>> dummyList = [
      {
        'brand': 'Dell',
        'name': 'Dell XPS 15',
        'price': '350000',
        'rating': '4.8',
        'status': 'approved',
        'image_url': 'https://images.unsplash.com/photo-1593642632823-8f785ba67e45?w=500',
        'description': 'Dell XPS 15 with Intel i7 13th Gen, 16GB RAM, 512GB SSD, RTX 4050.'
      },
      {
        'brand': 'Apple',
        'name': 'MacBook Air M2',
        'price': '280000',
        'rating': '4.9',
        'status': 'approved',
        'image_url': 'https://images.unsplash.com/photo-1517336714731-489689fd1ca8?w=500',
        'description': 'Apple MacBook Air with M2 Chip, 8GB Unified Memory, 256GB SSD Storage.'
      },
      {
        'brand': 'HP',
        'name': 'HP Spectre x360',
        'price': '245000',
        'rating': '4.6',
        'status': 'approved',
        'image_url': 'https://images.unsplash.com/photo-1544716278-ca5e3f4abd8c?w=500',
        'description': 'HP Spectre x360 Convertible Laptop, Intel i7, 16GB RAM, Touchscreen.'
      },
      {
        'brand': 'Asus',
        'name': 'Asus ROG Zephyrus G14',
        'price': '320000',
        'rating': '4.7',
        'status': 'approved',
        'image_url': 'https://images.unsplash.com/photo-1588872657578-7efd1f1555ed?w=500',
        'description': 'Asus ROG Gaming Laptop with AMD Ryzen 9, 16GB RAM, RTX 4060.'
      },
      {
        'brand': 'Lenovo',
        'name': 'Lenovo Legion 5',
        'price': '260000',
        'rating': '4.5',
        'status': 'approved',
        'image_url': 'https://images.unsplash.com/photo-1603302576837-37561b2e2302?w=500',
        'description': 'Lenovo Legion 5 Gaming Laptop, AMD Ryzen 7, 16GB RAM, 1TB SSD.'
      },
    ];

    for (var laptop in dummyList) {
      await _firestore.collection('products').add(laptop);
    }
  }

  // --- Dynamic Firestore Add To Cart Logic ---
  Future<void> _handleAddToCart(Map<String, dynamic> product) async {
    final user = _auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login to add items to cart')),
      );
      return;
    }

    final String docId = product['id'] ?? '';
    final String productName = (product['name'] ?? 'Laptop').toString().trim();

    if (_cartProductIds.contains(docId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Yeh item pehle se Cart me add hai! Quantity Cart screen se adjust karein.'),
          backgroundColor: AppColors.goldAmber,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final Map<String, dynamic> cartData = {
      'productId': docId,
      'title': productName,
      'name': productName,
      'price': product['price'],
      'imageUrl': product['image_url'] ?? product['imageUrl'] ?? '',
      'image_url': product['image_url'] ?? product['imageUrl'] ?? '',
      'brand': product['brand'] ?? 'Laptop',
      'quantity': 1,
      'addedAt': FieldValue.serverTimestamp(),
    };

    // Store in Firestore Subcollection `users/{uid}/cart`
    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('cart')
        .doc(docId)
        .set(cartData);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$productName Cart me add ho gaya hai!'),
        backgroundColor: AppColors.neonTeal,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  // --- Toggle Wishlist Firestore Logic ---
  Future<void> _toggleWishlist(Map<String, dynamic> product) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final String docId = product['id'] ?? '';
    final String productName = (product['name'] ?? 'Laptop').toString().trim();
    final bool isWishlisted = _wishlistProductIds.contains(docId);

    final ref = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('wishlist')
        .doc(docId);

    if (isWishlisted) {
      await ref.delete();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$productName Wishlist se remove kar diya gaya'),
          backgroundColor: AppColors.coralRed,
          duration: const Duration(seconds: 1),
        ),
      );
    } else {
      final Map<String, dynamic> wishlistData = {
        'productId': docId,
        'title': productName,
        'name': productName,
        'price': product['price'],
        'imageUrl': product['image_url'] ?? product['imageUrl'] ?? '',
        'image_url': product['image_url'] ?? product['imageUrl'] ?? '',
        'brand': product['brand'] ?? 'Laptop',
        'addedAt': FieldValue.serverTimestamp(),
      };

      await ref.set(wishlistData);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$productName Wishlist me add ho gaya hai!'),
          backgroundColor: AppColors.neonTeal,
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  // --- Dynamic Filtering Logic ---
  void _applyFilters() {
    setState(() {
      _filteredProducts = _allProducts.where((product) {
        final productBrand = (product['brand'] ?? '').toString().trim().toLowerCase();
        final matchBrand = _selectedBrand == 'All' || productBrand == _selectedBrand.trim().toLowerCase();

        final name = (product['name'] ?? '').toString().toLowerCase();
        final matchQuery = _searchQuery.isEmpty ||
            name.contains(_searchQuery.toLowerCase()) ||
            productBrand.contains(_searchQuery.toLowerCase());

        final priceNum = double.tryParse(product['price'].toString()) ?? 0;
        final matchPrice = priceNum <= _maxPriceFilter;

        return matchBrand && matchQuery && matchPrice;
      }).toList();
    });
  }

  // Price Filter Bottom Sheet
  void _showFilterBottomSheet() {
    double tempMaxPrice = _maxPriceFilter;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (modalContext) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: const EdgeInsets.all(25),
          decoration: const BoxDecoration(
            color: AppColors.bgDarkNavy,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Filter by Price (Rs.)',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Max Price', style: TextStyle(color: AppColors.textSecondary)),
                  Text(
                    'Rs. ${tempMaxPrice.toInt()}',
                    style: const TextStyle(
                      color: AppColors.neonTeal,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Slider(
                value: tempMaxPrice,
                min: 50000,
                max: 1000000,
                divisions: 19,
                activeColor: AppColors.primaryAction,
                inactiveColor: AppColors.glassWhite,
                onChanged: (value) {
                  setModalState(() {
                    tempMaxPrice = value;
                  });
                },
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryAction,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    setState(() {
                      _maxPriceFilter = tempMaxPrice;
                      _applyFilters();
                    });
                    Navigator.pop(modalContext);
                  },
                  child: const Text('Apply Filter', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  String _formatPrice(dynamic priceValue) {
    final num price = num.tryParse(priceValue.toString()) ?? 0;
    return price.toInt().toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              // Search Bar & Filter Button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: InputDecoration(
                          hintText: 'Search laptops, brands...',
                          hintStyle: const TextStyle(color: AppColors.textSecondary),
                          prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                            icon: const Icon(Icons.clear, color: AppColors.textSecondary, size: 20),
                            onPressed: () {
                              _searchController.clear();
                              _searchQuery = '';
                              _applyFilters();
                            },
                          )
                              : null,
                          filled: true,
                          fillColor: AppColors.glassWhite,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: AppColors.glassBorder),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: AppColors.glassBorder),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: AppColors.neonTeal),
                          ),
                        ),
                        onChanged: (value) {
                          _searchQuery = value;
                          _applyFilters();
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.glassWhite,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.glassBorder),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.filter_list, color: AppColors.textPrimary),
                        onPressed: _showFilterBottomSheet,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 15),

              // Brand Filter Category Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: ['All', 'Dell', 'Apple', 'HP', 'Asus', 'Lenovo'].map((brand) {
                    final isSelected = _selectedBrand.toLowerCase() == brand.toLowerCase();
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: ActionChip(
                        label: Text(brand),
                        backgroundColor: isSelected ? AppColors.neonTeal : AppColors.bgIndigo,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.black : Colors.white,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                        onPressed: () {
                          setState(() {
                            _selectedBrand = brand;
                            _applyFilters();
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 20),

              // Laptops Grid View
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator(color: AppColors.primaryAction))
                    : _filteredProducts.isEmpty
                    ? const Center(
                  child: Text(
                    'Is brand ya price range mein koi laptop nahi milaa.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
                  ),
                )
                    : GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.58,
                    crossAxisSpacing: 15,
                    mainAxisSpacing: 15,
                  ),
                  itemCount: _filteredProducts.length,
                  itemBuilder: (context, index) {
                    final product = _filteredProducts[index];
                    final String docId = product['id'] ?? '';
                    final String productName = (product['name'] ?? '').toString().trim();

                    final bool isAlreadyInCart = _cartProductIds.contains(docId);
                    final bool isWishlisted = _wishlistProductIds.contains(docId);

                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProductDetailScreen(product: product),
                          ),
                        );
                      },
                      child: GlassCard(
                        padding: const EdgeInsets.all(12),
                        child: Stack(
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Center(
                                    child: (product['image_url'] != null && product['image_url'].toString().isNotEmpty)
                                        ? Image.network(
                                      product['image_url'],
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) =>
                                      const Icon(Icons.laptop, size: 50, color: Colors.white),
                                    )
                                        : const Icon(Icons.laptop, size: 50, color: Colors.white),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  (product['brand'] ?? 'Laptop').toString().toUpperCase(),
                                  style: const TextStyle(
                                    color: AppColors.neonTeal,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  productName.isNotEmpty ? productName : 'Untitled Laptop',
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Rs. ${_formatPrice(product['price'])}',
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 11,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        const Icon(Icons.star, color: AppColors.goldAmber, size: 14),
                                        const SizedBox(width: 2),
                                        Text(
                                          '${product['rating'] ?? '4.5'}',
                                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                                        ),
                                      ],
                                    )
                                  ],
                                ),
                                const SizedBox(height: 8),
                                // --- Add To Cart Action Button ---
                                SizedBox(
                                  width: double.infinity,
                                  height: 32,
                                  child: ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: isAlreadyInCart ? Colors.white10 : AppColors.primaryAction,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                        side: BorderSide(
                                          color: isAlreadyInCart ? AppColors.neonTeal : Colors.transparent,
                                        ),
                                      ),
                                      padding: EdgeInsets.zero,
                                    ),
                                    onPressed: () => _handleAddToCart(product),
                                    icon: Icon(
                                      isAlreadyInCart ? Icons.check_circle : Icons.add_shopping_cart,
                                      size: 16,
                                      color: isAlreadyInCart ? AppColors.neonTeal : Colors.white,
                                    ),
                                    label: Text(
                                      isAlreadyInCart ? 'IN CART' : 'ADD',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: isAlreadyInCart ? AppColors.neonTeal : Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            // Wishlist Favorite Icon Button (Top-Right)
                            Positioned(
                              top: 0,
                              right: 0,
                              child: GestureDetector(
                                onTap: () => _toggleWishlist(product),
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.4),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    isWishlisted ? Icons.favorite : Icons.favorite_border,
                                    color: isWishlisted ? AppColors.coralRed : Colors.white70,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}