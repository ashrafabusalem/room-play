/// Public browser link and the route delivered by the native app URL schemes.
class RoomShareLink {
  RoomShareLink._();

  static const origin = 'https://api.roomsplay.com';
  static String forRoom(String roomId) => '$origin/r/$roomId';

  static String? roomIdFromRoute(String? routeName) {
    final uri = Uri.tryParse(routeName ?? '');
    if (uri == null || uri.pathSegments.length != 2) return null;
    if (uri.pathSegments.first != 'r') return null;
    final id = uri.pathSegments.last;
    return RegExp(r'^[1-9][0-9]{5}$').hasMatch(id) ? id : null;
  }
}
