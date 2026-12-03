/// "Abierto hasta las 20:00" / "Cerrado · abre a las 9:00" from free-text
/// store hours such as "Lun-Sáb 9:00-20:00, Dom 10:00-14:00", the same rules
/// as the web. Returns null when the text cannot be read.
library;

/// Whether a store is open right now and the line that says so.
class OpenStatus {
  const OpenStatus({required this.open, required this.label});

  final bool open;
  final String label;

  @override
  bool operator ==(Object other) =>
      other is OpenStatus && other.open == open && other.label == label;

  @override
  int get hashCode => Object.hash(open, label);

  @override
  String toString() => 'OpenStatus($open, $label)';
}

/// One range of days with the same hours, in minutes since midnight.
class ScheduleBlock {
  const ScheduleBlock({
    required this.days,
    required this.open,
    required this.close,
    required this.openLabel,
    required this.closeLabel,
  });

  /// 0 = Sunday … 6 = Saturday, in the order the range runs.
  final List<int> days;
  final int open;
  final int close;
  final String openLabel;
  final String closeLabel;
}

/// Huauchinango keeps UTC-6 all year: Mexico has had no summer time
/// since 2022, so a fixed offset is the store's clock.
const huauchinangoOffset = Duration(hours: -6);

const _days = {
  'dom': 0,
  'lun': 1,
  'mar': 2,
  'mie': 3,
  'jue': 4,
  'vie': 5,
  'sab': 6,
};

const _accents = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u'};

int? _dayIndex(String text) {
  final plain = text
      .toLowerCase()
      .split('')
      .map((c) => _accents[c] ?? c)
      .join();
  return plain.length < 3 ? null : _days[plain.substring(0, 3)];
}

int _minutes(String time) {
  final parts = time.split(':');
  return int.parse(parts[0]) * 60 +
      (parts.length > 1 ? int.parse(parts[1]) : 0);
}

// Hyphen, en dash or em dash between days and between hours.
final _block = RegExp(
  r'^([A-Za-zÁÉÍÓÚáéíóú]+)(?:\s*[-–—]\s*([A-Za-zÁÉÍÓÚáéíóú]+))?\.?\s+'
  r'(\d{1,2}(?::\d{2})?)\s*[-–—]\s*(\d{1,2}(?::\d{2})?)$',
);

/// The blocks of [text] it could read; unreadable parts are skipped.
List<ScheduleBlock> parseSchedule(String? text) {
  final blocks = <ScheduleBlock>[];
  for (final part in (text ?? '').split(RegExp('[,;]'))) {
    final match = _block.firstMatch(part.trim());
    if (match == null) continue;
    final from = match.group(1)!;
    final a = _dayIndex(from);
    final b = _dayIndex(match.group(2) ?? from);
    if (a == null || b == null) continue;
    final days = <int>[];
    for (var d = a; ; d = (d + 1) % 7) {
      days.add(d);
      if (d == b) break;
    }
    blocks.add(
      ScheduleBlock(
        days: days,
        open: _minutes(match.group(3)!),
        close: _minutes(match.group(4)!),
        openLabel: match.group(3)!,
        closeLabel: match.group(4)!,
      ),
    );
  }
  return blocks;
}

String _pad(String time) => time.contains(':') ? time : '$time:00';

/// Day (0 = Sunday) and minutes since midnight in Huauchinango.
({int day, int minutes}) localClock(DateTime now) {
  final local = now.toUtc().add(huauchinangoOffset);
  return (day: local.weekday % 7, minutes: local.hour * 60 + local.minute);
}

/// Whether the store with hours [text] is open at [now], or null when the
/// hours cannot be read.
OpenStatus? openStatus(String? text, DateTime now) {
  final blocks = parseSchedule(text);
  if (blocks.isEmpty) return null;
  final (:day, :minutes) = localClock(now);
  final today = blocks.where((b) => b.days.contains(day)).toList();
  for (final b in today) {
    if (minutes >= b.open && minutes < b.close) {
      return OpenStatus(
        open: true,
        label: 'Abierto hasta las ${_pad(b.closeLabel)}',
      );
    }
  }
  final later = today.where((b) => minutes < b.open).toList()
    ..sort((x, y) => x.open.compareTo(y.open));
  if (later.isNotEmpty) {
    return OpenStatus(
      open: false,
      label: 'Cerrado · abre a las ${_pad(later.first.openLabel)}',
    );
  }
  return const OpenStatus(open: false, label: 'Cerrado ahora');
}
