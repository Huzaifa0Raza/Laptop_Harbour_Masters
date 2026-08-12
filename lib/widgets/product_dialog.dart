import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../services/database_helper.dart';

class ProductDialog extends StatefulWidget {
  final Map<String, dynamic>? product;
  final VoidCallback onSuccess;

  const ProductDialog({
    Key? key,
    this.product,
    required this.onSuccess,
  }) : super(key: key);

  @override
  _ProductDialogState createState() => _ProductDialogState();
}

class _ProductDialogState extends State<ProductDialog> {
  late final TextEditingController nameController;
  late final TextEditingController brandController;
  late final TextEditingController descController;
  late final TextEditingController priceController;
  late final TextEditingController imgController;
  late final TextEditingController procController;
  late final TextEditingController ramController;
  late final TextEditingController storageController;
  late final TextEditingController dispController;
  late final TextEditingController stockController;

  bool get isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    nameController = TextEditingController(text: p?['name'] ?? '');
    brandController = TextEditingController(text: p?['brand'] ?? '');
    descController = TextEditingController(text: p?['description'] ?? '');
    priceController = TextEditingController(text: p?['price']?.toString() ?? '');
    imgController = TextEditingController(text: p?['image_url'] ?? '');
    procController = TextEditingController(text: p?['processor'] ?? '');
    ramController = TextEditingController(text: p?['ram'] ?? '');
    storageController = TextEditingController(text: p?['storage'] ?? '');
    dispController = TextEditingController(text: p?['display'] ?? '');
    stockController = TextEditingController(text: p?['stock']?.toString() ?? '');
  }

  @override
  void dispose() {
    nameController.dispose();
    brandController.dispose();
    descController.dispose();
    priceController.dispose();
    imgController.dispose();
    procController.dispose();
    ramController.dispose();
    storageController.dispose();
    dispController.dispose();
    stockController.dispose();
    super.dispose();
  }

  Future<void> _saveProduct() async {
    if (nameController.text.isEmpty || priceController.text.isEmpty) return;

    final data = {
      'name': nameController.text,
      'brand': brandController.text,
      'description': descController.text,
      'price': double.tryParse(priceController.text) ?? 0.0,
      'image_url': imgController.text.isNotEmpty
          ? imgController.text
          : (isEdit ? widget.product!['image_url'] : 'https://images.unsplash.com/photo-1496181133206-80ce9b88a853?w=800&q=80'),
      'processor': procController.text,
      'ram': ramController.text,
      'storage': storageController.text,
      'display': dispController.text,
      'rating': isEdit ? (widget.product!['rating'] ?? 5.0) : 5.0,
      'stock': int.tryParse(stockController.text) ?? 10,
    };

    if (isEdit) {
      await DatabaseHelper.instance.updateProduct(widget.product!['id'], data);
    } else {
      await DatabaseHelper.instance.addProduct(data);
    }

    if (mounted) {
      Navigator.pop(context);
      widget.onSuccess();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isEdit ? 'Product updated successfully!' : 'Product added successfully!'),
          backgroundColor: AppColors.neonTeal,
        ),
      );
    }
  }

  Widget _buildField(TextEditingController controller, String label, {bool isNumber = false, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        style: const TextStyle(color: Colors.white),
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: AppColors.textSecondary),
          enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.glassBorder)),
          focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.neonTeal)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.bgSlate,
      title: Text(isEdit ? 'Edit Laptop' : 'Add New Laptop', style: const TextStyle(color: AppColors.neonTeal)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildField(nameController, 'Laptop Name'),
            _buildField(brandController, 'Brand'),
            _buildField(descController, 'Description', maxLines: 3),
            _buildField(priceController, 'Price', isNumber: true),
            _buildField(imgController, 'Image URL'),
            _buildField(procController, 'Processor'),
            _buildField(ramController, 'RAM'),
            _buildField(storageController, 'Storage'),
            _buildField(dispController, 'Display'),
            _buildField(stockController, 'Stock Quantity', isNumber: true),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonTeal),
          onPressed: _saveProduct,
          child: Text(
            isEdit ? 'UPDATE' : 'SAVE',
            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
          ),
        )
      ],
    );
  }
}