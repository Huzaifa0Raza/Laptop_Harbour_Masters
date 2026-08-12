import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // Laptop Status Update (Approve or Reject) in BOTH collections
  Future<void> _updateLaptopStatus(String docId, String newStatus) async {
    try {
      final batch = FirebaseFirestore.instance.batch();

      final laptopRef = FirebaseFirestore.instance.collection('laptops').doc(docId);
      final productRef = FirebaseFirestore.instance.collection('products').doc(docId);

      final updateData = {
        'status': newStatus,
        'is_approved': newStatus == 'approved' ? 1 : 0,
        'isApproved': newStatus == 'approved',
      };

      batch.update(laptopRef, updateData);
      batch.update(productRef, updateData);

      await batch.commit();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Laptop status updated to $newStatus'),
          backgroundColor: newStatus == 'approved' ? Colors.green : AppColors.coralRed,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating status: $e'), backgroundColor: AppColors.coralRed),
      );
    }
  }

  // Delete Laptop Listing from BOTH collections
  Future<void> _deleteLaptop(String docId) async {
    try {
      final batch = FirebaseFirestore.instance.batch();

      final laptopRef = FirebaseFirestore.instance.collection('laptops').doc(docId);
      final productRef = FirebaseFirestore.instance.collection('products').doc(docId);

      batch.delete(laptopRef);
      batch.delete(productRef);

      await batch.commit();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Laptop listing deleted'), backgroundColor: AppColors.coralRed),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error deleting listing: $e'), backgroundColor: AppColors.coralRed),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.bgDarkNavy,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.neonTeal,
          labelColor: AppColors.neonTeal,
          unselectedLabelColor: AppColors.textSecondary,
          tabs: const [
            Tab(icon: Icon(Icons.pending_actions), text: "Pending Approvals"),
            Tab(icon: Icon(Icons.laptop), text: "All Laptops"),
          ],
        ),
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
        child: SafeArea(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildLaptopList(statusFilter: 'pending'),
              _buildLaptopList(statusFilter: null), // All laptops
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLaptopList({String? statusFilter}) {
    Query query = FirebaseFirestore.instance.collection('laptops');

    if (statusFilter != null) {
      query = query.where('status', isEqualTo: statusFilter);
    }

    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: AppColors.neonTeal));
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Error loading items: ${snapshot.error}',
              style: const TextStyle(color: AppColors.coralRed),
            ),
          );
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return Center(
            child: Text(
              statusFilter == 'pending' ? 'No pending approvals!' : 'No laptops available.',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 16),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data() as Map<String, dynamic>;

            final String title = data['title'] ?? data['name'] ?? 'Untitled Laptop';
            final String price = data['price']?.toString() ?? '0';
            final String status = data['status'] ?? 'pending';
            final String imageUrl = data['imageUrl'] ?? data['image_url'] ?? '';

            return Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: GlassCard(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      // Image Thumbnail
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: imageUrl.isNotEmpty
                            ? Image.network(
                          imageUrl,
                          width: 70,
                          height: 70,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 70,
                            height: 70,
                            color: Colors.black26,
                            child: const Icon(Icons.laptop, color: AppColors.textSecondary),
                          ),
                        )
                            : Container(
                          width: 70,
                          height: 70,
                          color: Colors.black26,
                          child: const Icon(Icons.laptop, color: AppColors.textSecondary),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Details
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 16),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Rs. $price',
                              style: const TextStyle(color: AppColors.neonTeal, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: status == 'approved' ? Colors.green.withOpacity(0.2) : Colors.orange.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: status == 'approved' ? Colors.green : Colors.orange,
                                ),
                              ),
                              child: Text(
                                status.toUpperCase(),
                                style: TextStyle(
                                  color: status == 'approved' ? Colors.green : Colors.orange,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Actions
                      Column(
                        children: [
                          if (status == 'pending')
                            IconButton(
                              icon: const Icon(Icons.check_circle_outline, color: Colors.green),
                              onPressed: () => _updateLaptopStatus(doc.id, 'approved'),
                              tooltip: 'Approve',
                            ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: AppColors.coralRed),
                            onPressed: () => _deleteLaptop(doc.id),
                            tooltip: 'Delete',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}