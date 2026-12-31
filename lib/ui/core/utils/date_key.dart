/// Utility helpers for local calendar dates represented as `YYYY-MM-DD`.
///
/// Storing pure calendar keys prevents timezone and midnight-offset bugs.
class DateKey {
  const DateKey._();

  static const List<String> _monthsFull = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _monthsShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _weekdaysFull = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const List<String> weekdaysShort = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  /// Formats a local [DateTime] into `YYYY-MM-DD`.
  static String fromDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Returns today's date key in local time.
  static String today([DateTime? now]) {
    final current = now ?? DateTime.now();
    return fromDate(DateTime(current.year, current.month, current.day));
  }

  /// Parses a `YYYY-MM-DD` string into a local midnight [DateTime].
  static DateTime parse(String key) {
    final parts = key.split('-');
    if (parts.length != 3) {
      throw FormatException('Format dateKey tidak valid: $key');
    }
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final day = int.parse(parts[2]);
    return DateTime(year, month, day);
  }

  /// Normalizes a [DateTime] to local midnight.
  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Shifts a date key by [days] calendar days safely using calendar arithmetic.
  static String addDays(String key, int days) {
    final date = parse(key);
    return fromDate(DateTime(date.year, date.month, date.day + days));
  }

  /// Number of calendar days in the given [year] and [month] (1..12).
  static int daysInMonth(int year, int month) =>
      DateTime(year, month + 1, 0).day;

  /// Returns `true` if [date] is strictly after [reference] by calendar day.
  static bool isFuture(DateTime date, [DateTime? reference]) {
    final ref = dateOnly(reference ?? DateTime.now());
    return dateOnly(date).isAfter(ref);
  }

  /// Returns `true` if two [DateTime] values fall on the same local day.
  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Formats month and year in Indonesian, e.g. `Desember 2026`.
  static String formatMonthYear(int year, int month) =>
      '${_monthsFull[month - 1]} $year';

  /// Formats a full Indonesian date, e.g. `Kamis, 31 Desember 2026`.
  static String formatFullDate(DateTime date) {
    final weekday = _weekdaysFull[date.weekday - 1];
    final month = _monthsFull[date.month - 1];
    return '$weekday, ${date.day} $month ${date.year}';
  }

  /// Formats a compact Indonesian date, e.g. `31 Des 2026`.
  static String formatShortDate(DateTime date) =>
      '${date.day} ${_monthsShort[date.month - 1]} ${date.year}';

  /// Formats hour and minute as `HH:mm`.
  static String formatTime(int hour, int minute) =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}
