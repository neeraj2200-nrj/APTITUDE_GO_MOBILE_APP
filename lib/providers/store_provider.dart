import 'dart:math';
import 'package:flutter/material.dart';
import '../services/local_db.dart';

class StoreProvider extends ChangeNotifier {
  final LocalDatabase _db = LocalDatabase();
  
  List<dynamic> _storeItems = [];
  bool _spinEligible = false;
  int _ownedTicketsCount = 0;
  bool _isLoading = false;
  String? _errorMessage;

  List<dynamic> get storeItems => _storeItems;
  bool get spinEligible => _spinEligible;
  int get ownedTicketsCount => _ownedTicketsCount;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  final List<Map<String, dynamic>> _allWheelRewardsPool = [
    // Existing rewards
    {'type': 'FRAME', 'value': 2, 'label': 'Golden Frame', 'iconCode': 0xe4f7, 'color': 0xFFD4AF37},
    {'type': 'BADGE', 'value': 3, 'label': 'Neon Badge', 'iconCode': 0xe69e, 'color': 0xFF9C27B0},
    {'type': 'COINS', 'value': 50, 'label': '50 Coins', 'iconCode': 0xe3e6, 'color': 0xFF006A63},
    {'type': 'COINS', 'value': 100, 'label': '100 Coins', 'iconCode': 0xe3e6, 'color': 0xFFFFB300},
    {'type': 'LIVES', 'value': 1, 'label': '+1 Life', 'iconCode': 0xe25b, 'color': 0xFFD81B60},
    {'type': 'UNLIMITED_LIVES', 'value': 30, 'label': 'Unlimited 30m', 'iconCode': 0xe060, 'color': 0xFF4B53BB},
    
    // New rewards
    {'type': 'COINS', 'value': 150, 'label': '150 Coins', 'iconCode': 0xe3e6, 'color': 0xFF00897B},
    {'type': 'COINS', 'value': 250, 'label': '250 Coins', 'iconCode': 0xe3e6, 'color': 0xFFF57C00},
    {'type': 'LIVES', 'value': 2, 'label': '+2 Lives', 'iconCode': 0xe25b, 'color': 0xFFE91E63},
    {'type': 'UNLIMITED_LIVES', 'value': 60, 'label': 'Unlimited 1h', 'iconCode': 0xe060, 'color': 0xFF3F51B5},
    {'type': 'XP_BOOST', 'value': 30, 'label': 'XP Boost 30m', 'iconCode': 0xe281, 'color': 0xFFFF5722},
    {'type': 'COIN_BOOST', 'value': 30, 'label': 'Coin Boost 30m', 'iconCode': 0xe3e6, 'color': 0xFFFFC107},
    {'type': 'STREAK_SHIELD', 'value': 1, 'label': 'Streak Shield', 'iconCode': 0xe567, 'color': 0xFF2196F3},
    {'type': 'WHEEL_TICKET', 'value': 1, 'label': 'Wheel Ticket', 'iconCode': 0xe3a2, 'color': 0xFFE040FB},
    {'type': 'BADGE', 'value': 8, 'label': 'Cyber Badge', 'iconCode': 0xe69e, 'color': 0xFF00E5FF},
    {'type': 'FRAME', 'value': 7, 'label': 'Platinum Frame', 'iconCode': 0xe4f7, 'color': 0xFFB0BEC5},
    {'type': 'AURA', 'value': 9, 'label': 'Fire Aura', 'iconCode': 0xe05f, 'color': 0xFFFF3D00},
    {'type': 'AURA', 'value': 10, 'label': 'Ice Aura', 'iconCode': 0xe05f, 'color': 0xFF80DEEA},
    {'type': 'MYSTERY_BOX', 'value': 1, 'label': 'Mystery Box', 'iconCode': 0xe117, 'color': 0xFF7E57C2},
    {'type': 'JACKPOT', 'value': 500, 'label': 'Jackpot 500c', 'iconCode': 0xe3e6, 'color': 0xFFFF1744},
  ];

  Future<void> fetchStore() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final currentUsername = _db.authBox.get('current_username');
      if (currentUsername == null) {
        _errorMessage = 'User not authenticated';
        _isLoading = false;
        notifyListeners();
        return;
      }

      final storeItemsBox = _db.storeItemsBox;
      final userItemsBox = _db.userItemsBox;
      final List<dynamic> localItems = [];

      // Get list of owned item counts for this user
      final Map<int, int> ownedItemCounts = {};
      final Map<int, bool> equippedStatus = {};

      for (var key in userItemsBox.keys) {
        final Map<dynamic, dynamic>? record = userItemsBox.get(key);
        if (record != null && record['username'] == currentUsername && record['type'] != 'CERTIFICATE') {
          final int itemId = int.tryParse(record['item_id'].toString()) ?? 0;
          ownedItemCounts[itemId] = (ownedItemCounts[itemId] ?? 0) + 1;
          equippedStatus[itemId] = record['is_equipped'] == true;
        }
      }

      for (var key in storeItemsBox.keys) {
        final Map<dynamic, dynamic>? itemData = storeItemsBox.get(key);
        if (itemData != null) {
          final int itemId = int.tryParse(itemData['id'].toString()) ?? 0;
          localItems.add({
            'id': itemId,
            'name': itemData['name'],
            'description': itemData['description'],
            'cost': int.tryParse(itemData['cost'].toString()) ?? 0,
            'item_type': itemData['item_type'],
            'image_url': itemData['image_url'],
            'min_level_required': int.tryParse(itemData['min_level_required'].toString()) ?? 1,
            'owned': ownedItemCounts.containsKey(itemId),
            'owned_count': ownedItemCounts[itemId] ?? 0,
            'equipped': equippedStatus[itemId] ?? false,
          });
        }
      }

      _storeItems = localItems;
    } catch (e) {
      _errorMessage = 'Store load error: $e';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> buyOrEquipItem(int itemId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final currentUsername = _db.authBox.get('current_username');
      if (currentUsername == null) {
        _errorMessage = 'User not authenticated';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final Map<dynamic, dynamic>? userRecord = _db.usersBox.get(currentUsername);
      if (userRecord == null) return false;

      final Map<dynamic, dynamic>? itemRecord = _db.storeItemsBox.get(itemId);
      if (itemRecord == null) {
        _errorMessage = 'Item not found';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final Map<String, dynamic> updatedUser = Map<String, dynamic>.from(userRecord);
      final int userCoins = int.tryParse(updatedUser['coins'].toString()) ?? 0;
      final int userLevel = int.tryParse(updatedUser['level'].toString()) ?? 1;
      final int itemCost = int.tryParse(itemRecord['cost'].toString()) ?? 0;
      final int minLevel = int.tryParse(itemRecord['min_level_required'].toString()) ?? 1;
      final String itemType = itemRecord['item_type'].toString();

      final userItemsBox = _db.userItemsBox;
      
      // Check if user already owns this item
      dynamic ownedRecordKey;
      dynamic ownedRecordData;

      for (var key in userItemsBox.keys) {
        final Map<dynamic, dynamic>? record = userItemsBox.get(key);
        if (record != null && record['username'] == currentUsername && record['item_id'] == itemId) {
          ownedRecordKey = key;
          ownedRecordData = Map<String, dynamic>.from(record);
          break;
        }
      }

      final bool isConsumable = itemType == 'XP_BOOST' ||
          itemType == 'COIN_BOOST' ||
          itemType == 'WHEEL_TICKET' ||
          itemType == 'STREAK_SHIELD';

      if (ownedRecordData != null && !isConsumable) {
        // Toggle Equip/Unequip
        final bool currentEquipped = ownedRecordData['is_equipped'] == true;
        if (currentEquipped) {
          ownedRecordData['is_equipped'] = false;
          await userItemsBox.put(ownedRecordKey, ownedRecordData);
        } else {
          // Unequip items of same type first
          for (var key in userItemsBox.keys) {
            final Map<dynamic, dynamic>? record = userItemsBox.get(key);
            if (record != null && record['username'] == currentUsername && record['item_type'] == itemType) {
              final Map<String, dynamic> updatedRec = Map<String, dynamic>.from(record);
              updatedRec['is_equipped'] = false;
              await userItemsBox.put(key, updatedRec);
            }
          }

          ownedRecordData['is_equipped'] = true;
          await userItemsBox.put(ownedRecordKey, ownedRecordData);
        }
      } else {
        // Purchase logic
        if (userCoins < itemCost) {
          _errorMessage = 'Not enough coins';
          _isLoading = false;
          notifyListeners();
          return false;
        }

        if (userLevel < minLevel) {
          _errorMessage = 'Requires Level $minLevel';
          _isLoading = false;
          notifyListeners();
          return false;
        }

        if (itemType == 'LIFE_REFILL') {
          int currentLives = int.tryParse(updatedUser['lives'].toString()) ?? 5;
          if (currentLives >= 5) {
            _errorMessage = 'Lives are already full';
            _isLoading = false;
            notifyListeners();
            return false;
          }
          updatedUser['coins'] = userCoins - itemCost;
          updatedUser['lives'] = 5;
          await _db.usersBox.put(currentUsername, updatedUser);
        } else {
          // Buy frame/badge inventory
          updatedUser['coins'] = userCoins - itemCost;
          await _db.usersBox.put(currentUsername, updatedUser);

          final int inventoryId = DateTime.now().millisecondsSinceEpoch;
          await userItemsBox.put(inventoryId.toString(), {
            'id': inventoryId,
            'username': currentUsername,
            'item_id': itemId,
            'item_type': itemType,
            'type': 'STORE_ITEM',
            'is_equipped': false,
          });
        }
      }

      await fetchStore();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Operation failed: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  List<Map<String, dynamic>> fetchWeeklyWheelSegments() {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final String currentWeekKey = "weekly_wheel_config_${monday.year}_${monday.month}_${monday.day}";

    final authBox = _db.authBox;
    final cached = authBox.get(currentWeekKey);

    if (cached != null) {
      final List<dynamic> list = cached as List<dynamic>;
      return list.map((item) => Map<String, dynamic>.from(item as Map)).toList();
    } else {
      final List<Map<String, dynamic>> pool = List.from(_allWheelRewardsPool);
      pool.shuffle(Random());
      final List<Map<String, dynamic>> selected = pool.take(6).toList();
      
      authBox.put(currentWeekKey, selected);
      return selected;
    }
  }

  Future<void> checkSpinEligibility() async {
    try {
      final currentUsername = _db.authBox.get('current_username');
      if (currentUsername == null) return;

      final now = DateTime.now();
      final monday = now.subtract(Duration(days: now.weekday - 1));
      final String currentWeekKey = "${monday.year}_W${monday.month}_${monday.day}";

      final String spinWeekKey = 'last_spin_week_$currentUsername';
      final String? lastSpinWeek = _db.authBox.get(spinWeekKey);

      if (lastSpinWeek == null || lastSpinWeek != currentWeekKey) {
        _spinEligible = true;
      } else {
        _spinEligible = false;
      }

      // Count tickets in inventory
      int tickets = 0;
      final userItemsBox = _db.userItemsBox;
      for (var key in userItemsBox.keys) {
        final Map<dynamic, dynamic>? record = userItemsBox.get(key);
        if (record != null && record['username'] == currentUsername && record['item_id'] == 11) {
          tickets++;
        }
      }
      _ownedTicketsCount = tickets;
      notifyListeners();
    } catch (e) {
      print('Error checking spin eligibility: $e');
    }
  }

  Future<Map<String, dynamic>?> processSpin() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 300));

    try {
      final currentUsername = _db.authBox.get('current_username');
      if (currentUsername == null) {
        _errorMessage = 'User not authenticated';
        _isLoading = false;
        notifyListeners();
        return null;
      }

      final Map<dynamic, dynamic>? userRecord = _db.usersBox.get(currentUsername);
      if (userRecord == null) return null;

      final Map<String, dynamic> updatedUser = Map<String, dynamic>.from(userRecord);

      // Determine if free spin or ticket spin
      bool isFreeSpin = false;
      final now = DateTime.now();
      final monday = now.subtract(Duration(days: now.weekday - 1));
      final String currentWeekKey = "${monday.year}_W${monday.month}_${monday.day}";

      final String spinWeekKey = 'last_spin_week_$currentUsername';
      final String? lastSpinWeek = _db.authBox.get(spinWeekKey);

      if (lastSpinWeek == null || lastSpinWeek != currentWeekKey) {
        isFreeSpin = true;
      }

      final userItemsBox = _db.userItemsBox;
      dynamic ticketKey;

      if (!isFreeSpin) {
        // Find a ticket to consume
        for (var key in userItemsBox.keys) {
          final Map<dynamic, dynamic>? record = userItemsBox.get(key);
          if (record != null && record['username'] == currentUsername && record['item_id'] == 11) {
            ticketKey = key;
            break;
          }
        }
        if (ticketKey == null) {
          _errorMessage = 'No free spins left and no tickets available!';
          _isLoading = false;
          notifyListeners();
          return null;
        }
      }

      // Load weekly segments config
      final List<Map<String, dynamic>> segments = fetchWeeklyWheelSegments();
      final int rewardIndex = Random().nextInt(segments.length);
      var reward = segments[rewardIndex];

      // Resolve mystery box reward if rolled
      bool isMysteryBox = reward['type'] == 'MYSTERY_BOX';
      if (isMysteryBox) {
        final mysteryPool = [
          {'type': 'COINS', 'value': 250, 'label': '250 Coins (Mystery Box)'},
          {'type': 'XP_BOOST', 'value': 30, 'label': 'XP Boost 30m (Mystery Box)'},
          {'type': 'COIN_BOOST', 'value': 30, 'label': 'Coin Boost 30m (Mystery Box)'},
          {'type': 'FRAME', 'value': 7, 'label': 'Platinum Frame (Mystery Box)'},
          {'type': 'BADGE', 'value': 8, 'label': 'Cyber Badge (Mystery Box)'},
          {'type': 'AURA', 'value': 9, 'label': 'Fire Aura (Mystery Box)'},
        ];
        reward = mysteryPool[Random().nextInt(mysteryPool.length)];
      }

      final String rewardType = reward['type'].toString();
      final int rewardValue = reward['value'] as int;
      final String rewardLabel = reward['label'].toString();

      int currentCoins = int.tryParse(updatedUser['coins'].toString()) ?? 0;
      int currentLives = int.tryParse(updatedUser['lives'].toString()) ?? 5;

      if (rewardType == 'COINS') {
        currentCoins += rewardValue;
        updatedUser['coins'] = currentCoins;
      } else if (rewardType == 'JACKPOT') {
        currentCoins += 500;
        updatedUser['coins'] = currentCoins;
      } else if (rewardType == 'LIVES') {
        currentLives = min(5, currentLives + rewardValue);
        updatedUser['lives'] = currentLives;
      } else if (rewardType == 'UNLIMITED_LIVES') {
        DateTime currentEnd = now;
        if (updatedUser['unlimited_lives_until'] != null) {
          final DateTime existing = DateTime.parse(updatedUser['unlimited_lives_until'].toString());
          if (existing.isAfter(now)) {
            currentEnd = existing;
          }
        }
        updatedUser['unlimited_lives_until'] = currentEnd.add(Duration(minutes: rewardValue)).toIso8601String();
      } else {
        // Add item to inventory: FRAME, BADGE, AURA, XP_BOOST, COIN_BOOST, STREAK_SHIELD, WHEEL_TICKET
        int itemId = 0;
        if (rewardType == 'FRAME') {
          itemId = rewardValue; // 2 for Golden, 7 for Platinum
        } else if (rewardType == 'BADGE') {
          itemId = rewardValue; // 3 for Neon, 8 for Cyber
        } else if (rewardType == 'AURA') {
          itemId = rewardValue; // 9 for Fire, 10 for Ice
        } else if (rewardType == 'XP_BOOST') {
          itemId = 4;
        } else if (rewardType == 'COIN_BOOST') {
          itemId = 5;
        } else if (rewardType == 'STREAK_SHIELD') {
          itemId = 6;
        } else if (rewardType == 'WHEEL_TICKET') {
          itemId = 11;
        }

        final int inventoryId = DateTime.now().millisecondsSinceEpoch;
        await userItemsBox.put(inventoryId.toString(), {
          'id': inventoryId,
          'username': currentUsername,
          'item_id': itemId,
          'item_type': rewardType,
          'type': 'STORE_ITEM',
          'is_equipped': false,
          'duration': (rewardType == 'XP_BOOST' || rewardType == 'COIN_BOOST') ? rewardValue : null,
        });
      }

      // Save user record
      await _db.usersBox.put(currentUsername, updatedUser);

      // Save spin date or consume ticket
      if (isFreeSpin) {
        await _db.authBox.put(spinWeekKey, currentWeekKey);
      } else {
        await userItemsBox.delete(ticketKey);
      }

      // Sync and check eligibility
      await checkSpinEligibility();
      await fetchStore();

      _isLoading = false;
      notifyListeners();

      return {
        'reward_index': rewardIndex,
        'reward_type': rewardType,
        'reward_value': rewardValue,
        'reward_label': isMysteryBox ? 'Mystery Box: $rewardLabel' : rewardLabel,
        'new_coins': currentCoins,
        'new_lives': currentLives,
      };
    } catch (e) {
      _errorMessage = 'Spin failed: $e';
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> activateBooster(int itemId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final currentUsername = _db.authBox.get('current_username');
      if (currentUsername == null) {
        _errorMessage = 'User not authenticated';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final Map<dynamic, dynamic>? userRecord = _db.usersBox.get(currentUsername);
      if (userRecord == null) return false;

      final Map<String, dynamic> updatedUser = Map<String, dynamic>.from(userRecord);
      final userItemsBox = _db.userItemsBox;
      
      // Find one instance of this booster in inventory
      dynamic ownedKey;
      for (var key in userItemsBox.keys) {
        final Map<dynamic, dynamic>? record = userItemsBox.get(key);
        if (record != null && record['username'] == currentUsername && record['item_id'] == itemId) {
          ownedKey = key;
          break;
        }
      }

      if (ownedKey == null) {
        _errorMessage = 'Booster not found in inventory';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final Map<dynamic, dynamic>? itemRecord = _db.storeItemsBox.get(itemId);
      if (itemRecord == null) return false;
      final String itemType = itemRecord['item_type'].toString();

      final DateTime now = DateTime.now();
      if (itemType == 'XP_BOOST') {
        DateTime currentEnd = now;
        if (updatedUser['xp_booster_until'] != null) {
          final DateTime existing = DateTime.parse(updatedUser['xp_booster_until'].toString());
          if (existing.isAfter(now)) {
            currentEnd = existing;
          }
        }
        updatedUser['xp_booster_until'] = currentEnd.add(const Duration(hours: 1)).toIso8601String();
      } else if (itemType == 'COIN_BOOST') {
        DateTime currentEnd = now;
        if (updatedUser['coin_booster_until'] != null) {
          final DateTime existing = DateTime.parse(updatedUser['coin_booster_until'].toString());
          if (existing.isAfter(now)) {
            currentEnd = existing;
          }
        }
        updatedUser['coin_booster_until'] = currentEnd.add(const Duration(hours: 1)).toIso8601String();
      } else {
        _errorMessage = 'Invalid booster type';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Save user record
      await _db.usersBox.put(currentUsername, updatedUser);

      // Consume the booster item from inventory
      await userItemsBox.delete(ownedKey);

      await fetchStore();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Activation failed: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
