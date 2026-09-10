import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/api/api_client.dart';
import 'models.dart';

class BoardGameConnection extends ChangeNotifier {
  BoardGameConnection(this.api, this.roomId, this.game);
  final ApiClient api;
  final String roomId, game;
  Map<String, dynamic>? session;
  bool busy = false,
      loading = true,
      failed = false,
      _fetching = false,
      _disposed = false;
  Timer? _timer;
  int _generation = 0;
  int get version => (session?['version'] as num?)?.toInt() ?? -1;
  String? get id => session?['id']?.toString();
  String? get status => session?['status'] as String?;
  bool get isHost => session?['is_host'] == true;
  int? get myIndex => (session?['my_index'] as num?)?.toInt();
  Map<String, dynamic> get state =>
      session?['state'] as Map<String, dynamic>? ?? {};
  List<AppUser> get players => (session?['players'] as List? ?? [])
      .whereType<Map<String, dynamic>>()
      .map(AppUser.fromJson)
      .toList();
  void startPolling() {
    unawaited(refresh());
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => unawaited(refresh()),
    );
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _accept(Map<String, dynamic>? value) {
    if (value == null) {
      return;
    }
    if (value['id'] != id || (value['version'] as num).toInt() >= version) {
      session = value;
    }
  }

  Future<void> refresh() async {
    if (_fetching || busy || _disposed) return;
    _fetching = true;
    final generation = _generation;
    try {
      final raw = await api.get('/rooms/$roomId/board-games/$game');
      if (!_disposed && !busy && generation == _generation) {
        _accept(raw['session'] as Map<String, dynamic>?);
        failed = false;
      }
    } catch (_) {
      if (!_disposed) failed = true;
    } finally {
      _fetching = false;
      loading = false;
      _notify();
    }
  }

  Future<bool> act(
    String action, {
    Map<String, dynamic> body = const {},
  }) async {
    if (busy || _disposed) return false;
    busy = true;
    _notify();
    _generation++;
    try {
      final raw = await api.post(
        action == 'create'
            ? '/rooms/$roomId/board-games/$game'
            : '/board-game-sessions/$id/$action',
        body: action != 'create' ? {'version': version, ...body} : body,
      );
      if (!_disposed) {
        _accept(raw['session'] as Map<String, dynamic>?);
        failed = false;
      }
      return true;
    } catch (_) {
      if (!_disposed) failed = true;
      return false;
    } finally {
      busy = false;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
