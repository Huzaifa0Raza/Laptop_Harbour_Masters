import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';

// Screen Imports
import 'auth_screen.dart';
import 'support_screen.dart';
import 'order_history_screen.dart';
import 'wishlist_screen.dart';
import 'add_laptop_screen.dart';
import 'admin_dashboard_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  // Logout Handler
  Future<void> _handleLogout(BuildContext context) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.bgDarkNavy,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Logout', style: TextStyle(color: AppColors.textPrimary)),
        content: const Text('Are you sure you want to log out?', style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.coralRed,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Logout', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await FirebaseAuth.instance.signOut();
      if (!context.mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AuthScreen()),
            (route) => false,
      );
    }
  }

  // Password Reset Link Handler
  Future<void> _resetPassword(BuildContext context, String? email) async {
    if (email == null || email.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No valid email address associated with this account.'),
          backgroundColor: AppColors.coralRed,
        ),
      );
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Password reset link sent to $email'),
          backgroundColor: AppColors.neonTeal,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to send reset email: ${e.toString()}'),
          backgroundColor: AppColors.coralRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Current Logged-in User
    final User? currentUser = FirebaseAuth.instance.currentUser;
    final String email = currentUser?.email ?? 'user@cybertech.com';

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.bgDarkNavy, AppColors.bgIndigo, AppColors.bgSlate],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Column(
              children: [
                const SizedBox(height: 10),

                // --- DYNAMIC USER DATA & ADMIN CHECK (From Firestore) ---
                StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .doc(currentUser?.uid)
                      .snapshots(),
                  builder: (context, snapshot) {
                    Map<String, dynamic>? userData;
                    if (snapshot.hasData && snapshot.data != null && snapshot.data!.exists) {
                      userData = snapshot.data!.data() as Map<String, dynamic>?;
                    }

                    // 1. Fetch Name (First priority Firestore 'name', then Auth displayName, then Email prefix)
                    final String displayName = userData?['name'] ??
                        userData?['userName'] ??
                        currentUser?.displayName ??
                        (email.contains('@') ? email.split('@').first.toUpperCase() : 'Cyber User');

                    // 2. Check Admin Role
                    final bool isUserAdmin = userData?['role'] == 'admin';

                    return Column(
                      children: [
                        // Avatar
                        CircleAvatar(
                          radius: 50,
                          backgroundColor: AppColors.neonTeal,
                          child: Text(
                            displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U',
                            style: const TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              color: AppColors.bgDarkNavy,
                            ),
                          ),
                        ),
                        const SizedBox(height: 15),

                        // Display Real Name
                        Text(
                          displayName,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),

                        // Email
                        Text(
                          email,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 25),

                        // ADMIN DASHBOARD BUTTON (Appears only if role == 'admin')
                        if (isUserAdmin)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 20.0),
                            child: GlassCard(
                              child: ListTile(
                                leading: const Icon(
                                  Icons.admin_panel_settings,
                                  color: Colors.amberAccent,
                                  size: 28,
                                ),
                                title: const Text(
                                  'Admin Dashboard',
                                  style: TextStyle(
                                    color: Colors.amberAccent,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: const Text(
                                  'Manage store, orders & approvals',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                                trailing: const Icon(Icons.chevron_right, color: Colors.amberAccent),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
                                  );
                                },
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),

                // --- SETTINGS / NAVIGATION OPTIONS LIST ---
                GlassCard(
                  child: Column(
                    children: [
                      // Sell Laptop Feature Option
                      ListTile(
                        leading: const Icon(Icons.add_business_outlined, color: AppColors.neonTeal),
                        title: const Text(
                          'Sell Your Laptop',
                          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                        ),
                        subtitle: const Text(
                          'List your laptop on store for sale',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
                        ),
                        trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const AddLaptopScreen()),
                          );
                        },
                      ),
                      const Divider(color: AppColors.glassBorder, height: 1),

                      // Order History Option
                      ListTile(
                        leading: const Icon(Icons.shopping_bag_outlined, color: AppColors.neonTeal),
                        title: const Text('Order History', style: TextStyle(color: AppColors.textPrimary)),
                        trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const OrderHistoryScreen()),
                          );
                        },
                      ),
                      const Divider(color: AppColors.glassBorder, height: 1),

                      // Wishlist Option
                      ListTile(
                        leading: const Icon(Icons.favorite_border, color: AppColors.coralRed),
                        title: const Text('Wishlist', style: TextStyle(color: AppColors.textPrimary)),
                        trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const WishlistScreen()),
                          );
                        },
                      ),
                      const Divider(color: AppColors.glassBorder, height: 1),

                      // Password Reset Option
                      ListTile(
                        leading: const Icon(Icons.lock_reset, color: AppColors.neonTeal),
                        title: const Text('Reset Password', style: TextStyle(color: AppColors.textPrimary)),
                        trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                        onTap: () => _resetPassword(context, currentUser?.email),
                      ),
                      const Divider(color: AppColors.glassBorder, height: 1),

                      // Help & Support Option
                      ListTile(
                        leading: const Icon(Icons.help_outline, color: AppColors.textSecondary),
                        title: const Text('Help & Support', style: TextStyle(color: AppColors.textPrimary)),
                        trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const SupportScreen()),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Logout Action Card
                GlassCard(
                  child: ListTile(
                    leading: const Icon(Icons.logout, color: AppColors.coralRed),
                    title: const Text(
                      'Log Out',
                      style: TextStyle(color: AppColors.coralRed, fontWeight: FontWeight.bold),
                    ),
                    onTap: () => _handleLogout(context),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}