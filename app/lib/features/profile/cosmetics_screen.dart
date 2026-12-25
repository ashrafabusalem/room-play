import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/engagement_repository.dart';
import '../../data/models.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../auth/auth_controller.dart';

class CosmeticsScreen extends StatefulWidget {
  const CosmeticsScreen({super.key});
  @override
  State<CosmeticsScreen> createState() => _CosmeticsScreenState();
}

class _CosmeticsScreenState extends State<CosmeticsScreen> {
  EngagementRepository? _repository;
  CosmeticFeed? _feed;
  bool _error = false, _saving = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_repository != null) return;
    final auth = AuthScope.of(context);
    _repository = EngagementRepository(auth.api, userId: auth.publicId);
    _load();
  }

  Future<void> _load() async {
    try {
      final feed = await _repository!.cosmetics();
      if (mounted) {
        setState(() {
          _feed = feed;
          _error = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  Future<void> _equip(String? key) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final feed = key == null
          ? await _repository!.clearFrame()
          : await _repository!.equip(key);
      if (!mounted) return;
      setState(() => _feed = feed);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).cosmeticsSaved)),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorNetwork)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return Scaffold(
      appBar: AppBar(title: Text(l.cosmeticsTitle)),
      body: _feed == null && !_error
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    l.cosmeticsSubtitle,
                    style: TextStyle(color: p.textSecondary),
                  ),
                  const SizedBox(height: 20),
                  if (_error) ...[
                    Text(l.errorNetwork),
                    TextButton(
                      onPressed: _load,
                      child: Text(l.engagementRetry),
                    ),
                  ],
                  if (_feed != null) ...[
                    if (_feed!.equipped != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: OutlinedButton.icon(
                          onPressed: _saving ? null : () => _equip(null),
                          icon: const Icon(Icons.remove_circle_outline),
                          label: Text(l.cosmeticsRemove),
                        ),
                      ),
                    if (_feed!.items.isEmpty) Text(l.cosmeticsEmpty),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final width = (constraints.maxWidth - 12) / 2;
                        return Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            for (final item in _feed!.items)
                              SizedBox(
                                width: width,
                                child: Container(
                                  key: ValueKey('cosmetic-${item.key}'),
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: p.surfaceAlt,
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(
                                      color: item.key == _feed!.equipped
                                          ? AppColors.primary
                                          : p.surfaceHigh,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      AvatarCircle(
                                        user: AppUser(
                                          id: 'cosmetic-preview-${item.key}',
                                          name:
                                              AuthScope.of(context).name ??
                                              'RP',
                                          avatarFrame: item.style,
                                        ),
                                        size: 72,
                                      ),
                                      const SizedBox(height: 14),
                                      Text(
                                        ar ? item.nameAr : item.nameEn,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        switch (item.metric) {
                                          'check_ins' => l.cosmeticsCheckIns,
                                          'games' => l.cosmeticsGames,
                                          _ => l.cosmeticsFriends,
                                        },
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: p.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                      Text(
                                        '${item.progress} / ${item.target}',
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(
                                          color: p.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      SizedBox(
                                        width: double.infinity,
                                        child: FilledButton(
                                          onPressed:
                                              !_saving &&
                                                  item.available &&
                                                  item.key != _feed!.equipped
                                              ? () => _equip(item.key)
                                              : null,
                                          child: Text(
                                            item.key == _feed!.equipped
                                                ? l.cosmeticsEquipped
                                                : item.available
                                                ? l.cosmeticsEquip
                                                : l.cosmeticsLocked,
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
