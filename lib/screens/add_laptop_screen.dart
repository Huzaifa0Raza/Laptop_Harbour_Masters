import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';
import '../widgets/glass_button.dart';

class AddLaptopScreen extends StatefulWidget {
  const AddLaptopScreen({super.key});

  @override
  State<AddLaptopScreen> createState() => _AddLaptopScreenState();
}

class _AddLaptopScreenState extends State<AddLaptopScreen> {
  final _formKey = GlobalKey<FormState>();

  // Text Controllers
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _processorController = TextEditingController();
  final _ramController = TextEditingController();
  final _storageController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _imageUrlController = TextEditingController();

  // Dropdown Lists
  final List<String> _brands = ['Dell', 'Apple', 'HP', 'Asus', 'Lenovo', 'Acer', 'MSI', 'Other'];
  String _selectedBrand = 'Dell';

  final List<String> _conditions = ['New', 'Refurbished', 'Used - Like New', 'Used - Good'];
  String _selectedCondition = 'New';

  bool _isLoading = false;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  void _submitLaptop() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('User not logged in!');
      }

      String userRole = 'user';
      try {
        final userDoc = await _firestore.collection('users').doc(currentUser.uid).get();
        if (userDoc.exists && userDoc.data() != null) {
          userRole = userDoc.data()!['role'] ?? 'user';
        }
      } catch (_) {}

      final bool isAdmin = userRole == 'admin';
      final String initialStatus = isAdmin ? 'approved' : 'pending';
      final String finalImageUrl = _imageUrlController.text.trim().isEmpty
          ? 'https://images.unsplash.com/photo-1588872657578-7efd1f1555ed?w=500'
          : _imageUrlController.text.trim();

      final laptopData = {
        'name': _nameController.text.trim(),
        'title': _nameController.text.trim(),
        'brand': _selectedBrand,
        'condition': _selectedCondition,
        'price': double.tryParse(_priceController.text.trim()) ?? 0.0,
        'processor': _processorController.text.trim(),
        'ram': _ramController.text.trim(),
        'storage': _storageController.text.trim(),
        'description': _descriptionController.text.trim(),
        'image_url': finalImageUrl,
        'imageUrl': finalImageUrl,
        'rating': 5.0,
        'sellerId': currentUser.uid,
        'sellerEmail': currentUser.email ?? 'N/A',
        'sellerType': isAdmin ? 'admin' : 'user',
        'status': initialStatus, // 'pending' for normal user
        'is_approved': isAdmin ? 1 : 0,
        'isApproved': isAdmin,
        'createdAt': FieldValue.serverTimestamp(),
      };

      // Batch Write to sync both 'laptops' and 'products' collections
      final WriteBatch batch = _firestore.batch();

      final laptopsDocRef = _firestore.collection('laptops').doc();
      final productsDocRef = _firestore.collection('products').doc(laptopsDocRef.id);

      batch.set(laptopsDocRef, laptopData);
      batch.set(productsDocRef, laptopData);

      await batch.commit();

      if (mounted) {
        final successMsg = isAdmin
            ? 'Laptop published to store successfully!'
            : 'Laptop submitted successfully! Pending admin approval.';

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(successMsg),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );

        _nameController.clear();
        _priceController.clear();
        _processorController.clear();
        _ramController.clear();
        _storageController.clear();
        _descriptionController.clear();
        _imageUrlController.clear();

        setState(() {
          _selectedBrand = 'Dell';
          _selectedCondition = 'New';
        });

        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to add laptop: $e'),
            backgroundColor: AppColors.coralRed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('List Laptop', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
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
            colors: [
              AppColors.bgDarkNavy,
              AppColors.bgIndigo,
              AppColors.bgSlate,
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: GlassCard(
              padding: const EdgeInsets.all(20.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Post Laptop Details',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    const Text('Enter specifications to list laptop on store', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                    const SizedBox(height: 20),

                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Brand', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                              const SizedBox(height: 4),
                              DropdownButtonFormField<String>(
                                value: _selectedBrand,
                                dropdownColor: AppColors.bgDarkNavy,
                                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                                decoration: _buildInputDecoration('', Icons.laptop_outlined),
                                items: _brands.map((brand) => DropdownMenuItem(value: brand, child: Text(brand))).toList(),
                                onChanged: (val) {
                                  if (val != null) setState(() => _selectedBrand = val);
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Condition', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                              const SizedBox(height: 4),
                              DropdownButtonFormField<String>(
                                value: _selectedCondition,
                                dropdownColor: AppColors.bgDarkNavy,
                                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                                decoration: _buildInputDecoration('', Icons.verified_outlined),
                                items: _conditions.map((cond) => DropdownMenuItem(value: cond, child: Text(cond, overflow: TextOverflow.ellipsis))).toList(),
                                onChanged: (val) {
                                  if (val != null) setState(() => _selectedCondition = val);
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _nameController,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: _buildInputDecoration('Laptop Model / Title', Icons.title),
                      validator: (val) => val == null || val.trim().isEmpty ? 'Enter laptop model name' : null,
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _priceController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: _buildInputDecoration('Price in Rs. (PKR)', Icons.attach_money),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) return 'Enter price';
                        if (double.tryParse(val) == null) return 'Enter valid number';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _processorController,
                            style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                            decoration: _buildInputDecoration('Processor (e.g. i7 12th)', Icons.memory),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: _ramController,
                            style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                            decoration: _buildInputDecoration('RAM (e.g. 16GB)', Icons.developer_board),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _storageController,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: _buildInputDecoration('Storage (e.g. 512GB SSD)', Icons.sd_storage),
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _imageUrlController,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: _buildInputDecoration('Image URL (Optional)', Icons.image_outlined),
                      onChanged: (val) => setState(() {}),
                    ),
                    const SizedBox(height: 12),

                    if (_imageUrlController.text.trim().isNotEmpty) ...[
                      Center(
                        child: Container(
                          height: 110,
                          width: 140,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.neonTeal),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(
                              _imageUrlController.text.trim(),
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => const Center(
                                child: Text('Invalid URL', style: TextStyle(color: Colors.red, fontSize: 11)),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 3,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: _buildInputDecoration('Description & Extras', Icons.description_outlined),
                      validator: (val) => val == null || val.trim().isEmpty ? 'Add laptop description' : null,
                    ),
                    const SizedBox(height: 24),

                    GradientButton(
                      text: 'SUBMIT LAPTOP',
                      isLoading: _isLoading,
                      onPressed: _submitLaptop,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _buildInputDecoration(String labelText, IconData icon) {
    return InputDecoration(
      labelText: labelText.isNotEmpty ? labelText : null,
      labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
      prefixIcon: Icon(icon, color: AppColors.neonTeal, size: 20),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.glassBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.neonTeal),
      ),
      filled: true,
      fillColor: Colors.black.withOpacity(0.25),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _processorController.dispose();
    _ramController.dispose();
    _storageController.dispose();
    _descriptionController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }
}