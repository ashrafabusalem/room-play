import 'package:flutter/foundation.dart';

import '../core/api/api_client.dart';
import 'wallet_repository.dart';

class DailyMission {
  DailyMission(Map<String, dynamic> json)
    : key = json['key'] as String,
      target = (json['target'] as num).toInt(),
      progress = (json['progress'] as num).toInt(),
      gold = (json['gold'] as num).toInt(),
      claimed = json['claimed'] == true;
  final String key;
  final int target, progress, gold;
  final bool claimed;
  bool get ready => !claimed && progress >= target;
}

class DailyMissionFeed {
  DailyMissionFeed(Map<String, dynamic> json)
    : streak = (json['streak'] as num).toInt(),
      balance = (json['balance'] as num).toInt(),
      awardedGold = (json['awarded_gold'] as num?)?.toInt() ?? 0,
      resetsAt = DateTime.parse(json['resets_at'] as String),
      missions = (json['missions'] as List)
          .map((m) => DailyMission(m as Map<String, dynamic>))
          .toList();
  final int streak, balance, awardedGold;
  final DateTime resetsAt;
  final List<DailyMission> missions;
}

class CosmeticItem {
  CosmeticItem(Map<String, dynamic> json)
    : key = json['key'] as String,
      nameEn = json['name_en'] as String,
      nameAr = json['name_ar'] as String,
      style = json['style'] as String,
      metric = json['metric'] as String,
      target = (json['target'] as num).toInt(),
      progress = (json['progress'] as num).toInt(),
      owned = json['owned'] == true,
      available = json['available'] == true;
  final String key, nameEn, nameAr, style, metric;
  final int target, progress;
  final bool owned, available;
}

class CosmeticFeed {
  CosmeticFeed(Map<String, dynamic> json)
    : equipped = json['equipped'] as String?,
      items = (json['items'] as List)
          .map((m) => CosmeticItem(m as Map<String, dynamic>))
          .toList();
  final String? equipped;
  final List<CosmeticItem> items;
  String? get equippedStyle =>
      items.where((item) => item.key == equipped).firstOrNull?.style;
}

/// Confirmed equipment only, scoped to the account that equipped it.
class CosmeticFrames {
  static final changes = ValueNotifier<({String userId, String? style})?>(null);
  static void publish(String? userId, String? style) {
    if (userId != null) changes.value = (userId: userId, style: style);
  }
}

class EngagementRepository {
  EngagementRepository(this.api, {this.userId});
  final ApiClient api;
  final String? userId;

  Future<DailyMissionFeed> missions() async =>
      DailyMissionFeed(await api.get('/daily-missions'));
  Future<DailyMissionFeed> claim(String key) async {
    final feed = DailyMissionFeed(await api.post('/daily-missions/$key/claim'));
    WalletRepository.publishBalance(userId, feed.balance);
    return feed;
  }

  Future<CosmeticFeed> cosmetics() async =>
      _publish(await api.get('/cosmetics'));
  Future<CosmeticFeed> equip(String key) async =>
      _publish(await api.put('/cosmetics/$key/equip'));
  Future<CosmeticFeed> clearFrame() async =>
      _publish(await api.delete('/cosmetics/equipped'));
  CosmeticFeed _publish(Map<String, dynamic> json) {
    final feed = CosmeticFeed(json);
    CosmeticFrames.publish(userId, feed.equippedStyle);
    return feed;
  }
}
