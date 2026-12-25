import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/room_country.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/common.dart';

Future<RoomCountry?> showRoomCountryPicker(
  BuildContext context,
  List<RoomCountry> countries, {
  bool availableOnly = false,
  bool showCounts = false,
  String? selectedCode,
}) => showModalBottomSheet<RoomCountry>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: AppPalette.of(context).bgElevated,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder: (sheetContext) => AnimatedPadding(
    duration: const Duration(milliseconds: 150),
    curve: Curves.easeOut,
    padding: EdgeInsets.only(
      bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
    ),
    child: _CountryPicker(
      countries: countries,
      availableOnly: availableOnly,
      showCounts: showCounts,
      selectedCode: selectedCode,
    ),
  ),
);

class _CountryPicker extends StatefulWidget {
  const _CountryPicker({
    required this.countries,
    required this.availableOnly,
    required this.showCounts,
    required this.selectedCode,
  });
  final List<RoomCountry> countries;
  final bool availableOnly;
  final bool showCounts;
  final String? selectedCode;

  @override
  State<_CountryPicker> createState() => _CountryPickerState();
}

class _CountryPickerState extends State<_CountryPicker> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final query = _search.text.trim().toLowerCase();
    final countries =
        widget.countries
            .where(
              (country) =>
                  (!widget.availableOnly || country.roomCount > 0) &&
                  (query.isEmpty ||
                      country.code.toLowerCase().contains(query) ||
                      country.nameEn.toLowerCase().contains(query) ||
                      country.nameAr.contains(query)),
            )
            .toList()
          ..sort((a, b) {
            if (a.code == widget.selectedCode) return -1;
            if (b.code == widget.selectedCode) return 1;
            return a.name(language).compareTo(b.name(language));
          });
    return SizedBox(
      height:
          MediaQuery.sizeOf(context).height -
          MediaQuery.paddingOf(context).top -
          MediaQuery.viewInsetsOf(context).bottom,
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: AppPalette.of(context).textTertiary,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l.roomsChooseCountry,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                  tooltip: l.commonCancel,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _search,
              textDirection: directionOf(
                _search.text.isEmpty ? l.roomsSearchCountries : _search.text,
              ),
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: l.roomsSearchCountries,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: countries.isEmpty
                ? Center(child: Text(l.roomsNoCountries))
                : ListView.builder(
                    itemCount: countries.length,
                    itemBuilder: (context, index) {
                      final country = countries[index];
                      final name = country.name(language);
                      final selected = country.code == widget.selectedCode;
                      return Material(
                        color: selected
                            ? AppPalette.of(context).surfaceHigh
                            : Colors.transparent,
                        child: InkWell(
                          onTap: () => Navigator.pop(context, country),
                          child: Padding(
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              20,
                              11,
                              20,
                              11,
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 42,
                                  child: Text(
                                    country.flag,
                                    style: const TextStyle(
                                      fontSize: 27,
                                      fontFamilyFallback: [
                                        'Noto Color Emoji',
                                        'Segoe UI Emoji',
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    name,
                                    textDirection: directionOf(name),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 15),
                                  ),
                                ),
                                if (widget.showCounts) ...[
                                  const SizedBox(width: 8),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        l.roomsCountLabel,
                                        style: TextStyle(
                                          color: AppPalette.of(context)
                                              .textSecondary,
                                          fontSize: 11,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${country.roomCount}',
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(
                                          color: AppPalette.of(context)
                                              .textSecondary,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                if (selected) ...[
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    color: AppColors.primary,
                                    size: 20,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
