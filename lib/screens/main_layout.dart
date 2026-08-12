import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/app_colors.dart';
import '../services/database_helper.dart';
import 'home_screen.dart';
import 'cart_screen.dart';
import 'wishlist_screen.dart';
import 'profile_screen.dart';
import 'admin_dashboard_screen.dart';
import 'auth_screen.dart';
import 'order_history_screen.dart';
import 'support_screen.dart';

class MainLayout extends StatefulWidget {
  final Map<String, dynamic> user;

  const MainLayout({Key? key, required this.user}) : super(key: key);

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _currentIndex = 0;
  int _cartItemCount = 0;

  late List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      const HomeScreen(),
      const CartScreen(),
      const WishlistScreen(),
      const ProfileScreen(),
    ];
    _fetchCartCount();
  }

  Future<void> _fetchCartCount() async {
    try {
      final items = await DatabaseHelper.instance.getCartItems();
      if (mounted) {
        setState(() {
          _cartItemCount = items.length;
        });
      }
    } catch (_) {}
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
    _fetchCartCount();
  }

  String _getAppBarTitle() {
    switch (_currentIndex) {
      case 0:
        return 'LaptopHarbor';
      case 1:
        return 'Shopping Cart';
      case 2:
        return 'My Wishlist';
      case 3:
        return 'My Profile';
      default:
        return 'LaptopHarbor';
    }
  }

  Future<void> _handleLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.bgDarkNavy,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Confirm Logout', style: TextStyle(color: AppColors.textPrimary)),
        content: const Text('Are you sure you want to log out?', style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.coralRed),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const AuthScreen()),
              (route) => false,
        );
      }
    }
  }

  void _showRatingDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.bgDarkNavy,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Enjoying LaptopHarbor?', style: TextStyle(color: AppColors.textPrimary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Tap a star to give us a rating on App Store!', style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                5,
                    (index) => const Icon(Icons.star, color: AppColors.goldAmber, size: 32),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Later', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonTeal),
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Thank you for your feedback!'), backgroundColor: AppColors.neonTeal),
              );
            },
            child: const Text('Submit', style: TextStyle(color: AppColors.bgDarkNavy, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.user['role'] == 'admin';
    final userEmail = widget.user['email'] ?? 'User';
    final userName = widget.user['name'] ?? (userEmail.isNotEmpty ? userEmail.split('@').first : 'User');

    return Scaffold(
      appBar: AppBar(
        title: Text(_getAppBarTitle(), style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.bgDarkNavy,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart_outlined, color: AppColors.textPrimary),
                onPressed: () => _onTabTapped(1),
              ),
              if (_cartItemCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: AppColors.coralRed, shape: BoxShape.circle),
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      _cartItemCount > 99 ? '99+' : '$_cartItemCount',
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: Drawer(
        backgroundColor: AppColors.bgDarkNavy,
        child: Column(
          children: [
            UserAccountsDrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.bgIndigo, AppColors.bgSlate],
                ),
              ),
              accountName: Row(
                children: [
                  Flexible(
                    child: Text(
                      userName.toUpperCase(),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: isAdmin ? AppColors.coralRed.withOpacity(0.2) : AppColors.neonTeal.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: isAdmin ? AppColors.coralRed : AppColors.neonTeal, width: 0.8),
                    ),
                    child: Text(
                      isAdmin ? 'ADMIN' : 'MEMBER',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isAdmin ? AppColors.coralRed : AppColors.neonTeal,
                      ),
                    ),
                  )
                ],
              ),
              accountEmail: Text(userEmail, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              currentAccountPicture: CircleAvatar(
                backgroundColor: AppColors.neonTeal,
                child: Text(
                  userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.bgDarkNavy),
                ),
              ),
            ),
            _buildDrawerTile(Icons.dashboard_outlined, 'Home Dashboard', 0),
            _buildDrawerTile(Icons.shopping_cart_outlined, 'Shopping Cart', 1),
            _buildDrawerTile(Icons.favorite_border, 'My Wishlist', 2),
            _buildDrawerTile(Icons.person_outline, 'Profile Settings', 3),
            const Divider(color: AppColors.glassBorder, indent: 16, endIndent: 16),
            ListTile(
              leading: const Icon(Icons.receipt_long_outlined, color: AppColors.neonTeal),
              title: const Text('Order History', style: TextStyle(color: AppColors.textPrimary)),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const OrderHistoryScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.help_outline, color: AppColors.textSecondary),
              title: const Text('Help & Support', style: TextStyle(color: AppColors.textPrimary)),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.star_outline, color: AppColors.goldAmber),
              title: const Text('Rate Our App', style: TextStyle(color: AppColors.textPrimary)),
              onTap: () {
                Navigator.pop(context);
                _showRatingDialog();
              },
            ),
            if (isAdmin) ...[
              const Divider(color: AppColors.glassBorder, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.admin_panel_settings_outlined, color: AppColors.coralRed),
                title: const Text('Admin Dashboard', style: TextStyle(color: AppColors.coralRed, fontWeight: FontWeight.bold)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminDashboardScreen()));
                },
              ),
            ],
            const Spacer(),
            const Divider(color: AppColors.glassBorder),
            ListTile(
              leading: const Icon(Icons.logout, color: AppColors.coralRed),
              title: const Text('Logout', style: TextStyle(color: AppColors.coralRed, fontWeight: FontWeight.w600)),
              onTap: () {
                Navigator.pop(context);
                _handleLogout();
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.glassBorder, width: 0.5)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _onTabTapped,
          backgroundColor: AppColors.bgDarkNavy,
          selectedItemColor: AppColors.neonTeal,
          unselectedItemColor: AppColors.textSecondary,
          type: BottomNavigationBarType.fixed,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.shopping_cart_outlined),
              activeIcon: Icon(Icons.shopping_cart),
              label: 'Cart',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.favorite_border),
              activeIcon: Icon(Icons.favorite),
              label: 'Wishlist',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerTile(IconData icon, String title, int tabIndex) {
    final isSelected = _currentIndex == tabIndex;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.neonTeal.withOpacity(0.15) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: ListTile(
        leading: Icon(icon, color: isSelected ? AppColors.neonTeal : AppColors.textPrimary),
        title: Text(
          title,
          style: TextStyle(
            color: isSelected ? AppColors.neonTeal : AppColors.textPrimary,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        onTap: () {
          Navigator.pop(context);
          _onTabTapped(tabIndex);
        },
      ),
    );
  }
}