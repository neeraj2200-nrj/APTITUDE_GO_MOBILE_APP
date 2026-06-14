import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../providers/auth_provider.dart';
import '../../providers/store_provider.dart';
import '../../widgets/tactile_glass_widgets.dart';
import 'reward_wheel_screen.dart';

class StoreScreen extends StatefulWidget {
  const StoreScreen({Key? key}) : super(key: key);

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final store = Provider.of<StoreProvider>(context, listen: false);
      store.fetchStore();
      store.checkSpinEligibility();
    });
  }

  void _processAction(int itemId, String name, String type) async {
    final store = Provider.of<StoreProvider>(context, listen: false);
    final auth = Provider.of<AuthProvider>(context, listen: false);

    final ok = await store.buyOrEquipItem(itemId);
    if (mounted) {
      if (ok) {
        // Sync user profile coins/lives
        auth.fetchProfile();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppConfig.successColor,
            content: Text(
              'Action successful for $name!',
              style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppConfig.dangerColor,
            content: Text(
              store.errorMessage ?? 'Action failed',
              style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Consumer<StoreProvider>(
      builder: (context, store, child) {
        if (store.isLoading && store.storeItems.isEmpty) {
          return const Center(child: CircularProgressIndicator(color: AppConfig.primaryColor));
        }

        return Scaffold(
          backgroundColor: Colors.transparent,
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
                // Reward Wheel Banner using frosted glass card
                GlassCard(
                  radius: 30,
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: AppConfig.primaryColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: const Icon(Icons.casino_rounded, color: AppConfig.primaryColor, size: 30),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Monthly Spin Wheel',
                              style: GoogleFonts.plusJakartaSans(
                                color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              store.spinEligible
                                  ? 'Your monthly spin is ready! Win coins, lives or frames.'
                                  : 'Spun this month. Next spin next month!',
                              style: GoogleFonts.plusJakartaSans(
                                color: AppConfig.textMuted, 
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (store.spinEligible)
                        ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const RewardWheelScreen()),
                            ).then((_) {
                              // Reload details
                              store.checkSpinEligibility();
                              Provider.of<AuthProvider>(context, listen: false).fetchProfile();
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppConfig.primaryColor,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9999)),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          ),
                          child: Text(
                            'SPIN', 
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.bold, 
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        )
                    ],
                  ),
                ),
                
                const SizedBox(height: 24),
                Text(
                  'Store Items',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18, 
                    fontWeight: FontWeight.w800,
                    color: isDark ? AppConfig.textLight : AppConfig.textDark,
                  ),
                ),
                const SizedBox(height: 12),
                
                Expanded(
                  child: store.storeItems.isEmpty
                      ? Center(
                          child: Text(
                            'No store items available.', 
                            style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontWeight: FontWeight.bold),
                          ),
                        )
                      : GridView.builder(
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                            childAspectRatio: 0.73,
                          ),
                          itemCount: store.storeItems.length,
                          padding: const EdgeInsets.only(bottom: 100),
                          itemBuilder: (context, index) {
                            final item = store.storeItems[index];
                            final owned = item['owned'] ?? false;
                            final equipped = item['equipped'] ?? false;
                            final isRefill = item['item_type'] == 'LIFE_REFILL';
                            
                            return GlassCard(
                              radius: 30,
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: Center(
                                      child: item['image_url'] != null
                                          ? Image.network(item['image_url'], fit: BoxFit.contain)
                                          : _getItemIcon(item['item_type'] ?? '', isDark),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  // Name
                                  Text(
                                    item['name'] ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontWeight: FontWeight.bold, 
                                      fontSize: 14,
                                      color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  // Cost / Status tag
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      if (isRefill)
                                        Text(
                                          'Refill', 
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 11, 
                                            color: AppConfig.dangerColor, 
                                            fontWeight: FontWeight.w800,
                                          ),
                                        )
                                      else if (owned)
                                        Text(
                                          equipped ? 'Equipped' : 'Owned',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 11, 
                                            color: equipped ? AppConfig.secondaryColor : AppConfig.primaryColor, 
                                            fontWeight: FontWeight.w800,
                                          ),
                                        )
                                      else
                                        Row(
                                          children: [
                                            const Icon(Icons.monetization_on_rounded, color: Colors.amber, size: 14),
                                            const SizedBox(width: 4),
                                            Text(
                                              '${item['cost']}',
                                              style: GoogleFonts.plusJakartaSans(
                                                fontWeight: FontWeight.w800, 
                                                color: AppConfig.secondaryColor, 
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                        
                                      Text(
                                        'LVL ${item['min_level_required']}',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 9, 
                                          color: AppConfig.textMuted,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  // Action Button
                                  Container(
                                    height: 38,
                                    decoration: BoxDecoration(
                                      gradient: equipped 
                                          ? null 
                                          : (owned ? AppConfig.accentGradient : AppConfig.primaryGradient),
                                      color: equipped ? Colors.grey.withOpacity(0.3) : null,
                                      borderRadius: BorderRadius.circular(9999),
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(9999),
                                        onTap: () => _processAction(item['id'], item['name'], item['item_type']),
                                        child: Center(
                                          child: Text(
                                            isRefill
                                                ? 'Refill'
                                                : (owned ? (equipped ? 'Unequip' : 'Equip') : 'Buy'),
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 12, 
                                              fontWeight: FontWeight.bold, 
                                              color: equipped ? (isDark ? Colors.white54 : Colors.black54) : Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _getItemIcon(String type, bool isDark) {
    final Color iconColor = AppConfig.primaryColor;
    const double size = 48;
    switch (type) {
      case 'AVATAR':
        return Icon(Icons.account_circle_rounded, color: iconColor, size: size);
      case 'FRAME':
        return Icon(Icons.portrait_rounded, color: iconColor, size: size);
      case 'THEME':
        return Icon(Icons.palette_rounded, color: iconColor, size: size);
      case 'BADGE':
        return const Icon(Icons.workspace_premium_rounded, color: Colors.amber, size: size);
      case 'LIFE_REFILL':
        return const Icon(Icons.favorite_rounded, color: Colors.redAccent, size: size);
      default:
        return Icon(Icons.card_giftcard_rounded, color: iconColor, size: size);
    }
  }
}
