import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../widgets/common.dart';
import '../../widgets/blurred_network_image.dart';
import '../auth/auth_controller.dart';
import 'home_links.dart';

/// Only scheduled, currently visible promotions from the admin content feed.
/// Browsing never purchases anything or awards gold.
class OffersScreen extends StatefulWidget {
  const OffersScreen({super.key});
  @override
  State<OffersScreen> createState() => _OffersScreenState();
}

class _OffersScreenState extends State<OffersScreen> {
  List<Map<String, dynamic>>? _offers;
  String? _locale;
  bool _error = false;
  int _generation = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context).languageCode;
    if (_locale == locale) return;
    _locale = locale;
    _load();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _error = false;
    });
    try {
      final result = await AuthScope.of(context).api.get('/content');
      final raw = result['offers'];
      if (raw is! List) throw const FormatException('Missing offers');
      final offers = raw.whereType<Map<String, dynamic>>().toList();
      if (mounted && generation == _generation) {
        setState(() => _offers = offers);
      }
    } catch (_) {
      if (mounted && generation == _generation) setState(() => _error = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.homeOffersTitle)),
      body: _error
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l.homeOffersError),
                  TextButton(onPressed: _load, child: Text(l.boardGameRetry)),
                ],
              ),
            )
          : _offers == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: [
                  if (_offers!.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 60),
                      child: Text(
                        l.homeOffersEmpty,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  for (final offer in _offers!)
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (offer['image_url'] case final String imageUrl)
                            BlurredNetworkImage(
                              url: imageUrl,
                              height: 180,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              error: const BlurredImagePlaceholder(),
                            ),
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  offer['title'] as String? ?? '',
                                  textDirection: directionOf(
                                    offer['title'] as String? ?? '',
                                  ),
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  offer['description'] as String? ?? '',
                                  textDirection: directionOf(
                                    offer['description'] as String? ?? '',
                                  ),
                                ),
                                if (homeWebUri(
                                      offer['action_value'] as String?,
                                    ) !=
                                    null)
                                  TextButton(
                                    onPressed: () => openHomeUrl(
                                      context,
                                      offer['action_value'] as String?,
                                    ),
                                    child: Text(l.homeOpenOffer),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
