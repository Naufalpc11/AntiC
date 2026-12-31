/// A single day marked as passed by the user.
class DailyLog {
  const DailyLog({
    required this.dateKey,
    required this.passedAt,
    this.note,
  });

  /// Local calendar date key in `YYYY-MM-DD` format.
  final String dateKey;

  /// Local ISO-8601 timestamp recorded when the user marked the day.
  final DateTime passedAt;

  /// Optional future note column.
  final String? note;

  Map<String, Object?> toMap() => {
    'date_key': dateKey,
    'passed_at': passedAt.toIso8601String(),
    'note': note,
  };

  factory DailyLog.fromMap(Map<String, Object?> map) => DailyLog(
    dateKey: map['date_key']! as String,
    passedAt: DateTime.parse(map['passed_at']! as String),
    note: map['note'] as String?,
  );
}
