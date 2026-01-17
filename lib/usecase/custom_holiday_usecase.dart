import '../model/custom_holiday.dart';
import '../repository/custom_holiday_repository.dart';

/// カスタム休日関連のユースケース
class CustomHolidayUsecase {
  final CustomHolidayRepository _customHolidayRepository;

  CustomHolidayUsecase({CustomHolidayRepository? customHolidayRepository})
    : _customHolidayRepository =
          customHolidayRepository ?? CustomHolidayRepository();

  /// すべてのカスタム休日を取得
  Future<List<CustomHoliday>> getAllHolidays() async {
    return _customHolidayRepository.getAll();
  }

  /// カスタム休日を追加
  Future<void> addHoliday(DateTime date, {String? note}) async {
    final holiday = CustomHoliday(date: date, note: note);
    await _customHolidayRepository.insert(holiday);
  }

  /// カスタム休日を削除
  Future<void> removeHoliday(DateTime date) async {
    await _customHolidayRepository.deleteByDate(date);
  }

  /// 日付がカスタム休日かどうか
  Future<bool> isCustomHoliday(DateTime date) async {
    return _customHolidayRepository.isHoliday(date);
  }
}
