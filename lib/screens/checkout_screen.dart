import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';
import '../widgets/glass_button.dart';

class CheckoutScreen extends StatefulWidget {
  final double totalAmount;

  const CheckoutScreen({super.key, required this.totalAmount});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();

  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _walletNumberController = TextEditingController();

  String _selectedCity = 'Karachi';
  String _selectedPaymentMethod = 'COD'; // Default Cash on Delivery
  bool _isSubmitting = false;

  final double _shippingFee = 250.00; // Flat PKR Delivery Fee
  final double _taxRate = 0.05; // 5% GST/Tax

  double get _taxAmount => widget.totalAmount * _taxRate;
  double get _finalTotal => widget.totalAmount + _taxAmount + _shippingFee;

  final List<String> _pakistanCities = [
    'Karachi',
    'Lahore',
    'Islamabad',
    'Rawalpindi',
    'Faisalabad',
    'Multan',
    'Peshawar',
    'Quetta',
    'Sialkot',
    'Hyderabad',
    'Gujranwala',
    'Other'
  ];

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _fullNameController.text = user.displayName ?? '';
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _walletNumberController.dispose();
    super.dispose();
  }

  Future<void> _submitOrder() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not logged in!');
      }

      final firestore = FirebaseFirestore.instance;

      // 1. Fetch active cart items from Firestore
      final cartSnapshot = await firestore
          .collection('users')
          .doc(user.uid)
          .collection('cart')
          .get();

      if (cartSnapshot.docs.isEmpty) {
        if (!mounted) return;
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Aap ka cart khaali hai!'),
            backgroundColor: AppColors.coralRed,
          ),
        );
        return;
      }

      final cartItems = cartSnapshot.docs.map((doc) => doc.data()).toList();

      // 2. Prepare wallet suffix if applicable
      final String walletDetails = (_selectedPaymentMethod == 'JazzCash' || _selectedPaymentMethod == 'EasyPaisa')
          ? ' [Wallet: ${_walletNumberController.text.trim()}]'
          : '';

      // 3. Prepare full address string
      final fullDeliveryAddress =
          '${_fullNameController.text.trim()}, ${_addressController.text.trim()}, $_selectedCity (Phone: ${_phoneController.text.trim()}) [Payment: $_selectedPaymentMethod$walletDetails]';

      // 4. Save Order to Firestore ('orders' collection)
      final orderData = {
        'userId': user.uid,
        'userEmail': user.email ?? 'N/A',
        'customerName': _fullNameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'city': _selectedCity,
        'address': _addressController.text.trim(),
        'fullDeliveryAddress': fullDeliveryAddress,
        'paymentMethod': _selectedPaymentMethod,
        'walletNumber': _walletNumberController.text.trim(),
        'subtotal': widget.totalAmount,
        'shippingFee': _shippingFee,
        'taxAmount': _taxAmount,
        'totalAmount': _finalTotal,
        'items': cartItems,
        'status': 'Pending',
        'createdAt': FieldValue.serverTimestamp(),
      };

      await firestore.collection('orders').add(orderData);

      // 5. Clear User Cart in Firestore
      final batch = firestore.batch();
      for (var doc in cartSnapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      if (mounted) {
        setState(() => _isSubmitting = false);
        _showSuccessDialog();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to place order: $e'),
            backgroundColor: AppColors.coralRed,
          ),
        );
      }
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.bgSlate,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: AppColors.neonTeal, size: 28),
            SizedBox(width: 10),
            Text('Order Confirmed!', style: TextStyle(color: AppColors.neonTeal, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Aapka order successfully register ho chuka hai.',
              style: TextStyle(color: AppColors.textPrimary, fontSize: 14),
            ),
            const SizedBox(height: 12),
            Text(
              'Payment Method: $_selectedPaymentMethod',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 4),
            Text(
              'Total Payable Amount: Rs. ${_finalTotal.toStringAsFixed(0)}',
              style: const TextStyle(color: AppColors.neonTeal, fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 12),
            const Text(
              'Humaray representative aap se order confirm karne ke liye jald rabta karenge.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.neonTeal,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            child: const Text('Back to Home', style: TextStyle(color: AppColors.bgDarkNavy, fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.bgDarkNavy,
        elevation: 0,
        centerTitle: true,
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // SECTION 1: SHIPPING INFORMATION
                const Text('1. Delivery Information', style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 15),
                _buildField(_fullNameController, 'Full Name', Icons.person_outline),
                const SizedBox(height: 12),
                _buildField(_phoneController, 'Mobile Number (e.g. 03001234567)', Icons.phone_android_outlined, isNumber: true),
                const SizedBox(height: 12),
                _buildCityDropdown(),
                const SizedBox(height: 12),
                _buildField(_addressController, 'Complete House/Street Address', Icons.location_on_outlined, maxLines: 2),

                const SizedBox(height: 30),

                // SECTION 2: PAYMENT METHOD
                const Text('2. Payment Method', style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 15),

                _buildPaymentTile('COD', 'Cash on Delivery', 'Pay with cash when your package arrives', Icons.local_shipping_outlined),
                _buildPaymentTile('JazzCash', 'JazzCash Mobile Wallet', 'Pay instantly using JazzCash account', Icons.account_balance_wallet_outlined),
                _buildPaymentTile('EasyPaisa', 'EasyPaisa Mobile Wallet', 'Pay instantly using EasyPaisa account', Icons.mobile_friendly_outlined),
                _buildPaymentTile('Card', 'Debit / Credit Card', 'Visa or MasterCard accepted', Icons.credit_card_outlined),

                // Conditional Wallet Input Field
                if (_selectedPaymentMethod == 'JazzCash' || _selectedPaymentMethod == 'EasyPaisa') ...[
                  const SizedBox(height: 12),
                  _buildField(
                    _walletNumberController,
                    '$_selectedPaymentMethod Account Number (03XX-XXXXXXX)',
                    Icons.account_balance_wallet,
                    isNumber: true,
                  ),
                ],

                const SizedBox(height: 30),

                // SECTION 3: ORDER SUMMARY
                const Text('3. Order Summary', style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 15),
                GlassCard(
                  child: Column(
                    children: [
                      _buildSummaryRow('Subtotal', 'Rs. ${widget.totalAmount.toStringAsFixed(0)}'),
                      _buildSummaryRow('Delivery Charges (Standard)', 'Rs. ${_shippingFee.toStringAsFixed(0)}'),
                      _buildSummaryRow('Estimated Tax / GST (5%)', 'Rs. ${_taxAmount.toStringAsFixed(0)}'),
                      const Divider(color: AppColors.glassBorder, height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total Payable Amount', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 16)),
                          Text('Rs. ${_finalTotal.toStringAsFixed(0)}', style: const TextStyle(color: AppColors.neonTeal, fontWeight: FontWeight.bold, fontSize: 22)),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),

                // SUBMIT BUTTON
                if (_isSubmitting)
                  const Center(child: CircularProgressIndicator(color: AppColors.neonTeal))
                else
                  GradientButton(
                    text: _selectedPaymentMethod == 'COD' ? 'CONFIRM & PLACE ORDER' : 'PAY & PLACE ORDER',
                    onPressed: _submitOrder,
                  ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCityDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.glassBorder, width: 0.8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedCity,
          dropdownColor: AppColors.bgDarkNavy,
          isExpanded: true,
          icon: const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 15),
          items: _pakistanCities.map((String city) {
            return DropdownMenuItem<String>(
              value: city,
              child: Row(
                children: [
                  const Icon(Icons.location_city, color: AppColors.textSecondary, size: 20),
                  const SizedBox(width: 10),
                  Text(city),
                ],
              ),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null) setState(() => _selectedCity = val);
          },
        ),
      ),
    );
  }

  Widget _buildPaymentTile(String value, String title, String subtitle, IconData icon) {
    final isSelected = _selectedPaymentMethod == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedPaymentMethod = value),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.neonTeal.withOpacity(0.15) : Colors.black.withOpacity(0.2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.neonTeal : AppColors.glassBorder,
            width: isSelected ? 1.5 : 0.8,
          ),
        ),
        child: Row(
          children: [
            Radio<String>(
              value: value,
              groupValue: _selectedPaymentMethod,
              activeColor: AppColors.neonTeal,
              onChanged: (val) {
                if (val != null) setState(() => _selectedPaymentMethod = val);
              },
            ),
            Icon(icon, color: isSelected ? AppColors.neonTeal : AppColors.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(color: AppColors.textPrimary, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                  Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(TextEditingController controller, String label, IconData icon, {bool isNumber = false, int maxLines = 1}) {
    return TextFormField(
      controller: controller,
      style: const TextStyle(color: AppColors.textPrimary),
      keyboardType: isNumber ? TextInputType.phone : TextInputType.text,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        prefixIcon: Icon(icon, color: AppColors.textSecondary, size: 20),
        filled: true,
        fillColor: Colors.black.withOpacity(0.2),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.glassBorder, width: 0.8),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.neonTeal, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.coralRed, width: 1),
        ),
      ),
      validator: (val) {
        if (val == null || val.trim().isEmpty) return 'Yeh detail fill karna zaroori hai';
        if (isNumber && val.length < 10) return 'Meharbani karke sahi number darj karein';
        return null;
      },
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          Text(value, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w500, fontSize: 13)),
        ],
      ),
    );
  }
}