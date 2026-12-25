/// One layout definition for both the selection preview and the actual room.
int roomSeatColumns(int count) => switch (count) {
  4 => 4,
  6 => 3,
  8 => 4,
  10 => 5,
  _ => count.clamp(1, 5),
};

List<int> roomSeatRowSizes(int count, {String type = 'normal'}) {
  if (count <= 0) return const [];
  final rows = <int>[];
  var remaining = count;
  if (type == 'courtroom') {
    for (final available in [1, 2, 2, 1]) {
      if (remaining <= 0) break;
      rows.add(remaining.clamp(1, available));
      remaining -= rows.last;
    }
  }
  if (type == 'wedding') {
    rows.add(count.clamp(1, 2));
    remaining -= rows.first;
  }
  final columns = type == 'normal' ? roomSeatColumns(count) : 4;
  while (remaining > 0) {
    final size = remaining.clamp(1, columns);
    rows.add(size);
    remaining -= size;
  }
  return rows;
}

int roomSeatRows(int count, {String type = 'normal'}) =>
    roomSeatRowSizes(count, type: type).length;
