import '../core/api/api_client.dart';

class Achievement {
  const Achievement({
    required this.key,
    required this.progress,
    required this.target,
    required this.earned,
  });

  final String key;
  final int progress;
  final int target;
  final bool earned;

  factory Achievement.fromJson(Map<String, dynamic> json) => Achievement(
    key: json['key'] as String,
    progress: (json['progress'] as num).toInt(),
    target: (json['target'] as num).toInt(),
    earned: json['earned_at'] != null,
  );
}

class AchievementRepository {
  AchievementRepository(this._api);
  final ApiClient _api;

  Future<List<Achievement>> load() async {
    final response = await _api.get('/achievements');
    final items = response['achievements'];
    if (items is! List) throw const FormatException('Missing achievements');
    return items
        .whereType<Map<String, dynamic>>()
        .map(Achievement.fromJson)
        .toList(growable: false);
  }
}
