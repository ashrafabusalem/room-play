import 'package:flutter/material.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/app_palette.dart';
import '../../data/room_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/raised_action_button.dart';
import '../auth/auth_controller.dart';
import '../auth/login_screen.dart';
import 'room_screen.dart';

/// Opens a shared room after session restoration or sign in.
class RoomLinkScreen extends StatefulWidget {
  const RoomLinkScreen({super.key, required this.roomId});
  final String roomId;

  @override
  State<RoomLinkScreen> createState() => _RoomLinkScreenState();
}

class _RoomLinkScreenState extends State<RoomLinkScreen> {
  String? _requestedFor;
  bool _busy = false;
  bool _failed = false;
  bool _unavailable = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = AuthScope.of(context);
    if (auth.isRestored &&
        auth.isSignedIn &&
        _requestedFor != auth.publicId &&
        !_busy) {
      _requestedFor = auth.publicId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _open();
      });
    }
  }

  Future<void> _open() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
      _unavailable = false;
    });
    try {
      final auth = AuthScope.of(context);
      final room = await RoomRepository(
        auth.api,
        currentUserId: auth.publicId,
      ).show(widget.roomId);
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => RoomScreen(room: room)),
        );
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _failed = true;
          _unavailable = error.statusCode == 404;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    if (!auth.isRestored) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!auth.isSignedIn) return const LoginScreen();
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.roomShareLink)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _failed
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.meeting_room_outlined,
                      size: 48,
                      color: AppPalette.of(context).textSecondary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _unavailable ? l.roomLinkUnavailable : l.errorNetwork,
                      textAlign: TextAlign.center,
                    ),
                    if (!_unavailable) ...[
                      const SizedBox(height: 18),
                      RaisedActionButton(
                        onPressed: _open,
                        child: Text(l.roomLinkRetry),
                      ),
                    ],
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(l.roomLinkLoading),
                  ],
                ),
        ),
      ),
    );
  }
}
