/// 1日の振り返り記録
class DailyRecord {
  final int? id;
  final DateTime date;
  final List<int> completedRoutineIds; // 完了したルーティンのID一覧
  final String? diary; // 簡単な日記
  final DateTime createdAt;

  DailyRecord({
    this.id,
    required this.date,
    required this.completedRoutineIds,
    this.diary,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// 日付のみを取得（時刻を除く）
  DateTime get dateOnly => DateTime(date.year, date.month, date.day);

  /// データベース保存用のMap
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': dateOnly.toIso8601String(),
      'completedRoutineIds': completedRoutineIds.join(','),
      'diary': diary,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Mapからレコードを生成
  factory DailyRecord.fromMap(Map<String, dynamic> map) {
    final idsString = map['completedRoutineIds'] as String? ?? '';
    final ids = idsString.isEmpty
        ? <int>[]
        : idsString.split(',').map((e) => int.parse(e)).toList();

    return DailyRecord(
      id: map['id'] as int?,
      date: DateTime.parse(map['date'] as String),
      completedRoutineIds: ids,
      diary: map['diary'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }

  /// コピーを作成
  DailyRecord copyWith({
    int? id,
    DateTime? date,
    List<int>? completedRoutineIds,
    String? diary,
    DateTime? createdAt,
  }) {
    return DailyRecord(
      id: id ?? this.id,
      date: date ?? this.date,
      completedRoutineIds: completedRoutineIds ?? this.completedRoutineIds,
      diary: diary ?? this.diary,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
