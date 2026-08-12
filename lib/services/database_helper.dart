import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DatabaseHelper._init() {
    // App start hone par initial mock data check aur seed karega
    seedInitialData();
  }

  // ================= SEEDING DATA =================
  Future<void> seedInitialData() async {
    try {
      final usersSnapshot = await _db.collection('users').limit(1).get();
      if (usersSnapshot.docs.isEmpty) {
        // Seed Admin User
        await _db.collection('users').add({
          'email': 'admin@laptop.com',
          'password': 'admin123',
          'role': 'admin'
        });
      }

      final productsSnapshot = await _db.collection('products').limit(1).get();
      if (productsSnapshot.docs.isEmpty) {
        // Seed Mock Products
        await _db.collection('products').add({
          'name': 'NeonBook Pro',
          'brand': 'CyberTech',
          'description': 'Futuristic ultrabook with incredible performance and sleek glass design.',
          'price': 1499.99,
          'image_url': 'https://images.unsplash.com/photo-1496181133206-80ce9b88a853?w=800&q=80',
          'imageUrl': 'https://images.unsplash.com/photo-1496181133206-80ce9b88a853?w=800&q=80',
          'processor': 'Intel Core i9',
          'ram': '32GB DDR5',
          'storage': '1TB NVMe SSD',
          'display': '16" OLED 4K',
          'rating': 4.8,
          'stock': 50,
          'status': 'approved',
          'is_approved': 1,
        });

        await _db.collection('products').add({
          'name': 'Quantum Blade 15',
          'brand': 'Nexa',
          'description': 'High-end gaming laptop for the hardcore gamer. Crystal clear display.',
          'price': 1899.99,
          'image_url': 'https://images.unsplash.com/photo-1593642632823-8f785ba67e45?w=800&q=80',
          'imageUrl': 'https://images.unsplash.com/photo-1593642632823-8f785ba67e45?w=800&q=80',
          'processor': 'AMD Ryzen 9',
          'ram': '32GB DDR5',
          'storage': '2TB NVMe SSD',
          'display': '15.6" 240Hz',
          'rating': 4.9,
          'stock': 30,
          'status': 'approved',
          'is_approved': 1,
        });
      }
    } catch (e) {
      debugPrint('Error seeding initial Firestore data: $e');
    }
  }

  // ================= AUTH METHODS =================
  Future<Map<String, dynamic>?> loginUser(String email, String password) async {
    try {
      final query = await _db
          .collection('users')
          .where('email', isEqualTo: email)
          .where('password', isEqualTo: password)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        final doc = query.docs.first;
        final data = Map<String, dynamic>.from(doc.data());
        data['id'] = doc.id;
        return data;
      }
    } catch (e) {
      debugPrint('Login Error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> registerUser(String email, String password) async {
    try {
      final existing = await _db.collection('users').where('email', isEqualTo: email).get();
      if (existing.docs.isNotEmpty) {
        return null; // User already exists
      }

      final docRef = await _db.collection('users').add({
        'email': email,
        'password': password,
        'role': 'user',
      });

      return {
        'id': docRef.id,
        'email': email,
        'role': 'user',
      };
    } catch (e) {
      debugPrint('Register Error: $e');
      return null;
    }
  }

  Future<void> updateUser(dynamic id, Map<String, dynamic> data) async {
    await _db.collection('users').doc(id.toString()).update(data);
  }

  // ================= PRODUCT METHODS =================
  Future<List<Map<String, dynamic>>> getProducts({
    String? query,
    String? category,
    String? brand,
    double? maxPrice,
    bool onlyApproved = true,
  }) async {
    try {
      Query firestoreQuery = _db.collection('products');

      if (brand != null && brand != 'All' && brand.isNotEmpty) {
        firestoreQuery = firestoreQuery.where('brand', isEqualTo: brand);
      }

      final snapshot = await firestoreQuery.get();
      List<Map<String, dynamic>> products = snapshot.docs.map((doc) {
        final data = Map<String, dynamic>.from(doc.data() as Map);
        data['id'] = doc.id;

        // Image URL compatibility
        data['image_url'] = data['image_url'] ?? data['imageUrl'] ?? '';
        data['imageUrl'] = data['image_url'];

        return data;
      }).toList();

      // Show approved products on home/user side by default
      if (onlyApproved) {
        products = products.where((product) {
          final status = (product['status'] ?? 'approved').toString().toLowerCase();
          final isApproved = product['is_approved'];
          return status == 'approved' || isApproved == 1 || isApproved == true;
        }).toList();
      }

      // Client-side Price Filtering
      if (maxPrice != null) {
        products = products.where((product) {
          final price = double.tryParse(product['price'].toString()) ?? 0.0;
          return price <= maxPrice;
        }).toList();
      }

      // Search Query Filtering
      if (query != null && query.isNotEmpty) {
        final q = query.toLowerCase();
        products = products.where((product) {
          final name = (product['name'] ?? '').toString().toLowerCase();
          final b = (product['brand'] ?? '').toString().toLowerCase();
          return name.contains(q) || b.contains(q);
        }).toList();
      }

      return products;
    } catch (e) {
      debugPrint('Get Products Error: $e');
      return [];
    }
  }

  Future<void> addProduct(Map<String, dynamic> product) async {
    try {
      final Map<String, dynamic> data = Map<String, dynamic>.from(product);

      // Harmonize Image URLs
      final String img = (data['image_url'] ?? data['imageUrl'] ?? '').toString();
      data['image_url'] = img;
      data['imageUrl'] = img;

      // Price Parse
      data['price'] = double.tryParse(data['price']?.toString() ?? '0') ?? 0.0;

      // Status Default
      data['status'] = data['status'] ?? 'approved';
      data['is_approved'] = (data['status'] == 'approved') ? 1 : 0;
      data['createdAt'] = DateTime.now().toIso8601String();

      await _db.collection('products').add(data);
    } catch (e) {
      debugPrint('Add Product Error: $e');
      rethrow;
    }
  }

  // Alias for compatibility with old code calls
  Future<void> insertLaptop(Map<String, dynamic> laptop) async {
    await addProduct(laptop);
  }

  Future<List<Map<String, dynamic>>> getLaptops() async {
    return await getProducts(onlyApproved: true);
  }

  Future<void> updateProduct(dynamic id, Map<String, dynamic> product) async {
    try {
      final Map<String, dynamic> data = Map<String, dynamic>.from(product);

      if (data.containsKey('image_url') || data.containsKey('imageUrl')) {
        final String img = (data['image_url'] ?? data['imageUrl'] ?? '').toString();
        data['image_url'] = img;
        data['imageUrl'] = img;
      }

      if (data.containsKey('status')) {
        data['is_approved'] = (data['status'] == 'approved') ? 1 : 0;
      }

      await _db.collection('products').doc(id.toString()).update(data);
    } catch (e) {
      debugPrint('Update Product Error: $e');
    }
  }

  Future<void> updateLaptop(dynamic id, Map<String, dynamic> laptop) async {
    await updateProduct(id, laptop);
  }

  Future<void> deleteProduct(dynamic id) async {
    await _db.collection('products').doc(id.toString()).delete();
  }

  Future<void> deleteLaptop(dynamic id) async {
    await deleteProduct(id);
  }

  // ================= CART METHODS =================
  Future<void> addToCart(dynamic itemOrId, [int quantity = 1]) async {
    try {
      if (itemOrId is Map<String, dynamic>) {
        final String name = (itemOrId['name'] ?? '').toString();
        final double price = double.tryParse(itemOrId['price'].toString()) ?? 0.0;
        final String imageUrl = (itemOrId['image_url'] ?? itemOrId['imageUrl'] ?? '').toString();
        final int qty = (itemOrId['quantity'] as int?) ?? quantity;
        final String pId = (itemOrId['productId'] ?? itemOrId['id'] ?? name).toString();

        final existing = await _db
            .collection('cart_items')
            .where('name', isEqualTo: name)
            .get();

        if (existing.docs.isNotEmpty) {
          final doc = existing.docs.first;
          final currentQty = (doc.data()['quantity'] as int? ?? 0);
          await _db.collection('cart_items').doc(doc.id).update({
            'quantity': currentQty + qty,
          });
        } else {
          await _db.collection('cart_items').add({
            'productId': pId,
            'name': name,
            'price': price,
            'image_url': imageUrl,
            'imageUrl': imageUrl,
            'quantity': qty,
          });
        }
      } else {
        final String productId = itemOrId.toString();
        final existing = await _db
            .collection('cart_items')
            .where('productId', isEqualTo: productId)
            .get();

        if (existing.docs.isNotEmpty) {
          final doc = existing.docs.first;
          final currentQty = (doc.data()['quantity'] as int? ?? 0);
          await _db.collection('cart_items').doc(doc.id).update({
            'quantity': currentQty + quantity,
          });
        } else {
          final productDoc = await _db.collection('products').doc(productId).get();
          final productData = productDoc.data() ?? {};
          final imgUrl = productData['image_url'] ?? productData['imageUrl'] ?? '';

          await _db.collection('cart_items').add({
            'productId': productId,
            'name': productData['name'] ?? 'Laptop Item',
            'price': double.tryParse(productData['price'].toString()) ?? 0.0,
            'image_url': imgUrl,
            'imageUrl': imgUrl,
            'quantity': quantity,
          });
        }
      }
    } catch (e) {
      debugPrint('Add to Cart Error: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getCartItems() async {
    try {
      final cartSnapshot = await _db.collection('cart_items').get();
      List<Map<String, dynamic>> cartItems = [];

      for (var doc in cartSnapshot.docs) {
        final data = doc.data();
        final String docId = doc.id;
        final String pId = (data['productId'] ?? '').toString();
        final imgUrl = data['image_url'] ?? data['imageUrl'] ?? '';

        if (data.containsKey('name') && data['name'].toString().isNotEmpty) {
          cartItems.add({
            'id': docId,
            'productId': pId,
            'quantity': data['quantity'] ?? 1,
            'name': data['name'] ?? '',
            'price': double.tryParse(data['price'].toString()) ?? 0.0,
            'image_url': imgUrl,
            'imageUrl': imgUrl,
          });
        } else if (pId.isNotEmpty) {
          final productDoc = await _db.collection('products').doc(pId).get();
          if (productDoc.exists) {
            final productData = productDoc.data()!;
            final pImg = productData['image_url'] ?? productData['imageUrl'] ?? '';
            cartItems.add({
              'id': docId,
              'productId': pId,
              'quantity': data['quantity'] ?? 1,
              'name': productData['name'] ?? '',
              'price': double.tryParse(productData['price'].toString()) ?? 0.0,
              'image_url': pImg,
              'imageUrl': pImg,
            });
          }
        }
      }

      return cartItems;
    } catch (e) {
      debugPrint('Get Cart Items Error: $e');
      return [];
    }
  }

  Future<void> removeFromCart(dynamic id) async {
    await _db.collection('cart_items').doc(id.toString()).delete();
  }

  Future<void> deleteCartItem(dynamic id) async {
    await removeFromCart(id);
  }

  Future<void> updateCartQuantity(dynamic id, int quantity) async {
    await _db.collection('cart_items').doc(id.toString()).update({'quantity': quantity});
  }

  Future<void> updateQuantity(dynamic id, int quantity) async {
    await updateCartQuantity(id, quantity);
  }

  Future<void> clearCart() async {
    try {
      final snapshot = await _db.collection('cart_items').get();
      if (snapshot.docs.isEmpty) return;

      final batch = _db.batch();
      for (var doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    } catch (e) {
      debugPrint('Clear Cart Error: $e');
    }
  }

  // ================= WISHLIST METHODS =================
  Future<void> toggleWishlist(dynamic productId, String userId) async {
    final pId = productId.toString();
    final exists = await _db
        .collection('wishlist')
        .where('productId', isEqualTo: pId)
        .where('userId', isEqualTo: userId)
        .get();

    if (exists.docs.isNotEmpty) {
      for (var doc in exists.docs) {
        await doc.reference.delete();
      }
    } else {
      await _db.collection('wishlist').add({
        'productId': pId,
        'userId': userId,
      });
    }
  }

  Future<bool> isWishlisted(dynamic productId, String userId) async {
    final exists = await _db
        .collection('wishlist')
        .where('productId', isEqualTo: productId.toString())
        .where('userId', isEqualTo: userId)
        .get();

    return exists.docs.isNotEmpty;
  }

  // ================= REVIEWS METHODS =================
  Future<List<Map<String, dynamic>>> getReviews(dynamic productId) async {
    final snapshot = await _db
        .collection('reviews')
        .where('productId', isEqualTo: productId.toString())
        .get();

    return snapshot.docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      data['id'] = doc.id;
      return data;
    }).toList();
  }

  Future<void> addReview(dynamic productId, String userId, double rating, String comment) async {
    await _db.collection('reviews').add({
      'productId': productId.toString(),
      'userId': userId,
      'rating': rating,
      'comment': comment,
      'date': DateTime.now().toIso8601String(),
    });
  }

  // ================= ORDER METHODS =================
  Future<void> createOrder(String userId, double total, String address, [List<Map<String, dynamic>>? items]) async {
    await _db.collection('orders').add({
      'userId': userId,
      'total': total,
      'status': 'Processing',
      'date': DateTime.now().toIso8601String(),
      'shippingAddress': address,
      'items': items ?? [],
    });
  }

  Future<List<Map<String, dynamic>>> getUserOrders(String userId) async {
    try {
      Query query = _db.collection('orders');

      if (userId.isNotEmpty) {
        query = query.where('userId', isEqualTo: userId);
      }

      final snapshot = await query.get();
      final orders = snapshot.docs.map((doc) {
        final data = Map<String, dynamic>.from(doc.data() as Map);
        data['id'] = doc.id;
        return data;
      }).toList();

      orders.sort((a, b) {
        final dateA = DateTime.tryParse(a['date'] ?? '') ?? DateTime(1970);
        final dateB = DateTime.tryParse(b['date'] ?? '') ?? DateTime(1970);
        return dateB.compareTo(dateA);
      });

      return orders;
    } catch (e) {
      debugPrint('Get User Orders Error: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getAllOrders() async {
    final snapshot = await _db.collection('orders').get();
    final orders = snapshot.docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      data['id'] = doc.id;
      return data;
    }).toList();

    orders.sort((a, b) {
      final dateA = DateTime.tryParse(a['date'] ?? '') ?? DateTime(1970);
      final dateB = DateTime.tryParse(b['date'] ?? '') ?? DateTime(1970);
      return dateB.compareTo(dateA);
    });

    return orders;
  }

  Future<void> updateOrderStatus(dynamic orderId, String status) async {
    await _db.collection('orders').doc(orderId.toString()).update({'status': status});
  }
}