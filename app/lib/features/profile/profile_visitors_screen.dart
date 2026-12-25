import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../data/social_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';
import '../auth/auth_controller.dart';
import 'public_profile_screen.dart';

class ProfileVisitorsScreen extends StatefulWidget {
  const ProfileVisitorsScreen({super.key});

  @override
  State<ProfileVisitorsScreen> createState() => _ProfileVisitorsScreenState();
}

class _ProfileVisitorsScreenState extends State<ProfileVisitorsScreen> {
  List<ProfileVisitor> _visitors = const [];
  bool _loading = true;
  bool _failed = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  Future<void> _load() async {
    final repo = SocialRepository(AuthScope.of(context).api);
    try {
      final rows = await repo.visitors();
      if (mounted) {
        setState(() {
          _visitors = rows;
          _failed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.profileVisitors)),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  if (_failed)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: TextButton(
                        onPressed: _load,
                        child: Text(l.errorNetwork),
                      ),
                    ),
                  if (!_failed && _visitors.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        l.profileNoVisitors,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppPalette.of(context).textSecondary,
                        ),
                      ),
                    ),
                  for (final visit in _visitors)
                    ListTile(
                      leading: AvatarCircle(user: visit.user, size: 44),
                      title: Text(
                        visit.user.name,
                        textDirection: directionOf(visit.user.name),
                      ),
                      subtitle: Text(
                        MaterialLocalizations.of(context)
                            .formatMediumDate(visit.viewedAt.toLocal()),
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              PublicProfileScreen(userId: visit.user.id),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
