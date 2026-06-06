import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config.dart';
import '../../providers/auth_provider.dart';
import '../../providers/store_provider.dart';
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
          SnackBar(content: Text('Action successful for $name!')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(store.errorMessage ?? 'Action failed')),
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
          return const Center(child: CircularProgressIndicator());
        }

        return Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Reward Wheel Banner
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: AppConfig.primaryGradient,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Text('🎡', style: TextStyle(fontSize: 36)),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Monthly Spin Wheel',
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              store.spinEligible
                                  ? 'Your monthly spin is ready! Win coins, lives or frames.'
                                  : 'You have already spun this month. Next spin next month!',
                              style: const TextStyle(color: Colors.white70, fontSize: 11),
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
                            backgroundColor: AppConfig.accentColor,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('SPIN', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                        )
                    ],
                  ),
                ),
                
                const SizedBox(height: 20),
                const Text(
                  'Store Items',
                  style: TextStyle(fontFamily: 'Outfit', fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                
                Expanded(
                  child: store.storeItems.isEmpty
                      ? const Center(child: Text('No store items available.', style: TextStyle(color: AppConfig.textMuted)))
                      : GridView.builder(
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.75,
                          ),
                          itemCount: store.storeItems.length,
                          itemBuilder: (context, index) {
                            final item = store.storeItems[index];
                            final owned = item['owned'] ?? false;
                            final equipped = item['equipped'] ?? false;
                            final isRefill = item['item_type'] == 'LIFE_REFILL';
                            
                            return Container(
                              decoration: AppConfig.glassmorphicBox(isDark: isDark, radius: 14),
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Image or Icon placeholder
                                  Expanded(
                                    child: Center(
                                      child: item['image_url'] != null
                                          ? Image.network(item['image_url'], fit: BoxFit.contain)
                                          : Text(
                                              _getItemEmoji(item['item_type']),
                                              style: const TextStyle(fontSize: 48),
                                            ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  // Name
                                  Text(
                                    item['name'] ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  const SizedBox(height: 4),
                                  // Cost / Status tag
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      if (isRefill)
                                        const Text('Refill', style: TextStyle(fontSize: 11, color: Colors.redAccent, fontWeight: FontWeight.bold))
                                      else if (owned)
                                        Text(
                                          equipped ? 'Equipped' : 'Owned',
                                          style: TextStyle(
                                            fontSize: 11, 
                                            color: equipped ? Colors.green : AppConfig.primaryColor, 
                                            fontWeight: FontWeight.bold
                                          ),
                                        )
                                      else
                                        Text(
                                          '💰 ${item['cost']}',
                                          style: const TextStyle(fontWeight: FontWeight.bold, color: AppConfig.accentColor, fontSize: 12),
                                        ),
                                        
                                      Text(
                                        'LVL ${item['min_level_required']}',
                                        style: const TextStyle(fontSize: 9, color: AppConfig.textMuted),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  // Button
                                  ElevatedButton(
                                    onPressed: () => _processAction(item['id'], item['name'], item['item_type']),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: equipped
                                          ? Colors.grey
                                          : (owned ? AppConfig.primaryColor : AppConfig.primaryColor),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                    ),
                                    child: Text(
                                      isRefill
                                          ? 'Refill'
                                          : (owned ? (equipped ? 'Unequip' : 'Equip') : 'Buy'),
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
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

  String _getItemEmoji(String type) {
    switch (type) {
      case 'AVATAR':
        return '👤';
      case 'FRAME':
        return '🖼️';
      case 'THEME':
        return '🎨';
      case 'BADGE':
        return '🎖️';
      case 'LIFE_REFILL':
        return '❤️';
      default:
        return '🎁';
    }
  }
}
