import '../model/day_type.dart';
import '../repository/custom_holiday_repository.dart';

/// 日付関連のヘルパーサービス
class DateService {
  final CustomHolidayRepository _customHolidayRepository;

  DateService({CustomHolidayRepository? customHolidayRepository})
    : _customHolidayRepository =
          customHolidayRepository ?? CustomHolidayRepository();

  /// 日本の祝日（固定祝日）
  static const Map<String, String> fixedHolidays = {
    '01-01': '元日',
    '02-11': '建国記念の日',
    '02-23': '天皇誕生日',
    '04-29': '昭和の日',
    '05-03': '憲法記念日',
    '05-04': 'みどりの日',
    '05-05': 'こどもの日',
    '08-11': '山の日',
    '11-03': '文化の日',
    '11-23': '勤労感謝の日',
  };

  /// 日付が週末（土・日）かどうか
  static bool isWeekend(DateTime date) {
    return date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;
  }

  /// 日付が固定祝日かどうか
  static bool isFixedHoliday(DateTime date) {
    final key =
        '${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    return fixedHolidays.containsKey(key);
  }

  /// 春分の日の計算（簡略版）
  static DateTime springEquinox(int year) {
    final day = (20.8431 + 0.242194 * (year - 1980) - ((year - 1980) ~/ 4))
        .floor();
    return DateTime(year, 3, day);
  }

  /// 秋分の日の計算（簡略版）
  static DateTime autumnEquinox(int year) {
    final day = (23.2488 + 0.242194 * (year - 1980) - ((year - 1980) ~/ 4))
        .floor();
    return DateTime(year, 9, day);
  }

  /// ハッピーマンデー（第n月曜日）
  static DateTime nthMonday(int year, int month, int n) {
    final firstDay = DateTime(year, month, 1);
    final firstMonday = firstDay.add(
      Duration(days: (8 - firstDay.weekday) % 7),
    );
    return firstMonday.add(Duration(days: 7 * (n - 1)));
  }

  /// 日付が移動祝日かどうか
  static bool isMovableHoliday(DateTime date) {
    final year = date.year;

    // 成人の日（1月第2月曜日）
    if (date == nthMonday(year, 1, 2)) return true;

    // 海の日（7月第3月曜日）
    if (date == nthMonday(year, 7, 3)) return true;

    // 敬老の日（9月第3月曜日）
    if (date == nthMonday(year, 9, 3)) return true;

    // スポーツの日（10月第2月曜日）
    if (date == nthMonday(year, 10, 2)) return true;

    // 春分の日
    if (date.month == 3 && date.day == springEquinox(year).day) return true;

    // 秋分の日
    if (date.month == 9 && date.day == autumnEquinox(year).day) return true;

    return false;
  }

  /// 振替休日かどうか（祝日が日曜の場合、翌日が振替休日）
  static bool isSubstituteHoliday(DateTime date) {
    final yesterday = date.subtract(const Duration(days: 1));
    if (yesterday.weekday == DateTime.sunday &&
        (isFixedHoliday(yesterday) || isMovableHoliday(yesterday))) {
      return true;
    }
    return false;
  }

  /// 日付が祝日（固定・移動・振替）かどうか
  static bool isNationalHoliday(DateTime date) {
    return isFixedHoliday(date) ||
        isMovableHoliday(date) ||
        isSubstituteHoliday(date);
  }

  /// 日付が休日（土日祝）かどうか
  static bool isHoliday(DateTime date) {
    return isWeekend(date) || isNationalHoliday(date);
  }

  /// 日付が休日（土日祝＋カスタム休日）かどうか
  Future<bool> isHolidayWithCustom(DateTime date) async {
    if (isHoliday(date)) return true;
    return await _customHolidayRepository.isHoliday(date);
  }

  /// 今日適用されるべき日タイプを取得
  Future<DayType> getTodaysDayType() async {
    return getDayType(DateTime.now());
  }

  /// 指定日の日タイプを取得
  Future<DayType> getDayType(DateTime date) async {
    final isHol = await isHolidayWithCustom(date);
    return isHol ? DayType.holiday : DayType.weekday;
  }

  /// 曜日名を取得
  static String getWeekdayName(DateTime date) {
    const weekdays = ['月', '火', '水', '木', '金', '土', '日'];
    return weekdays[date.weekday - 1];
  }

  /// 日付をフォーマット
  static String formatDate(DateTime date) {
    return '${date.year}/${date.month}/${date.day}(${getWeekdayName(date)})';
  }

  /// 日付のみを比較（時刻を無視）
  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
