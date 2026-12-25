import 'package:flutter/material.dart';

import '../../core/locale/locale_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/appearance_controller.dart';
import '../../core/theme/appearance_settings_screen.dart';
import '../../data/models.dart';
import '../../data/social_repository.dart';
import '../../data/wallet_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../auth/auth_controller.dart';
import 'privacy_safety_screen.dart';
import 'wallet_screen.dart';
import 'achievements_screen.dart';
import 'daily_missions_screen.dart';
import 'cosmetics_screen.dart';
import 'profile_visitors_screen.dart';
import 'profile_edit_dialog.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';
import '../home/offers_screen.dart';
import '../rankings/rankings_screen.dart';
import 'public_profile_screen.dart';

/// Private account shortcuts. The identity card opens the full personal profile.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  SocialProfile? _profile;
  bool _loading = false;
  int? _balance;
  int _balanceRevision = 0;

  @override
  void initState() {
    super.initState();
    WalletRepository.balanceChanges.addListener(_balanceChanged);
  }

  void _balanceChanged() {
    final update = WalletRepository.balanceChanges.value;
    if (!mounted ||
        update == null ||
        update.userId != AuthScope.of(context).publicId) {
      return;
    }
    setState(() {
      _balance = update.balance;
      _balanceRevision++;
    });
  }

  @override
  void dispose() {
    WalletRepository.balanceChanges.removeListener(_balanceChanged);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_profile == null && !_loading) _load();
  }

  Future<void> _load() async {
    final auth = AuthScope.of(context);
    if (auth.publicId == null || _loading) return;
    setState(() => _loading = true);
    final repository = SocialRepository(auth.api);
    final revision = _balanceRevision;
    try {
      final profile = await repository.profile(auth.publicId!);
      if (mounted) {
        setState(() {
          _profile = profile;
          if (revision == _balanceRevision) _balance = profile.coinBalance;
        });
      }
    } catch (_) {
      // Preserve the last confirmed account information while offline.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit() async {
    final profile = _profile;
    if (profile == null) {
      await _openDetails();
      return;
    }
    final saved = await showProfileEditDialog(context, profile);
    if (saved == true && mounted) await _load();
  }

  Future<void> _openSettings() async {
    final l = AppLocalizations.of(context);
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * .8,
          ),
          child: SingleChildScrollView(
            key: const ValueKey('profile-settings-list'),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l.profileSettingsTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                _MenuGroup(
                  items: [
                    (
                      Icons.edit_outlined,
                      l.profileEdit,
                      null,
                      () => Navigator.pop(sheetContext, 'edit'),
                    ),
                    if (AppearanceScope.maybeOf(context) != null)
                      (
                        Icons.palette_outlined,
                        l.appearanceTitle,
                        null,
                        () => Navigator.pop(sheetContext, 'appearance'),
                      ),
                    (
                      Icons.language_rounded,
                      l.profileLanguage,
                      _currentLanguageLabel(context, l),
                      () => Navigator.pop(sheetContext, 'language'),
                    ),
                    (
                      Icons.account_balance_wallet_outlined,
                      l.profileWallet,
                      null,
                      () => Navigator.pop(sheetContext, 'wallet'),
                    ),
                    (
                      Icons.emoji_events_outlined,
                      l.profileAchievements,
                      null,
                      () => Navigator.pop(sheetContext, 'achievements'),
                    ),
                    (
                      Icons.shield_outlined,
                      l.privacySafetyTitle,
                      null,
                      () => Navigator.pop(sheetContext, 'privacy'),
                    ),
                    (
                      Icons.logout_rounded,
                      l.authSignOut,
                      null,
                      () => Navigator.pop(sheetContext, 'logout'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
    if (!mounted) return;
    switch (action) {
      case 'edit':
        await _edit();
      case 'appearance':
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => const AppearanceSettingsScreen(),
          ),
        );
      case 'language':
        _openLanguagePicker(context);
      case 'wallet':
        await Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const WalletScreen()),
        );
      case 'achievements':
        await Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const AchievementsScreen()),
        );
      case 'privacy':
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => PrivacySafetyScreen(
              messagePrivacy: _profile?.dmPrivacy ?? 'everyone',
              showOnlineStatus: _profile?.showOnlineStatus ?? true,
            ),
          ),
        );
        if (mounted) await _load();
      case 'logout':
        await AuthScope.of(context).signOut();
    }
  }

  Future<void> _openDetails({bool moments = false}) async {
    final id = AuthScope.of(context).publicId;
    if (id == null) return;
    await _openPage(PublicProfileScreen(userId: id, initialMoments: moments));
    if (mounted) await _load();
  }

  Future<void> _openPage(Widget page) =>
      Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final auth = AuthScope.of(context);
    final palette = AppPalette.of(context);
    final id = auth.publicId;
    final name = (_profile?.name ?? auth.name)?.trim();
    final displayName = name?.isNotEmpty == true ? name! : l.navProfile;
    final canOpen = id != null;
    final account = AppUser(
      id: id ?? '',
      name: displayName,
      level: _profile?.level ?? auth.level,
      isMe: true,
      avatarUrl: _profile?.avatarUrl,
      avatarFrame: _profile?.avatarFrame,
    );
    final accountActions = [
      _AccountAction(
        key: const ValueKey('profile-visitors-top'),
        icon: Icons.visibility_outlined,
        color: AppColors.accent,
        label: l.profileVisitors,
        onTap: () => _openPage(const ProfileVisitorsScreen()),
      ),
      _AccountAction(
        key: const ValueKey('profile-my-moments'),
        icon: Icons.auto_awesome_outlined,
        color: AppColors.levelPink,
        label: l.profileMyMoments,
        onTap: canOpen ? () => _openDetails(moments: true) : null,
      ),
      _AccountAction(
        key: const ValueKey('profile-relationships'),
        icon: Icons.favorite_border_rounded,
        color: AppColors.primaryAlt,
        label: l.profileRelationships,
        onTap: canOpen ? _openDetails : null,
      ),
    ];
    final activityActions = [
      _AccountAction(
        icon: Icons.emoji_events_outlined,
        color: AppColors.warning,
        label: l.profileAchievements,
        onTap: () => _openPage(const AchievementsScreen()),
      ),
      _AccountAction(
        icon: Icons.leaderboard_outlined,
        color: AppColors.accent,
        label: l.rankingsTitle,
        onTap: () => _openPage(const RankingsScreen()),
      ),
      _AccountAction(
        icon: Icons.local_offer_outlined,
        color: AppColors.levelPink,
        label: l.homeOffersTitle,
        onTap: () => _openPage(const OffersScreen()),
      ),
    ];

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l.profileTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  key: const ValueKey('profile-settings'),
                  tooltip: l.profileSettingsTitle,
                  onPressed: _openSettings,
                  icon: const Icon(Icons.settings_outlined),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 28),
                children: [
                  Material(
                    color: AppColors.heroFrom,
                    borderRadius: BorderRadius.circular(22),
                    clipBehavior: Clip.antiAlias,
                    child: Ink(
                      decoration: const BoxDecoration(
                        gradient: AppColors.heroGradient,
                      ),
                      child: InkWell(
                        key: const ValueKey('profile-open-details'),
                        onTap: canOpen ? _openDetails : null,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white54),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(3),
                                  child: AvatarCircle(user: account, size: 58),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      displayName,
                                      textDirection: directionOf(displayName),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    LevelBadge(level: account.level),
                                    const SizedBox(height: 4),
                                    Text(
                                      l.profileOpenDetails,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _CoinCard(
                    balance: _balance ?? _profile?.coinBalance ?? 0,
                    onOpen: () => _openPage(const WalletScreen()),
                  ),
                  const SizedBox(height: 12),
                  Material(
                    color: palette.surface,
                    clipBehavior: Clip.antiAlias,
                    borderRadius: BorderRadius.circular(20),
                    child: Column(children: accountActions),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _ProfileShortcut(
                          key: const ValueKey('profile-daily-missions'),
                          icon: Icons.calendar_month_rounded,
                          label: l.dailyTitle,
                          onTap: () => _openPage(const DailyMissionsScreen()),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ProfileShortcut(
                          key: const ValueKey('profile-cosmetics'),
                          icon: Icons.auto_awesome_rounded,
                          label: l.cosmeticsTitle,
                          onTap: () => _openPage(const CosmeticsScreen()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Material(
                    color: palette.surface,
                    clipBehavior: Clip.antiAlias,
                    borderRadius: BorderRadius.circular(20),
                    child: Column(children: activityActions),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _currentLanguageLabel(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final controller = LocaleScope.of(context);
    if (controller.followsSystem) return l10n.languageSystemDefault;
    return languageNameFor(controller.locale!);
  }

  static void _openLanguagePicker(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => const LanguagePickerSheet(),
    );
  }
}

/// Lists every locale that has an ARB file, plus "follow the system".
///
/// Nothing here is hardcoded per language — add an ARB file, run
/// `flutter gen-l10n`, and the new language appears in this list on its own.
class LanguagePickerSheet extends StatelessWidget {
  const LanguagePickerSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = LocaleScope.of(context);

    // Material, not a decorated Container: the rows are ListTiles and paint
    // their ink on the nearest Material ancestor.
    return Material(
      color: AppPalette.of(context).bgElevated,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 12, 0, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppPalette.of(context).textTertiary,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.languagePickerTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            _LanguageTile(
              label: l10n.languageSystemDefault,
              selected: controller.followsSystem,
              onTap: () {
                controller.setLocale(null);
                Navigator.of(context).pop();
              },
            ),
            for (final locale in LocaleController.supported)
              _LanguageTile(
                // Each language names itself, so it stays readable to the person
                // looking for it even when the UI is in a language they cannot
                // read.
                label: languageNameFor(locale),
                selected:
                    !controller.followsSystem &&
                    controller.locale!.languageCode == locale.languageCode,
                onTap: () {
                  controller.setLocale(locale);
                  Navigator.of(context).pop();
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      title: Text(
        label,
        style: TextStyle(
          fontFamily: kFontFamily,
          fontFamilyFallback: kFontFallback,
          fontSize: 15,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: selected
              ? AppPalette.of(context).textPrimary
              : AppPalette.of(context).textSecondary,
        ),
      ),
      trailing: selected
          ? const Icon(Icons.check_rounded, color: AppColors.accent, size: 20)
          : null,
    );
  }
}

class _ProfileShortcut extends StatelessWidget {
  const _ProfileShortcut({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppPalette.of(context).surface,
    borderRadius: BorderRadius.circular(18),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 23, color: AppColors.primary),
            const SizedBox(height: 10),
            Text(label, style: Theme.of(context).textTheme.labelLarge),
          ],
        ),
      ),
    ),
  );
}

class _AccountAction extends StatelessWidget {
  const _AccountAction({
    super.key,
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ListTile(
      minTileHeight: 56,
      leading: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: color.withValues(alpha: palette.light ? .15 : .24),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(
          icon,
          size: 19,
          color: palette.light ? AppColors.heroFrom : color,
        ),
      ),
      title: Text(label, style: Theme.of(context).textTheme.titleSmall),
      trailing: Icon(
        Icons.chevron_right_rounded,
        size: 20,
        color: palette.textSecondary,
      ),
      onTap: onTap,
    );
  }
}

class _CoinCard extends StatelessWidget {
  const _CoinCard({required this.balance, required this.onOpen});
  final int balance;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: EdgeInsets.zero,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.surface, AppColors.createCardFrom],
          ),
          borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        ),
        child: Row(
          children: [
            const Icon(Icons.stars_rounded, color: AppColors.gold, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _format(balance),
                    key: const ValueKey('profile-gold-balance'),
                    style: const TextStyle(
                      fontFamily: kFontFamily,
                      fontFamilyFallback: kFontFallback,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    l10n.profileCoinBalance,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: Colors.white.withValues(alpha: .8)),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilledButton(
              onPressed: onOpen,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.gold,
                foregroundColor: AppColors.surface,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(l10n.profileTopUp),
            ),
          ],
        ),
      ),
    );
  }

  static String _format(int value) {
    final digits = value.toString();
    final parts = <String>[];
    for (var end = digits.length; end > 0; end -= 3) {
      parts.insert(0, digits.substring(end > 3 ? end - 3 : 0, end));
    }
    return parts.join(',');
  }
}

class _MenuGroup extends StatelessWidget {
  const _MenuGroup({required this.items});

  /// (icon, label, trailing value, tap handler)
  final List<(IconData, String, String?, VoidCallback?)> items;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.gutter),
      // Material, not a plain Container: ListTile paints its ink splash on the
      // nearest Material ancestor, so a DecoratedBox would swallow it.
      child: Material(
        color: AppPalette.of(context).surface,
        borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  indent: 52,
                  color: AppPalette.of(context).divider,
                ),
              ListTile(
                leading: Icon(
                  items[i].$1,
                  size: 20,
                  color: AppPalette.of(context).textSecondary,
                ),
                title: Text(
                  items[i].$2,
                  style: TextStyle(
                    fontFamily: kFontFamily,
                    fontFamilyFallback: kFontFallback,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppPalette.of(context).textPrimary,
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (items[i].$3 != null)
                      Text(
                        items[i].$3!,
                        style: TextStyle(
                          fontFamily: kFontFamily,
                          fontFamilyFallback: kFontFallback,
                          fontSize: 13,
                          color: AppPalette.of(context).textSecondary,
                        ),
                      ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: AppPalette.of(context).textTertiary,
                    ),
                  ],
                ),
                onTap: items[i].$4 ?? () {},
              ),
            ],
          ],
        ),
      ),
    );
  }
}
