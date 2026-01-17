import 'day_type.dart';

/// ルーティン（毎日やること）のモデル
class Routine {
  final int? id;
  final String title;
  final String? description;
  final int hour; // 0-23
  final int minute; // 0-59
  final DayType dayType;
  final bool isActive;
  final int notifyMinutesBefore; // 何分前に通知するか（0なら通知なし）
  final DateTime createdAt;

  const Routine({
    this.id,
    required this.title,
    this.description,
    required this.hour,
    required this.minute,
    required this.dayType,
    this.isActive = true,
    this.notifyMinutesBefore = 5,
    required this.createdAt,
  });

  /// 表示用の時間文字列（例: 07:30）
  String get timeString {
    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }

  /// 分単位での時間を取得（ソート用）
  int get totalMinutes => hour * 60 + minute;

  /// データベース保存用のMap
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'hour': hour,
      'minute': minute,
      'dayType': dayType.index,
      'isActive': isActive ? 1 : 0,
      'notifyMinutesBefore': notifyMinutesBefore,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// MapからRoutineを生成
  factory Routine.fromMap(Map<String, dynamic> map) {
    return Routine(
      id: map['id'] as int?,
      title: map['title'] as String,
      description: map['description'] as String?,
      hour: map['hour'] as int,
      minute: map['minute'] as int,
      dayType: DayType.values[map['dayType'] as int],
      isActive: (map['isActive'] as int) == 1,
      notifyMinutesBefore: map['notifyMinutesBefore'] as int? ?? 5,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }

  /// コピーを作成（一部変更可能）
  Routine copyWith({
    int? id,
    String? title,
    String? description,
    int? hour,
    int? minute,
    DayType? dayType,
    bool? isActive,
    int? notifyMinutesBefore,
    DateTime? createdAt,
  }) {
    return Routine(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      dayType: dayType ?? this.dayType,
      isActive: isActive ?? this.isActive,
      notifyMinutesBefore: notifyMinutesBefore ?? this.notifyMinutesBefore,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Routine && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
