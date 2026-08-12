import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class SeedService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static Future<void> populateFreshData() async {
    try {
      debugPrint('Fresh Data Seeding Process Started...');

      // -------------------------------------------------------------
      // 1. CREATE 10 DUMMY SELLERS / USERS
      // -------------------------------------------------------------
      final List<Map<String, dynamic>> users = [
        {
          'uid': 'seller_ali_01',
          'name': 'Ali Tech Store',
          'email': 'ali@gmail.com',
          'role': 'seller',
          'createdAt': FieldValue.serverTimestamp(),
        },
        {
          'uid': 'seller_usman_02',
          'name': 'Usman Electronics',
          'email': 'usman@gmail.com',
          'role': 'seller',
          'createdAt': FieldValue.serverTimestamp(),
        },
        {
          'uid': 'seller_sara_03',
          'name': 'Sara Computers',
          'email': 'sara@gmail.com',
          'role': 'seller',
          'createdAt': FieldValue.serverTimestamp(),
        },
        {
          'uid': 'seller_hamza_04',
          'name': 'Hamza Laptop Hub',
          'email': 'hamza@gmail.com',
          'role': 'seller',
          'createdAt': FieldValue.serverTimestamp(),
        },
        {
          'uid': 'seller_bilal_05',
          'name': 'Bilal Traders',
          'email': 'bilal@gmail.com',
          'role': 'seller',
          'createdAt': FieldValue.serverTimestamp(),
        },
        {
          'uid': 'seller_zain_06',
          'name': 'Zain Digital World',
          'email': 'zain@gmail.com',
          'role': 'seller',
          'createdAt': FieldValue.serverTimestamp(),
        },
        {
          'uid': 'seller_fatima_07',
          'name': 'Fatima Tech Solutions',
          'email': 'fatima@gmail.com',
          'role': 'seller',
          'createdAt': FieldValue.serverTimestamp(),
        },
        {
          'uid': 'seller_omer_08',
          'name': 'Omer Gaming Zone',
          'email': 'omer@gmail.com',
          'role': 'seller',
          'createdAt': FieldValue.serverTimestamp(),
        },
        {
          'uid': 'seller_aisha_09',
          'name': 'Aisha Tech Accessories',
          'email': 'aisha@gmail.com',
          'role': 'seller',
          'createdAt': FieldValue.serverTimestamp(),
        },
        {
          'uid': 'seller_hassan_10',
          'name': 'Hassan Used & Refurbished',
          'email': 'hassan@gmail.com',
          'role': 'seller',
          'createdAt': FieldValue.serverTimestamp(),
        },
      ];

      for (var user in users) {
        await _firestore.collection('users').doc(user['uid']).set(user);
      }

      // -------------------------------------------------------------
      // 2. CREATE LAPTOPS (ADMIN BOX-PACKED + SELLER USED/REFURBISHED)
      // -------------------------------------------------------------
      final List<Map<String, dynamic>> products = [
        // ============================================================
        // 🌟 OFFICIAL ADMIN LAPTOPS (5 Brand New / Box Packed)
        // ============================================================
        {
          'brand': 'Apple',
          'name': 'MacBook Pro 16" M3 Max (Brand New Box Pack)',
          'title': 'MacBook Pro 16" M3 Max',
          'price': 980000,
          'rating': 5.0,
          'status': 'approved',
          'condition': 'Brand New Box Packed',
          'sellerId': 'admin',
          'sellerName': 'Official Store (Admin)',
          'image_url': 'https://images.unsplash.com/photo-1517336714731-489689fd1ca8?w=800',
          'imageUrl': 'https://images.unsplash.com/photo-1517336714731-489689fd1ca8?w=800',
          'description': '100% Original Brand New Box Pack with official 1 Year Apple Care Warranty. Liquid Retina XDR display, 36GB Unified Memory, 1TB SSD. Extreme flagship machine for video editors & heavy software engineers.',
          'review': 'Honest Review: Absolute powerhouse! Battery life easily reaches 18+ hours. Zero fan noise under normal workloads. Only downside is the premium price tag.',
          'processor': 'Apple M3 Max (14-Core CPU, 30-Core GPU)',
          'ram': '36 GB',
          'storage': '1 TB SSD',
          'createdAt': FieldValue.serverTimestamp(),
        },
        {
          'brand': 'Dell',
          'name': 'Dell XPS 16 9640 (Brand New Box Pack)',
          'title': 'Dell XPS 16 9640',
          'price': 720000,
          'rating': 4.8,
          'status': 'approved',
          'condition': 'Brand New Box Packed',
          'sellerId': 'admin',
          'sellerName': 'Official Store (Admin)',
          'image_url': 'https://images.unsplash.com/photo-1593642632823-8f785ba67e45?w=800',
          'imageUrl': 'https://images.unsplash.com/photo-1593642632823-8f785ba67e45?w=800',
          'description': 'Brand new sealed box with Dell Official International Warranty. Intel Core Ultra 7 155H, 32GB LPDDR5X RAM, 1TB NVMe Gen4 SSD, NVIDIA RTX 4060 8GB, 4K OLED Touch Screen.',
          'review': 'Honest Review: The futuristic touch-bar function keys and seamless glass touchpad look stunning. Display colors are ultra-vivid. Keyboard takes 1-2 days to get used to.',
          'processor': 'Intel Core Ultra 7 155H',
          'ram': '32 GB',
          'storage': '1 TB SSD',
          'createdAt': FieldValue.serverTimestamp(),
        },
        {
          'brand': 'Asus',
          'name': 'Asus ROG Zephyrus G16 (2024 Box Pack)',
          'title': 'Asus ROG Zephyrus G16',
          'price': 650000,
          'rating': 4.9,
          'status': 'approved',
          'condition': 'Brand New Box Packed',
          'sellerId': 'admin',
          'sellerName': 'Official Store (Admin)',
          'image_url': 'https://images.unsplash.com/photo-1603302576837-37561b2e2302?w=800',
          'imageUrl': 'https://images.unsplash.com/photo-1603302576837-37561b2e2302?w=800',
          'description': 'Factory Sealed Box Pack. Intel Core Ultra 9 185H, 32GB RAM, 1TB SSD, RTX 4070 8GB Graphics, 2.5K 240Hz OLED Display. Ultra-thin CNC Aluminum chassis.',
          'review': 'Honest Review: The best Windows gaming laptop of the year! Super thin design feels like a Gaming MacBook. Speakers are loud and punchy, though fans get audible in Turbo Mode.',
          'processor': 'Intel Core Ultra 9 185H',
          'ram': '32 GB',
          'storage': '1 TB SSD',
          'createdAt': FieldValue.serverTimestamp(),
        },
        {
          'brand': 'Lenovo',
          'name': 'Lenovo ThinkPad X1 Carbon Gen 12 (Box Pack)',
          'title': 'Lenovo ThinkPad X1 Carbon Gen 12',
          'price': 540000,
          'rating': 4.7,
          'status': 'approved',
          'condition': 'Brand New Box Packed',
          'sellerId': 'admin',
          'sellerName': 'Official Store (Admin)',
          'image_url': 'https://images.unsplash.com/photo-1588872657578-7efd1f1555ed?w=800',
          'imageUrl': 'https://images.unsplash.com/photo-1588872657578-7efd1f1555ed?w=800',
          'description': 'Pin-pack brand new corporate flagship. Intel Core Ultra 7, 32GB RAM, 512GB SSD, 14" OLED 2.8K 120Hz display, Carbon fiber build, military-grade durable.',
          'review': 'Honest Review: The ultimate business & typing laptop. Keyboard feedback is unmatched. Weighs only 1.09kg, making it insanely portable.',
          'processor': 'Intel Core Ultra 7 155U',
          'ram': '32 GB',
          'storage': '512 GB SSD',
          'createdAt': FieldValue.serverTimestamp(),
        },
        {
          'brand': 'HP',
          'name': 'HP Spectre x360 14 (Brand New 2-in-1)',
          'title': 'HP Spectre x360 14',
          'price': 480000,
          'rating': 4.8,
          'status': 'approved',
          'condition': 'Brand New Box Packed',
          'sellerId': 'admin',
          'sellerName': 'Official Store (Admin)',
          'image_url': 'https://images.unsplash.com/photo-1544716278-ca5e3f4abd8c?w=800',
          'imageUrl': 'https://images.unsplash.com/photo-1544716278-ca5e3f4abd8c?w=800',
          'description': 'Brand new factory sealed convertable laptop with HP Rechargeable Tilt Pen included. Intel Core Ultra 7, 16GB RAM, 1TB SSD, 2.8K OLED Touch Display.',
          'review': 'Honest Review: Gorgeous design and flexible 360 hinge for tablet mode. Stylus pen responsiveness is fantastic for graphic artists and note-taking.',
          'processor': 'Intel Core Ultra 7 155H',
          'ram': '16 GB',
          'storage': '1 TB SSD',
          'createdAt': FieldValue.serverTimestamp(),
        },

        // ============================================================
        // 🛍️ USER / SELLER LAPTOPS (Sellers 01 to 10)
        // ============================================================

        // --- Seller 01: Ali Tech Store ---
        {
          'brand': 'HP',
          'name': 'HP Victus 15 (Gaming)',
          'title': 'HP Victus 15',
          'price': 210000,
          'rating': 4.4,
          'status': 'approved',
          'condition': 'Slightly Used (9/10)',
          'sellerId': 'seller_ali_01',
          'sellerName': 'Ali Tech Store',
          'image_url': 'https://images.unsplash.com/photo-1544716278-ca5e3f4abd8c?w=800',
          'imageUrl': 'https://images.unsplash.com/photo-1544716278-ca5e3f4abd8c?w=800',
          'description': 'Core i5 12th Gen, RTX 3050 4GB, 16GB DDR4 RAM, 512GB NVMe SSD. Clean condition with box.',
          'review': 'Honest Review: Good entry-level gaming machine. Plays GTA V and Cyberpunk smoothly at 1080p medium settings. Plastic body feels a bit budget.',
          'processor': 'Core i5 12450H',
          'ram': '16 GB',
          'storage': '512 GB SSD',
          'createdAt': FieldValue.serverTimestamp(),
        },
        {
          'brand': 'Lenovo',
          'name': 'Lenovo IdeaPad Gaming 3',
          'title': 'Lenovo IdeaPad Gaming 3',
          'price': 185000,
          'rating': 4.2,
          'status': 'pending', // Pending Admin review
          'condition': 'Used (8.5/10)',
          'sellerId': 'seller_ali_01',
          'sellerName': 'Ali Tech Store',
          'image_url': 'https://images.unsplash.com/photo-1603302576837-37561b2e2302?w=800',
          'imageUrl': 'https://images.unsplash.com/photo-1603302576837-37561b2e2302?w=800',
          'description': 'Ryzen 5 5600H, GTX 1650 4GB, 8GB RAM, 256GB SSD + 1TB HDD.',
          'review': 'Honest Review: Affordable budget gaming option. Thermals are surprisingly decent, but 8GB RAM should be upgraded to 16GB for heavy gaming.',
          'processor': 'AMD Ryzen 5 5600H',
          'ram': '8 GB',
          'storage': '256GB SSD + 1TB HDD',
          'createdAt': FieldValue.serverTimestamp(),
        },

        // --- Seller 02: Usman Electronics ---
        {
          'brand': 'Asus',
          'name': 'Asus TUF Gaming F15',
          'title': 'Asus TUF Gaming F15',
          'price': 235000,
          'rating': 4.6,
          'status': 'approved',
          'condition': 'Like New (9.5/10)',
          'sellerId': 'seller_usman_02',
          'sellerName': 'Usman Electronics',
          'image_url': 'https://images.unsplash.com/photo-1588872657578-7efd1f1555ed?w=800',
          'imageUrl': 'https://images.unsplash.com/photo-1588872657578-7efd1f1555ed?w=800',
          'description': 'Intel i7 12th Gen, RTX 3060 6GB, 16GB DDR5, 512GB SSD, 144Hz FHD IPS Display.',
          'review': 'Honest Review: Extremely durable military-grade chassis. High refresh rate screen is great for Valorant and CS2.',
          'processor': 'Intel i7 12700H',
          'ram': '16 GB',
          'storage': '512 GB SSD',
          'createdAt': FieldValue.serverTimestamp(),
        },

        // --- Seller 03: Sara Computers ---
        {
          'brand': 'Apple',
          'name': 'MacBook Air M1 (2020)',
          'title': 'MacBook Air M1',
          'price': 175000,
          'rating': 4.9,
          'status': 'approved',
          'condition': 'Used (9/10)',
          'sellerId': 'seller_sara_03',
          'sellerName': 'Sara Computers',
          'image_url': 'https://images.unsplash.com/photo-1517336714731-489689fd1ca8?w=800',
          'imageUrl': 'https://images.unsplash.com/photo-1517336714731-489689fd1ca8?w=800',
          'description': 'Space Gray, 8GB RAM, 256GB SSD. Battery Health 89%. Includes original 30W Apple charger.',
          'review': 'Honest Review: Still the best bang for buck laptop for students and office work. Fanless design means complete silence.',
          'processor': 'Apple M1 Chip',
          'ram': '8 GB',
          'storage': '256 GB SSD',
          'createdAt': FieldValue.serverTimestamp(),
        },

        // --- Seller 04: Hamza Laptop Hub ---
        {
          'brand': 'Dell',
          'name': 'Dell Latitude 5420 (Commercial)',
          'title': 'Dell Latitude 5420',
          'price': 135000,
          'rating': 4.3,
          'status': 'approved',
          'condition': 'Refurbished (A Grade)',
          'sellerId': 'seller_hamza_04',
          'sellerName': 'Hamza Laptop Hub',
          'image_url': 'https://images.unsplash.com/photo-1593642632823-8f785ba67e45?w=800',
          'imageUrl': 'https://images.unsplash.com/photo-1593642632823-8f785ba67e45?w=800',
          'description': 'Core i5 11th Gen vPro, 16GB DDR4, 256GB NVMe SSD, Fingerprint Reader, Backlit Keyboard.',
          'review': 'Honest Review: Excellent office productivity device with plenty of ports (HDMI, Type-C, Ethernet).',
          'processor': 'Intel i5 1145G7',
          'ram': '16 GB',
          'storage': '256 GB SSD',
          'createdAt': FieldValue.serverTimestamp(),
        },

        // --- Seller 05: Bilal Traders ---
        {
          'brand': 'Lenovo',
          'name': 'Lenovo Legion 5 Pro',
          'title': 'Lenovo Legion 5 Pro',
          'price': 310000,
          'rating': 4.8,
          'status': 'approved',
          'condition': 'Like New (9.8/10)',
          'sellerId': 'seller_bilal_05',
          'sellerName': 'Bilal Traders',
          'image_url': 'https://images.unsplash.com/photo-1603302576837-37561b2e2302?w=800',
          'imageUrl': 'https://images.unsplash.com/photo-1603302576837-37561b2e2302?w=800',
          'description': 'Ryzen 7 6800H, RTX 3070 Ti 8GB, 16GB DDR5, 1TB NVMe SSD, 16" QHD+ 165Hz Display.',
          'review': 'Honest Review: Incredible thermal cooling system! The 16:10 QHD screen brightness reaches 500 nits, which looks fantastic.',
          'processor': 'AMD Ryzen 7 6800H',
          'ram': '16 GB',
          'storage': '1 TB SSD',
          'createdAt': FieldValue.serverTimestamp(),
        },

        // --- Seller 06: Zain Digital World ---
        {
          'brand': 'Acer',
          'name': 'Acer Nitro 5 (Gaming)',
          'title': 'Acer Nitro 5',
          'price': 190000,
          'rating': 4.1,
          'status': 'pending', // Pending Admin Review
          'condition': 'Used (8/10)',
          'sellerId': 'seller_zain_06',
          'sellerName': 'Zain Digital World',
          'image_url': 'https://images.unsplash.com/photo-1544716278-ca5e3f4abd8c?w=800',
          'imageUrl': 'https://images.unsplash.com/photo-1544716278-ca5e3f4abd8c?w=800',
          'description': 'Core i5 11th Gen, RTX 3050, 16GB RAM, 512GB SSD, Red Backlit Keyboard.',
          'review': 'Honest Review: Heavy chassis and fans get loud under gaming loads, but gaming performance per Rupee spent is decent.',
          'processor': 'Intel i5 11400H',
          'ram': '16 GB',
          'storage': '512 GB SSD',
          'createdAt': FieldValue.serverTimestamp(),
        },

        // --- Seller 07: Fatima Tech Solutions ---
        {
          'brand': 'MSI',
          'name': 'MSI Modern 14 (Ultrabook)',
          'title': 'MSI Modern 14',
          'price': 125000,
          'rating': 4.3,
          'status': 'approved',
          'condition': 'Slightly Used (9/10)',
          'sellerId': 'seller_fatima_07',
          'sellerName': 'Fatima Tech Solutions',
          'image_url': 'https://images.unsplash.com/photo-1588872657578-7efd1f1555ed?w=800',
          'imageUrl': 'https://images.unsplash.com/photo-1588872657578-7efd1f1555ed?w=800',
          'description': 'Core i3 11th Gen, 8GB RAM, 256GB SSD, Ultra-light 1.3kg sleek aluminum body.',
          'review': 'Honest Review: Great for daily university assignments, web browsing, and Zoom calls. Not meant for gaming.',
          'processor': 'Intel i3 1115G4',
          'ram': '8 GB',
          'storage': '256 GB SSD',
          'createdAt': FieldValue.serverTimestamp(),
        },

        // --- Seller 08: Omer Gaming Zone ---
        {
          'brand': 'Asus',
          'name': 'Asus ROG Strix G15',
          'title': 'Asus ROG Strix G15',
          'price': 295000,
          'rating': 4.7,
          'status': 'approved',
          'condition': 'Like New (9.5/10)',
          'sellerId': 'seller_omer_08',
          'sellerName': 'Omer Gaming Zone',
          'image_url': 'https://images.unsplash.com/photo-1603302576837-37561b2e2302?w=800',
          'imageUrl': 'https://images.unsplash.com/photo-1603302576837-37561b2e2302?w=800',
          'description': 'Ryzen 7 6800H, RTX 3060 6GB, 16GB DDR5 RAM, 1TB SSD, RGB Underglow Lighting.',
          'review': 'Honest Review: Eye-catching RGB aesthetic for gamer setups! Outstanding audio output and gaming performance.',
          'processor': 'AMD Ryzen 7 6800H',
          'ram': '16 GB',
          'storage': '1 TB SSD',
          'createdAt': FieldValue.serverTimestamp(),
        },

        // --- Seller 09: Aisha Tech Accessories ---
        {
          'brand': 'Microsoft',
          'name': 'Surface Laptop 4',
          'title': 'Surface Laptop 4',
          'price': 165000,
          'rating': 4.5,
          'status': 'approved',
          'condition': 'Used (9/10)',
          'sellerId': 'seller_aisha_09',
          'sellerName': 'Aisha Tech Accessories',
          'image_url': 'https://images.unsplash.com/photo-1593642632823-8f785ba67e45?w=800',
          'imageUrl': 'https://images.unsplash.com/photo-1593642632823-8f785ba67e45?w=800',
          'description': 'AMD Ryzen 5 Surface Edition, 8GB RAM, 256GB SSD, 13.5" PixelSense Touch Display.',
          'review': 'Honest Review: Premium Alcantara fabric keyboard deck. Super crisp 3:2 aspect ratio display ideal for reading code/documents.',
          'processor': 'Ryzen 5 Surface Edition',
          'ram': '8 GB',
          'storage': '256 GB SSD',
          'createdAt': FieldValue.serverTimestamp(),
        },

        // --- Seller 10: Hassan Used & Refurbished ---
        {
          'brand': 'HP',
          'name': 'HP EliteBook 840 G8',
          'title': 'HP EliteBook 840 G8',
          'price': 140000,
          'rating': 4.4,
          'status': 'pending', // Pending Admin Review
          'condition': 'Refurbished (A Grade)',
          'sellerId': 'seller_hassan_10',
          'sellerName': 'Hassan Used & Refurbished',
          'image_url': 'https://images.unsplash.com/photo-1544716278-ca5e3f4abd8c?w=800',
          'imageUrl': 'https://images.unsplash.com/photo-1544716278-ca5e3f4abd8c?w=800',
          'description': 'Core i5 11th Gen, 16GB RAM, 512GB SSD, Aluminum body, HP SureView privacy screen.',
          'review': 'Honest Review: Reliable everyday enterprise laptop. Good battery life and clean minimalist metallic looks.',
          'processor': 'Intel i5 1135G7',
          'ram': '16 GB',
          'storage': '512 GB SSD',
          'createdAt': FieldValue.serverTimestamp(),
        },
      ];

      for (var product in products) {
        await _firestore.collection('products').add(product);
      }

      debugPrint('Fresh Data Seeding Completed Successfully!');
    } catch (e) {
      debugPrint('Error during seeding: $e');
    }
  }
}