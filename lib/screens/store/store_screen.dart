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

  void _activateBooster(int itemId, String name) async {
    final store = Provider.of<StoreProvider>(context, listen: false);
    final auth = Provider.of<AuthProvider>(context, listen: false);

    final ok = await store.activateBooster(itemId);
    if (mounted) {
      if (ok) {
        auth.fetchProfile(); // Sync user profile
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppConfig.successColor,
            content: Text(
              'Activated booster $name successfully!',
              style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppConfig.dangerColor,
            content: Text(
              store.errorMessage ?? 'Activation failed',
              style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        );
      }
    }
  }

  void _showItemDetails(Map<String, dynamic> item, bool isDark) {
    showDialog(
      context: context,
      builder: (context) {
        final String name = item['name'] ?? '';
        final String desc = item['description'] ?? '';
        final int cost = item['cost'] ?? 0;
        final int minLevel = item['min_level_required'] ?? 1;
        final String itemType = item['item_type'] ?? '';
        final bool owned = item['owned'] ?? false;
        final bool equipped = item['equipped'] ?? false;
        final bool isConsumable = itemType == 'XP_BOOST' ||
            itemType == 'COIN_BOOST' ||
            itemType == 'WHEEL_TICKET' ||
            itemType == 'STREAK_SHIELD';
        final int ownedCount = item['owned_count'] ?? 0;

        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1B1E30) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          title: Row(
            children: [
              _getItemIcon(itemType, isDark),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  name,
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppConfig.textLight : AppConfig.textDark,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Item Type: ${itemType.replaceAll('_', ' ')}',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  color: AppConfig.primaryColor,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                desc,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  height: 1.5,
                  color: isDark ? AppConfig.textLight.withOpacity(0.8) : AppConfig.textDark.withOpacity(0.8),
                ),
              ),
              const SizedBox(height: 20),
              Divider(color: isDark ? Colors.white12 : Colors.black12),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Requires Level:',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppConfig.textMuted,
                    ),
                  ),
                  Text(
                    'Level $minLevel+',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppConfig.textLight : AppConfig.textDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Cost:',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppConfig.textMuted,
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.monetization_on_rounded, color: Colors.amber, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        '$cost Coins',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppConfig.secondaryColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Status:',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppConfig.textMuted,
                    ),
                  ),
                  Text(
                    isConsumable
                        ? (owned ? 'Owned ($ownedCount)' : 'Not Owned')
                        : (owned ? (equipped ? 'Equipped' : 'Owned') : 'Not Owned'),
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: owned
                          ? (equipped ? AppConfig.successColor : AppConfig.primaryColor)
                          : AppConfig.dangerColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Close',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.bold,
                    color: AppConfig.primaryColor,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.currentUser;

    // Active boosters check
    bool isXpActive = false;
    int xpRemainingMins = 0;
    if (user?.xpBoosterUntil != null) {
      final end = DateTime.parse(user!.xpBoosterUntil!);
      final now = DateTime.now();
      if (end.isAfter(now)) {
        isXpActive = true;
        xpRemainingMins = end.difference(now).inMinutes;
      }
    }

    bool isCoinActive = false;
    int coinRemainingMins = 0;
    if (user?.coinBoosterUntil != null) {
      final end = DateTime.parse(user!.coinBoosterUntil!);
      final now = DateTime.now();
      if (end.isAfter(now)) {
        isCoinActive = true;
        coinRemainingMins = end.difference(now).inMinutes;
      }
    }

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
                              'Weekly Spin Wheel',
                              style: GoogleFonts.plusJakartaSans(
                                color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              store.spinEligible
                                  ? 'Your weekly spin is ready! Win coins, lives or frames.'
                                  : 'Spun this week. Next spin next week!',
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

                // Active boosters widget
                if (isXpActive || isCoinActive) ...[
                  const SizedBox(height: 16),
                  GlassCard(
                    radius: 30,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '⚡ Active Boosters',
                          style: GoogleFonts.plusJakartaSans(
                            color: isDark ? AppConfig.textLight : AppConfig.textDark,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            if (isXpActive) ...[
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppConfig.primaryColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.flash_on_rounded, color: Colors.orangeAccent),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '+50% XP Boost',
                                              style: GoogleFonts.plusJakartaSans(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                                color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                              ),
                                            ),
                                            Text(
                                              '$xpRemainingMins mins left',
                                              style: GoogleFonts.plusJakartaSans(
                                                fontSize: 10,
                                                color: AppConfig.textMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (isCoinActive) const SizedBox(width: 12),
                            ],
                            if (isCoinActive) ...[
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppConfig.secondaryColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.monetization_on_rounded, color: Colors.amber),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '2x Coin Boost',
                                              style: GoogleFonts.plusJakartaSans(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                                color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                              ),
                                            ),
                                            Text(
                                              '$coinRemainingMins mins left',
                                              style: GoogleFonts.plusJakartaSans(
                                                fontSize: 10,
                                                color: AppConfig.textMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
                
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
                          padding: const EdgeInsets.only(left: 8, right: 8, top: 12, bottom: 100),
                          itemBuilder: (context, index) {
                            final item = store.storeItems[index];
                            final owned = item['owned'] ?? false;
                            final equipped = item['equipped'] ?? false;
                            final isRefill = item['item_type'] == 'LIFE_REFILL';
                            final isBooster = item['item_type'] == 'XP_BOOST' || item['item_type'] == 'COIN_BOOST';
                            final int ownedCount = item['owned_count'] ?? 0;
                            
                            return GlassCard(
                              radius: 30,
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => _showItemDetails(item, isDark),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          Expanded(
                                            child: Container(
                                              decoration: BoxDecoration(
                                                border: Border.all(
                                                  color: isDark 
                                                      ? Colors.white.withOpacity(0.12) 
                                                      : Colors.black.withOpacity(0.06),
                                                  width: 1.5,
                                                ),
                                                borderRadius: BorderRadius.circular(18),
                                              ),
                                              child: Center(
                                                child: Padding(
                                                  padding: const EdgeInsets.all(8.0),
                                                  child: item['image_url'] != null
                                                      ? Image.network(item['image_url'], fit: BoxFit.contain)
                                                      : _getItemIcon(item['item_type'] ?? '', isDark),
                                                ),
                                              ),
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
                                              else if (isBooster && owned)
                                                Text(
                                                  'Owned ($ownedCount)',
                                                  style: GoogleFonts.plusJakartaSans(
                                                    fontSize: 11, 
                                                    color: AppConfig.primaryColor, 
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
                                        ],
                                      ),
                                    ),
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
                                        onTap: () {
                                          if (isBooster && owned) {
                                            _activateBooster(item['id'], item['name']);
                                          } else {
                                            _processAction(item['id'], item['name'], item['item_type']);
                                          }
                                        },
                                        child: Center(
                                          child: Text(
                                            isRefill
                                                ? 'Refill'
                                                : (owned ? (isBooster ? 'Activate' : (equipped ? 'Unequip' : 'Equip')) : 'Buy'),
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
      case 'XP_BOOST':
        return const Icon(Icons.flash_on_rounded, color: Colors.orangeAccent, size: size);
      case 'COIN_BOOST':
        return const Icon(Icons.monetization_on_rounded, color: Colors.amber, size: size);
      case 'STREAK_SHIELD':
        return const Icon(Icons.shield_rounded, color: Colors.blueAccent, size: size);
      case 'AURA':
        return const Icon(Icons.auto_awesome_rounded, color: Colors.tealAccent, size: size);
      case 'WHEEL_TICKET':
        return const Icon(Icons.local_activity_rounded, color: Colors.pinkAccent, size: size);
      case 'EMOTE':
        return const Icon(Icons.emoji_emotions_rounded, color: Colors.purpleAccent, size: size);
      case 'NAME_STYLE':
        return const Icon(Icons.format_color_text_rounded, color: Colors.deepOrangeAccent, size: size);
      default:
        return Icon(Icons.card_giftcard_rounded, color: iconColor, size: size);
    }
  }
}
