/// 臨時休日（ユーザーが設定する特別な休日）
class CustomHoliday {
  final int? id;
  final DateTime date;
  final String? note; // メモ（例: 「有給休暇」など）

  const CustomHoliday({this.id, required this.date, this.note});

  /// 日付のみを取得
  DateTime get dateOnly => DateTime(date.year, date.month, date.day);

  /// データベース保存用のMap
  Map<String, dynamic> toMap() {
    return {'id': id, 'date': dateOnly.toIso8601String(), 'note': note};
  }

  /// Mapから生成
  factory CustomHoliday.fromMap(Map<String, dynamic> map) {
    return CustomHoliday(
      id: map['id'] as int?,
      date: DateTime.parse(map['date'] as String),
      note: map['note'] as String?,
    );
  }

  /// コピーを作成
  CustomHoliday copyWith({int? id, DateTime? date, String? note}) {
    return CustomHoliday(
      id: id ?? this.id,
      date: date ?? this.date,
      note: note ?? this.note,
    );
  }
}
