import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../providers/auth_provider.dart';
import '../../providers/admin_provider.dart';
import '../../widgets/tactile_glass_widgets.dart';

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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? AppConfig.bgDark : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Confirm Deletion', 
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: isDark ? AppConfig.textLight : AppConfig.textDark),
        ),
        content: Text(
          'Are you sure you want to permanently delete user "$username" and all associated data? This cannot be undone.',
          style: GoogleFonts.plusJakartaSans(color: isDark ? AppConfig.textLight.withOpacity(0.8) : AppConfig.textDark),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context), 
            child: Text(
              'Cancel', 
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.primaryColor),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final admin = Provider.of<AdminProvider>(context, listen: false);
              final ok = await admin.deleteUser(id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: ok ? AppConfig.successColor : AppConfig.dangerColor,
                    content: Text(
                      ok ? 'User deleted.' : (admin.errorMessage ?? 'Deletion failed.'),
                      style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                );
              }
            },
            child: Text(
              'Delete', 
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.dangerColor),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return EtherealBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            'System Admin', 
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w800, 
              color: AppConfig.primaryColor,
              letterSpacing: -0.5,
            ),
          ),
          actions: [
            IconButton(
              onPressed: () {
                Provider.of<AuthProvider>(context, listen: false).logout();
              },
              icon: Icon(Icons.logout, color: isDark ? AppConfig.textLight : AppConfig.textDark),
            ),
            const SizedBox(width: 8),
          ],
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: RefreshIndicator(
          color: AppConfig.primaryColor,
          onRefresh: () => Provider.of<AdminProvider>(context, listen: false).fetchAdminDashboard(),
          child: Consumer<AdminProvider>(
            builder: (context, admin, child) {
              if (admin.isLoading && admin.stats.isEmpty) {
                return const Center(child: CircularProgressIndicator(color: AppConfig.primaryColor));
              }

              final stats = admin.stats;

              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Overview Stats Grids
                    Text(
                      'System Overview',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18, 
                        fontWeight: FontWeight.w800,
                        color: isDark ? AppConfig.textLight : AppConfig.textDark,
                      ),
                    ),
                    const SizedBox(height: 12),
                    
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 1.4,
                      children: [
                        _buildMetricCard('Total Users', '${stats['total_users'] ?? 0}', Icons.people_rounded, AppConfig.primaryColor, isDark),
                        _buildMetricCard('Questions', '${stats['total_questions'] ?? 0}', Icons.question_answer_rounded, AppConfig.secondaryColor, isDark),
                        _buildMetricCard('Tests Taken', '${stats['total_tests_taken'] ?? 0}', Icons.assignment_turned_in_rounded, const Color(0xFFE65100), isDark),
                        _buildMetricCard('Items Sold', '${stats['total_items_sold'] ?? 0}', Icons.shopping_bag_rounded, AppConfig.tertiaryColor, isDark),
                      ],
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Malpractice Control Toggle
                    GlassCard(
                      radius: 24,
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Global Anti-Malpractice',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontWeight: FontWeight.w800, 
                                    fontSize: 15,
                                    color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Enable camera proctoring and focus tracking controls.',
                                  style: GoogleFonts.plusJakartaSans(
                                    color: AppConfig.textMuted, 
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: admin.antiMalpracticeEnabled,
                            activeColor: AppConfig.primaryColor,
                            activeTrackColor: AppConfig.primaryLightColor.withOpacity(0.5),
                            onChanged: (val) {
                              admin.toggleMalpractice();
                            },
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Popular Items sold catalog
                    Text(
                      'Popular Store Items',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18, 
                        fontWeight: FontWeight.w800,
                        color: isDark ? AppConfig.textLight : AppConfig.textDark,
                      ),
                    ),
                    const SizedBox(height: 12),
                    GlassCard(
                      radius: 24,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        children: admin.popularItems.isEmpty
                            ? [
                                Padding(
                                  padding: const EdgeInsets.all(24.0), 
                                  child: Text(
                                    'No sales records.', 
                                    style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontWeight: FontWeight.bold),
                                  ),
                                )
                              ]
                            : admin.popularItems.map((item) => ListTile(
                                leading: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: AppConfig.primaryColor.withOpacity(0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: const Text('🛍️', style: TextStyle(fontSize: 20)),
                                ),
                                title: Text(
                                  item['name'] ?? '',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                  ),
                                ),
                                subtitle: Text(
                                  'Sold count: ${item['sold_count']}',
                                  style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontSize: 12),
                                ),
                                trailing: Text(
                                  '💰 ${item['cost']}', 
                                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, color: AppConfig.accentColor),
                                ),
                              )).toList(),
                      ),
                    ),

                    const SizedBox(height: 24),
                    
                    // Recent users and deletion controls
                    Text(
                      'Recent Registrations',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18, 
                        fontWeight: FontWeight.w800,
                        color: isDark ? AppConfig.textLight : AppConfig.textDark,
                      ),
                    ),
                    const SizedBox(height: 12),
                    
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: admin.recentUsers.length,
                      itemBuilder: (context, index) {
                        final u = admin.recentUsers[index];
                        return GlassCard(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(4),
                          radius: 30,
                          child: ListTile(
                            title: Text(
                              u['username'] ?? '', 
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppConfig.textLight : AppConfig.textDark,
                              ),
                            ),
                            subtitle: Text(
                              '${u['email']} | joined ${u['date_joined']}',
                              style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontSize: 11),
                            ),
                            trailing: IconButton(
                              onPressed: () => _confirmDeleteUser(u['id'], u['username']),
                              icon: const Icon(Icons.delete_outline_rounded, color: AppConfig.dangerColor),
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
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color, bool isDark) {
    return TactileCard(
      radius: 30,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                value,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: isDark ? AppConfig.textLight : AppConfig.textDark,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              color: AppConfig.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
