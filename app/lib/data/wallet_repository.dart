import '../core/api/api_client.dart';

import 'package:flutter/foundation.dart';

class CoinEntry {
  const CoinEntry({
    required this.reference,
    required this.amount,
    required this.balanceAfter,
    required this.description,
    required this.createdAt,
    required this.type,
    this.metadata = const {},
  });
  final String reference;
  final int amount;
  final int balanceAfter;
  final String description;
  final DateTime? createdAt;
  final String type;
  final Map<String, dynamic> metadata;
  factory CoinEntry.fromJson(Map<String, dynamic> json) => CoinEntry(
    reference: json['reference'] as String? ?? '',
    amount: (json['amount'] as num?)?.toInt() ?? 0,
    balanceAfter: (json['balance_after'] as num?)?.toInt() ?? 0,
    description: json['description'] as String? ?? '',
    createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    type: json['type'] as String? ?? '',
    metadata: json['metadata'] as Map<String, dynamic>? ?? const {},
  );
}

class CoinWalletData {
  const CoinWalletData({required this.balance, required this.entries});
  final int balance;
  final List<CoinEntry> entries;
}

class WalletRepository {
  WalletRepository(this._api);

  /// Account-scoped confirmed balances, never another user's room wallet.
  static final _balanceChanges = _BalanceChanges();
  static ValueNotifier<({String userId, int balance})?> get balanceChanges =>
      _balanceChanges;

  static void publishBalance(String? userId, int balance) {
    if (userId != null) {
      _balanceChanges.publish((userId: userId, balance: balance));
    }
  }

  final ApiClient _api;
  Future<CoinWalletData> wallet() async {
    final json = await _api.get('/wallet');
    return CoinWalletData(
      balance: (json['balance'] as num?)?.toInt() ?? 0,
      entries: (json['transactions'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(CoinEntry.fromJson)
          .toList(),
    );
  }
}

class _BalanceChanges extends ValueNotifier<({String userId, int balance})?> {
  _BalanceChanges() : super(null);

  void publish(({String userId, int balance}) confirmed) {
    // A new confirmation can supersede an older in-flight account request,
    // even if the amount matches the last notification.
    if (value == confirmed) {
      notifyListeners();
    } else {
      value = confirmed;
    }
  }
}
