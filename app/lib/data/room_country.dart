class RoomCountry {
  const RoomCountry({
    required this.code,
    required this.nameEn,
    required this.nameAr,
    required this.roomCount,
  });

  final String code;
  final String nameEn;
  final String nameAr;
  final int roomCount;

  factory RoomCountry.fromJson(Map<String, dynamic> json) => RoomCountry(
    code: json['code'] as String,
    nameEn: json['name_en'] as String,
    nameAr: json['name_ar'] as String,
    roomCount: (json['room_count'] as num?)?.toInt() ?? 0,
  );

  String name(String languageCode) => languageCode == 'ar' ? nameAr : nameEn;

  String get flag {
    if (code.length != 2) return '🌐';
    return String.fromCharCodes(
      code.toUpperCase().codeUnits.map((unit) => unit + 127397),
    );
  }
}
