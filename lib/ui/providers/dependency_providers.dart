import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../repository/routine_repository.dart';
import '../../repository/daily_record_repository.dart';
import '../../repository/custom_holiday_repository.dart';
import '../../service/notification_service.dart';
import '../../service/date_service.dart';
import '../../usecase/routine_usecase.dart';
import '../../usecase/reflection_usecase.dart';
import '../../usecase/stats_usecase.dart';
import '../../usecase/custom_holiday_usecase.dart';

// ============ Repository Providers ============

final routineRepositoryProvider = Provider<RoutineRepository>((ref) {
  return RoutineRepository();
});

final dailyRecordRepositoryProvider = Provider<DailyRecordRepository>((ref) {
  return DailyRecordRepository();
});

final customHolidayRepositoryProvider = Provider<CustomHolidayRepository>((
  ref,
) {
  return CustomHolidayRepository();
});

// ============ Service Providers ============

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

final dateServiceProvider = Provider<DateService>((ref) {
  final customHolidayRepository = ref.watch(customHolidayRepositoryProvider);
  return DateService(customHolidayRepository: customHolidayRepository);
});

// ============ Usecase Providers ============

final routineUsecaseProvider = Provider<RoutineUsecase>((ref) {
  return RoutineUsecase(
    routineRepository: ref.watch(routineRepositoryProvider),
    notificationService: ref.watch(notificationServiceProvider),
    dateService: ref.watch(dateServiceProvider),
  );
});

final reflectionUsecaseProvider = Provider<ReflectionUsecase>((ref) {
  return ReflectionUsecase(
    recordRepository: ref.watch(dailyRecordRepositoryProvider),
  );
});

final statsUsecaseProvider = Provider<StatsUsecase>((ref) {
  return StatsUsecase(
    recordRepository: ref.watch(dailyRecordRepositoryProvider),
  );
});

final customHolidayUsecaseProvider = Provider<CustomHolidayUsecase>((ref) {
  return CustomHolidayUsecase(
    customHolidayRepository: ref.watch(customHolidayRepositoryProvider),
  );
});
