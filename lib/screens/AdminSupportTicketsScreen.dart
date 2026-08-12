import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';

class AdminSupportTicketsScreen extends StatefulWidget {
  const AdminSupportTicketsScreen({super.key});

  @override
  State<AdminSupportTicketsScreen> createState() => _AdminSupportTicketsScreenState();
}

class _AdminSupportTicketsScreenState extends State<AdminSupportTicketsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _selectedFilter = 'All';

  final List<String> _filters = ['All', 'Pending', 'In Progress', 'Resolved'];

  // Status Color Helper Function
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'resolved':
        return Colors.greenAccent;
      case 'in progress':
        return Colors.orangeAccent;
      case 'pending':
      default:
        return AppColors.coralRed;
    }
  }

  // Open Dialog to Update Status & Send Reply to User
  void _showTicketDialog(String docId, Map<String, dynamic> data) {
    final currentStatus = data['status'] ?? 'Pending';
    final replyController = TextEditingController(text: data['adminReply'] ?? '');
    String selectedStatus = currentStatus;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.bgDarkNavy,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: AppColors.glassBorder),
              ),
              title: const Row(
                children: [
                  Icon(Icons.support_agent, color: AppColors.neonTeal),
                  SizedBox(width: 8),
                  Text(
                    'Ticket Resolution',
                    style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'User: ${data['userName'] ?? data['userId'] ?? 'Unknown'}',
                      style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
                    ),
                    if (data['userEmail'] != null)
                      Text('Email: ${data['userEmail']}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    const SizedBox(height: 8),
                    const Text('Query / Message:', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      margin: const EdgeInsets.only(top: 4, bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.glassBorder, width: 0.5),
                      ),
                      child: Text(
                        data['message'] ?? 'No message',
                        style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                      ),
                    ),

                    // Status Selector
                    const Text('Select Status:', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: selectedStatus,
                      dropdownColor: AppColors.bgDarkNavy,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.black26,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: AppColors.glassBorder),
                        ),
                      ),
                      items: ['Pending', 'In Progress', 'Resolved'].map((status) {
                        return DropdownMenuItem(
                          value: status,
                          child: Text(status, style: TextStyle(color: _getStatusColor(status))),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedStatus = val);
                        }
                      },
                    ),
                    const SizedBox(height: 12),

                    // Admin Reply Field
                    const Text('Admin Response / Reply:', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: replyController,
                      maxLines: 3,
                      style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Type response for user...',
                        hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                        filled: true,
                        fillColor: Colors.black26,
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: AppColors.glassBorder),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: AppColors.neonTeal),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.neonTeal,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () async {
                    Navigator.pop(context);
                    await _updateTicketInFirestore(docId, selectedStatus, replyController.text.trim());
                  },
                  child: const Text('Save & Update', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Firestore Update Function
  Future<void> _updateTicketInFirestore(String docId, String status, String adminReply) async {
    try {
      await _firestore.collection('support_tickets').doc(docId).update({
        'status': status,
        'adminReply': adminReply,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ticket updated to "$status"'),
          backgroundColor: AppColors.neonTeal,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update ticket: $e'),
          backgroundColor: AppColors.coralRed,
        ),
      );
    }
  }

  // Confirm Delete Dialog
  void _confirmDeleteTicket(String docId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.bgDarkNavy,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.glassBorder),
        ),
        title: const Text('Delete Support Ticket?', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
        content: const Text('Are you sure you want to remove this ticket from database?', style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.coralRed),
            onPressed: () async {
              Navigator.pop(context);
              await _firestore.collection('support_tickets').doc(docId).delete();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Ticket deleted successfully'), backgroundColor: AppColors.coralRed),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer Support Tickets', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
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
        child: Column(
          children: [
            // --- TOP STATUS FILTER CHIPS ---
            Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (c, i) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final filter = _filters[index];
                  final isSelected = _selectedFilter == filter;

                  return ChoiceChip(
                    label: Text(filter),
                    selected: isSelected,
                    selectedColor: AppColors.neonTeal,
                    backgroundColor: Colors.black26,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.black : AppColors.textPrimary,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      fontSize: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: isSelected ? AppColors.neonTeal : AppColors.glassBorder,
                      ),
                    ),
                    onSelected: (bool selected) {
                      if (selected) {
                        setState(() => _selectedFilter = filter);
                      }
                    },
                  );
                },
              ),
            ),

            // --- TICKETS REAL-TIME STREAM ---
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _firestore.collection('support_tickets').snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator(color: AppColors.neonTeal));
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Text('Error loading tickets: ${snapshot.error}', style: const TextStyle(color: AppColors.coralRed)),
                    );
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.inbox, size: 70, color: AppColors.textSecondary.withOpacity(0.5)),
                          const SizedBox(height: 12),
                          const Text('No support tickets found!', style: TextStyle(color: AppColors.textSecondary, fontSize: 15)),
                        ],
                      ),
                    );
                  }

                  // Safe memory filtering & sorting (prevents Firestore composite index missing crashes)
                  var docs = snapshot.data!.docs;

                  if (_selectedFilter != 'All') {
                    docs = docs.where((d) {
                      final data = d.data() as Map<String, dynamic>;
                      final status = data['status']?.toString().toLowerCase() ?? 'pending';
                      return status == _selectedFilter.toLowerCase();
                    }).toList();
                  }

                  if (docs.isEmpty) {
                    return Center(
                      child: Text('No $_selectedFilter support tickets found!',
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 15)),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      final data = doc.data() as Map<String, dynamic>;
                      final docId = doc.id;

                      final userId = data['userName'] ?? data['userId'] ?? 'Unknown User';
                      final message = data['message'] ?? 'No Message';
                      final status = data['status'] ?? 'Pending';
                      final adminReply = data['adminReply'] ?? '';

                      // Correct Date & Time Formatting
                      final Timestamp? timestamp = data['createdAt'] as Timestamp?;
                      String formattedTime = 'Just now';
                      if (timestamp != null) {
                        final dt = timestamp.toDate();
                        final hour = dt.hour.toString().padLeft(2, '0');
                        final minute = dt.minute.toString().padLeft(2, '0');
                        formattedTime = '${dt.day}/${dt.month}/${dt.year} - $hour:$minute';
                      }

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: GlassCard(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // User & Status Row
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.person, color: AppColors.neonTeal, size: 18),
                                      const SizedBox(width: 8),
                                      Text(
                                        'User: $userId',
                                        style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 14),
                                      ),
                                    ],
                                  ),

                                  Row(
                                    children: [
                                      // Editable Status Chip Button
                                      GestureDetector(
                                        onTap: () => _showTicketDialog(docId, data),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: _getStatusColor(status).withOpacity(0.2),
                                            borderRadius: BorderRadius.circular(20),
                                            border: Border.all(color: _getStatusColor(status)),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                status,
                                                style: TextStyle(
                                                  color: _getStatusColor(status),
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Icon(Icons.edit, size: 12, color: _getStatusColor(status)),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      // Delete Ticket Button
                                      IconButton(
                                        constraints: const BoxConstraints(),
                                        padding: EdgeInsets.zero,
                                        icon: const Icon(Icons.delete_outline, color: AppColors.coralRed, size: 20),
                                        onPressed: () => _confirmDeleteTicket(docId),
                                      ),
                                    ],
                                  ),
                                ],
                              ),

                              const SizedBox(height: 10),
                              const Divider(color: AppColors.glassWhite, thickness: 0.5),
                              const SizedBox(height: 6),

                              // Issue Message
                              const Text('Issue / Query:', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                              const SizedBox(height: 4),
                              Text(
                                message,
                                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                              ),

                              // Admin Reply preview (if exists)
                              if (adminReply.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppColors.neonTeal.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: AppColors.neonTeal.withOpacity(0.3)),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(Icons.reply, size: 14, color: AppColors.neonTeal),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Reply: $adminReply',
                                          style: const TextStyle(color: AppColors.neonTeal, fontSize: 12),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],

                              const SizedBox(height: 10),

                              // Footer Row
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  InkWell(
                                    onTap: () => _showTicketDialog(docId, data),
                                    child: const Text(
                                      'Tap to reply / change status',
                                      style: TextStyle(color: AppColors.neonTeal, fontSize: 11, decoration: TextDecoration.underline),
                                    ),
                                  ),
                                  Text(
                                    formattedTime,
                                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}