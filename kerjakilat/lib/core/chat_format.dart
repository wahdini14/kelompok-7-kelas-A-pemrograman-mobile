// Format waktu untuk fitur chat.

const List<String> _monthsShort = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _twoDigits(int n) => n.toString().padLeft(2, '0');

/// Jam pesan, contoh: "14.02".
String formatClock(DateTime time) =>
    '${_twoDigits(time.hour)}.${_twoDigits(time.minute)}';

/// Waktu di daftar Pesan: "14.02" (hari ini), "Kemarin", atau "18 Nov".
String formatChatListTime(DateTime time) {
  final now = DateTime.now();
  if (_sameDay(time, now)) return formatClock(time);
  if (_sameDay(time, now.subtract(const Duration(days: 1)))) return 'Kemarin';
  return '${time.day} ${_monthsShort[time.month - 1]}';
}

/// Pemisah tanggal di Ruang Chat: "Hari ini", "Kemarin", atau "18 Nov 2026".
String formatChatDay(DateTime time) {
  final now = DateTime.now();
  if (_sameDay(time, now)) return 'Hari ini';
  if (_sameDay(time, now.subtract(const Duration(days: 1)))) return 'Kemarin';
  return '${time.day} ${_monthsShort[time.month - 1]} ${time.year}';
}

/// true jika [a] dan [b] berada di hari yang sama.
bool isSameDay(DateTime a, DateTime b) => _sameDay(a, b);
