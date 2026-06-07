import 'dart:math';
import 'package:flutter/material.dart';
import '../services/local_db.dart';

class StoreProvider extends ChangeNotifier {
  final LocalDatabase _db = LocalDatabase();
  
  List<dynamic> _storeItems = [];
  bool _spinEligible = false;
  bool _isLoading = false;
  String? _errorMessage;

  List<dynamic> get storeItems => _storeItems;
  bool get spinEligible => _spinEligible;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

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

      // Get list of owned item IDs for this user
      final Set<int> ownedItemIds = {};
      final Map<int, bool> equippedStatus = {};

      for (var key in userItemsBox.keys) {
        final Map<dynamic, dynamic>? record = userItemsBox.get(key);
        if (record != null && record['username'] == currentUsername && record['type'] != 'CERTIFICATE') {
          final int itemId = int.tryParse(record['item_id'].toString()) ?? 0;
          ownedItemIds.add(itemId);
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
            'owned': ownedItemIds.contains(itemId),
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

      if (ownedRecordData != null) {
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

  Future<void> checkSpinEligibility() async {
    try {
      final currentUsername = _db.authBox.get('current_username');
      if (currentUsername == null) return;

      final spinStatusBox = _db.authBox; // reuse auth box to keep spin timestamps
      final String lastSpinKey = 'last_spin_$currentUsername';
      final String? lastSpinDateStr = spinStatusBox.get(lastSpinKey);

      if (lastSpinDateStr == null) {
        _spinEligible = true;
      } else {
        final DateTime lastSpin = DateTime.parse(lastSpinDateStr);
        final DateTime now = DateTime.now();
        // Eligible if last spin was at least 7 days ago
        final difference = now.difference(lastSpin).inDays;
        _spinEligible = difference >= 7;
      }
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

      // Check double spin
      await checkSpinEligibility();
      if (!_spinEligible) {
        _errorMessage = 'You have already used your weekly spin!';
        _isLoading = false;
        notifyListeners();
        return null;
      }

      final Map<dynamic, dynamic>? userRecord = _db.usersBox.get(currentUsername);
      if (userRecord == null) return null;

      final Map<String, dynamic> updatedUser = Map<String, dynamic>.from(userRecord);

      final rewards = [
        {'type': 'FRAME', 'value': 2, 'label': 'Golden Frame 🖼️'},
        {'type': 'COINS', 'value': 50, 'label': '50 Coins 💰'},
        {'type': 'COINS', 'value': 100, 'label': '100 Coins 💰'},
        {'type': 'LIVES', 'value': 1, 'label': '+1 Life ❤️'},
        {'type': 'UNLIMITED_LIVES', 'value': 30, 'label': 'Unlimited Life 30m ⚡'},
        {'type': 'BADGE', 'value': 3, 'label': 'Neon Badge 🏆'},
      ];

      final int rewardIndex = Random().nextInt(rewards.length);
      final reward = rewards[rewardIndex];

      final String rewardType = reward['type'].toString();
      final int rewardValue = reward['value'] as int;

      int currentCoins = int.tryParse(updatedUser['coins'].toString()) ?? 0;
      int currentLives = int.tryParse(updatedUser['lives'].toString()) ?? 5;

      if (rewardType == 'COINS') {
        currentCoins += rewardValue;
        updatedUser['coins'] = currentCoins;
      } else if (rewardType == 'LIVES') {
        currentLives = min(5, currentLives + rewardValue);
        updatedUser['lives'] = currentLives;
      } else if (rewardType == 'UNLIMITED_LIVES') {
        updatedUser['unlimited_lives_until'] = DateTime.now().add(Duration(minutes: rewardValue)).toIso8601String();
      } else if (rewardType == 'FRAME' || rewardType == 'BADGE') {
        final userItemsBox = _db.userItemsBox;
        final int itemId = rewardValue; // 2 for FRAME, 3 for BADGE
        
        // Unequip all items of the same type first
        for (var key in userItemsBox.keys) {
          final Map<dynamic, dynamic>? record = userItemsBox.get(key);
          if (record != null && record['username'] == currentUsername && record['item_type'] == rewardType) {
            final Map<String, dynamic> updatedRec = Map<String, dynamic>.from(record);
            updatedRec['is_equipped'] = false;
            await userItemsBox.put(key, updatedRec);
          }
        }

        dynamic existingKey;
        for (var key in userItemsBox.keys) {
          final Map<dynamic, dynamic>? rec = userItemsBox.get(key);
          if (rec != null && rec['username'] == currentUsername && rec['item_id'] == itemId) {
            existingKey = key;
            break;
          }
        }

        if (existingKey != null) {
          final Map<dynamic, dynamic>? rec = userItemsBox.get(existingKey);
          if (rec != null) {
            final Map<String, dynamic> updatedRec = Map<String, dynamic>.from(rec);
            updatedRec['is_equipped'] = true;
            await userItemsBox.put(existingKey, updatedRec);
          }
        } else {
          final int inventoryId = DateTime.now().millisecondsSinceEpoch;
          await userItemsBox.put(inventoryId.toString(), {
            'id': inventoryId,
            'username': currentUsername,
            'item_id': itemId,
            'item_type': rewardType,
            'type': 'STORE_ITEM',
            'is_equipped': true,
          });
        }
      }

      // Save user record
      await _db.usersBox.put(currentUsername, updatedUser);

      // Save spin date
      final spinStatusBox = _db.authBox;
      final String lastSpinKey = 'last_spin_$currentUsername';
      await spinStatusBox.put(lastSpinKey, DateTime.now().toIso8601String());

      // Pre-fetch store to sync the local state cache
      await fetchStore();

      _spinEligible = false;
      _isLoading = false;
      notifyListeners();

      return {
        'reward_index': rewardIndex,
        'reward_type': rewardType,
        'reward_value': rewardValue,
        'reward_label': reward['label'],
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
}
