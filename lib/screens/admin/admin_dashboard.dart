import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config.dart';
import '../../providers/auth_provider.dart';
import '../../providers/admin_provider.dart';
import '../../widgets/gradient_button.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({Key? key}) : super(key: key);

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AdminProvider>(context, listen: false).fetchAdminDashboard();
    });
  }

  void _confirmDeleteUser(int id, String username) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Deletion', style: TextStyle(fontFamily: 'Outfit')),
        content: Text('Are you sure you want to permanently delete user "$username" and all associated data? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final admin = Provider.of<AdminProvider>(context, listen: false);
              final ok = await admin.deleteUser(id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(ok ? 'User deleted.' : (admin.errorMessage ?? 'Deletion failed.'))),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('System Admin', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            onPressed: () {
              Provider.of<AuthProvider>(context, listen: false).logout();
            },
            icon: const Icon(Icons.logout),
          ),
          const SizedBox(width: 8),
        ],
        backgroundColor: isDark ? AppConfig.bgDark : AppConfig.bgLight,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: () => Provider.of<AdminProvider>(context, listen: false).fetchAdminDashboard(),
        child: Consumer<AdminProvider>(
          builder: (context, admin, child) {
            if (admin.isLoading && admin.stats.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }

            final stats = admin.stats;

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Overview Stats Grids
                  const Text(
                    'System Overview',
                    style: TextStyle(fontFamily: 'Outfit', fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.5,
                    children: [
                      _buildMetricCard('Total Users', '${stats['total_users'] ?? 0}', Icons.people, Colors.blue, isDark),
                      _buildMetricCard('Questions', '${stats['total_questions'] ?? 0}', Icons.question_answer, Colors.teal, isDark),
                      _buildMetricCard('Tests Taken', '${stats['total_tests_taken'] ?? 0}', Icons.assignment, Colors.orange, isDark),
                      _buildMetricCard('Items Sold', '${stats['total_items_sold'] ?? 0}', Icons.shopping_bag, Colors.purple, isDark),
                    ],
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Malpractice Control Toggle
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: AppConfig.glassmorphicBox(isDark: isDark),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Global Malpractice Control',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Toggle cheat-prevention rules globally for all tests.',
                                style: TextStyle(color: AppConfig.textMuted, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: admin.antiMalpracticeEnabled,
                          activeColor: AppConfig.primaryColor,
                          onChanged: (val) {
                            admin.toggleMalpractice();
                          },
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Popular Items sold catalog
                  const Text(
                    'Popular Store Items',
                    style: TextStyle(fontFamily: 'Outfit', fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: AppConfig.glassmorphicBox(isDark: isDark),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      children: admin.popularItems.isEmpty
                          ? [const Padding(padding: EdgeInsets.all(16.0), child: Text('No sales records.', style: TextStyle(color: AppConfig.textMuted)))]
                          : admin.popularItems.map((item) => ListTile(
                              leading: const Text('🛍️', style: TextStyle(fontSize: 20)),
                              title: Text(item['name'] ?? ''),
                              subtitle: Text('Sold count: ${item['sold_count']}'),
                              trailing: Text('💰 ${item['cost']}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppConfig.accentColor)),
                            )).toList(),
                    ),
                  ),

                  const SizedBox(height: 24),
                  
                  // Recent users and deletion controls
                  const Text(
                    'Recent Registrations',
                    style: TextStyle(fontFamily: 'Outfit', fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: admin.recentUsers.length,
                    itemBuilder: (context, index) {
                      final u = admin.recentUsers[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: AppConfig.glassmorphicBox(isDark: isDark, radius: 12),
                        child: ListTile(
                          title: Text(u['username'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${u['email']} | joined ${u['date_joined']}'),
                          trailing: IconButton(
                            onPressed: () => _confirmDeleteUser(u['id'], u['username']),
                            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                          ),
                        ),
                      );
                    },
                  ),
                  
                  const SizedBox(height: 40),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppConfig.glassmorphicBox(isDark: isDark, radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Icon(icon, color: color, size: 20),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: const TextStyle(
              color: AppConfig.textMuted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
