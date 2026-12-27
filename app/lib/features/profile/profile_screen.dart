import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
import 'profile_banner.dart';
import 'profile_edit_dialog.dart';
import 'profile_identity_header.dart';
import 'social_hub_screen.dart';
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
        // Opening with guessed values would show the wrong privacy choice.
        if (_profile == null) await _load();
        if (!mounted) return;
        if (_profile == null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(l.errorNetwork)));
          return;
        }
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => PrivacySafetyScreen(
              messagePrivacy: _profile!.dmPrivacy,
              showOnlineStatus: _profile!.showOnlineStatus,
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

  Future<void> _openSocial(int tab) async {
    await _openPage(SocialHubScreen(initialTab: tab));
    if (mounted) await _load();
  }

  Future<void> _copyId(String id) async {
    await Clipboard.setData(ClipboardData(text: id));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).profileIdCopied)),
      );
    }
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
    final shortcuts = [
      _Shortcut(
        key: const ValueKey('profile-visitors-top'),
        icon: Icons.visibility_rounded,
        color: AppColors.accent,
        label: l.profileVisitors,
        onTap: () => _openPage(const ProfileVisitorsScreen()),
      ),
      _Shortcut(
        key: const ValueKey('profile-my-moments'),
        icon: Icons.auto_awesome_rounded,
        color: AppColors.levelPink,
        label: l.profileMyMoments,
        onTap: canOpen ? () => _openDetails(moments: true) : null,
      ),
      _Shortcut(
        key: const ValueKey('profile-daily-missions'),
        icon: Icons.calendar_month_rounded,
        color: AppColors.success,
        label: l.dailyTitle,
        onTap: () => _openPage(const DailyMissionsScreen()),
      ),
      _Shortcut(
        key: const ValueKey('profile-cosmetics'),
        icon: Icons.filter_frames_rounded,
        color: AppColors.primaryAlt,
        label: l.cosmeticsTitle,
        onTap: () => _openPage(const CosmeticsScreen()),
      ),
      _Shortcut(
        key: const ValueKey('profile-relationships'),
        icon: Icons.favorite_rounded,
        color: AppColors.danger,
        label: l.profileRelationships,
        onTap: canOpen ? _openDetails : null,
      ),
      _Shortcut(
        icon: Icons.emoji_events_rounded,
        color: AppColors.gold,
        label: l.profileAchievements,
        onTap: () => _openPage(const AchievementsScreen()),
      ),
      _Shortcut(
        icon: Icons.leaderboard_rounded,
        color: AppColors.accent,
        label: l.rankingsTitle,
        onTap: () => _openPage(const RankingsScreen()),
      ),
      _Shortcut(
        icon: Icons.local_offer_rounded,
        color: AppColors.warning,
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
                    borderRadius: BorderRadius.circular(24),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      children: [
                        const Positioned.fill(child: ProfileCoverArt()),
                        Material(
                          type: MaterialType.transparency,
                          child: InkWell(
                            key: const ValueKey('profile-open-details'),
                            onTap: canOpen ? _openDetails : null,
                            child: Padding(
                              padding: const EdgeInsetsDirectional.fromSTEB(
                                16,
                                18,
                                10,
                                14,
                              ),
                              child: Row(
                                children: [
                                  DecoratedBox(
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white24,
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(3),
                                      child: AvatarCircle(
                                        user: account,
                                        size: 72,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          displayName,
                                          textDirection: directionOf(
                                            displayName,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 20,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        _LevelPill(level: account.level),
                                        if (id != null)
                                          ProfileIdButton(
                                            key: const ValueKey(
                                              'profile-my-id-copy',
                                            ),
                                            id: id,
                                            color: Colors.white,
                                            onTap: () => _copyId(id),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const _ForwardChevron(color: Colors.white),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  ProfileStatStrip(
                    stats: [
                      (
                        key: const ValueKey('profile-my-following'),
                        value: _profile?.following ?? 0,
                        label: l.profileFollowing,
                        onTap: () => _openSocial(2),
                      ),
                      (
                        key: const ValueKey('profile-my-followers'),
                        value: _profile?.followers ?? 0,
                        label: l.profileFollowers,
                        onTap: () => _openSocial(1),
                      ),
                      (
                        key: const ValueKey('profile-my-friends'),
                        value: _profile?.friends ?? 0,
                        label: l.profileFriends,
                        onTap: () => _openSocial(0),
                      ),
                    ],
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
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 8,
                      ),
                      child: Column(
                        children: [
                          for (var i = 0; i < shortcuts.length; i += 4)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (final item in shortcuts.skip(i).take(4))
                                  Expanded(child: item),
                              ],
                            ),
                        ],
                      ),
                    ),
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

/// Level on the cover, where the themed badge would lose its contrast.
class _LevelPill extends StatelessWidget {
  const _LevelPill({required this.level});
  final int level;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color: Colors.black26,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.bolt_rounded, size: 13, color: AppColors.gold),
        const SizedBox(width: 2),
        Text(
          AppLocalizations.of(context).homeFriendLevel(level),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

/// Material chevrons do not mirror themselves in Arabic.
class _ForwardChevron extends StatelessWidget {
  const _ForwardChevron({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => Icon(
    Directionality.of(context) == TextDirection.rtl
        ? Icons.chevron_left_rounded
        : Icons.chevron_right_rounded,
    size: 20,
    color: color,
  );
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({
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
    final text = Text(
      label,
      textAlign: TextAlign.center,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 11.5,
        height: 1.25,
        fontWeight: FontWeight.w600,
        color: AppPalette.of(context).textPrimary,
      ),
    );
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        child: Column(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color.lerp(color, Colors.white, .22)!, color],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, size: 24, color: Colors.white),
            ),
            const SizedBox(height: 7),
            // A single long word shrinks to fit; it must never split mid-word.
            if (label.contains(' '))
              text
            else
              FittedBox(fit: BoxFit.scaleDown, child: text),
          ],
        ),
      ),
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
                    _ForwardChevron(color: AppPalette.of(context).textTertiary),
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
