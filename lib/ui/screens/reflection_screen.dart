import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../model/routine.dart';
import '../../service/date_service.dart';
import '../theme/app_theme.dart';
import '../providers/app_providers.dart';

/// 振り返り画面 - 1日の終わりにルーティンの達成状況と日記を記録
class ReflectionScreen extends HookConsumerWidget {
  const ReflectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todaysRoutinesAsync = ref.watch(todaysRoutinesProvider);
    final todaysRecordAsync = ref.watch(todaysRecordProvider);

    final diaryController = useTextEditingController();
    final completedIds = useState<Set<int>>({});
    final isInitialized = useState(false);

    // 初期化処理
    useEffect(() {
      if (!isInitialized.value && todaysRecordAsync is AsyncData) {
        final record = todaysRecordAsync.maybeWhen(
          data: (r) => r,
          orElse: () => null,
        );
        if (record != null) {
          completedIds.value = record.completedRoutineIds.toSet();
          diaryController.text = record.diary ?? '';
        }
        isInitialized.value = true;
      }
      return null;
    }, [todaysRecordAsync]);

    return todaysRoutinesAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, stack) =>
          Scaffold(body: Center(child: Text('エラー: $error'))),
      data: (routines) {
        return Scaffold(
          appBar: AppBar(title: const Text('今日の振り返り')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildDateHeader(),
              const SizedBox(height: 16),
              _buildSummaryCard(routines, completedIds.value),
              const SizedBox(height: 24),
              _buildRoutineChecklist(routines, completedIds),
              const SizedBox(height: 24),
              _buildDiarySection(diaryController),
              const SizedBox(height: 24),
              _buildSaveButton(
                context,
                ref,
                completedIds.value,
                diaryController,
              ),
              const SizedBox(height: 32),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDateHeader() {
    final now = DateTime.now();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.calendar_today, color: AppTheme.primaryColor),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                DateService.formatDate(now),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const Text(
                '今日の振り返りを記録しましょう',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(List<Routine> routines, Set<int> completedIds) {
    final completedCount = completedIds.length;
    final totalCount = routines.length;
    final progress = totalCount > 0 ? completedCount / totalCount : 0.0;

    String message;
    IconData icon;
    Color color;

    if (totalCount == 0) {
      message = '今日のルーティンはありません';
      icon = Icons.event_busy;
      color = AppTheme.textSecondary;
    } else if (progress == 1.0) {
      message = '素晴らしい！全て達成しました！';
      icon = Icons.celebration;
      color = AppTheme.success;
    } else if (progress >= 0.7) {
      message = 'よく頑張りました！';
      icon = Icons.thumb_up;
      color = AppTheme.primaryColor;
    } else if (progress >= 0.3) {
      message = '明日は更に頑張りましょう！';
      icon = Icons.trending_up;
      color = AppTheme.warning;
    } else {
      message = '少しずつ習慣化していきましょう';
      icon = Icons.favorite;
      color = AppTheme.accentColor;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 28),
                const SizedBox(width: 8),
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildStatItem(
                  '達成',
                  completedCount.toString(),
                  AppTheme.success,
                ),
                Container(width: 1, height: 40, color: Colors.grey.shade200),
                _buildStatItem(
                  '未達成',
                  (totalCount - completedCount).toString(),
                  AppTheme.error,
                ),
                Container(width: 1, height: 40, color: Colors.grey.shade200),
                _buildStatItem(
                  '達成率',
                  '${(progress * 100).toInt()}%',
                  AppTheme.primaryColor,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
      ],
    );
  }

  Widget _buildRoutineChecklist(
    List<Routine> routines,
    ValueNotifier<Set<int>> completedIds,
  ) {
    if (routines.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              Icon(
                Icons.event_note_outlined,
                size: 48,
                color: AppTheme.textHint,
              ),
              const SizedBox(height: 12),
              const Text(
                '今日のルーティンはありません',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.checklist, color: AppTheme.primaryColor),
                SizedBox(width: 8),
                Text(
                  '今日のルーティン',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: routines.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final routine = routines[index];
              return _RoutineCheckItem(
                routine: routine,
                completedIds: completedIds,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDiarySection(TextEditingController controller) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.edit_note, color: AppTheme.primaryColor),
                SizedBox(width: 8),
                Text(
                  '今日の日記',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 5,
              decoration: InputDecoration(
                hintText: '今日の感想、気づき、明日への意気込みなど...',
                hintStyle: const TextStyle(color: AppTheme.textHint),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                filled: true,
                fillColor: Colors.grey.shade50,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSaveButton(
    BuildContext context,
    WidgetRef ref,
    Set<int> completedIds,
    TextEditingController diaryController,
  ) {
    return ElevatedButton.icon(
      onPressed: () async {
        await ref
            .read(appNotifierProvider.notifier)
            .saveTodaysRecord(
              completedRoutineIds: completedIds.toList(),
              diary: diaryController.text.trim().isEmpty
                  ? null
                  : diaryController.text.trim(),
            );

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white),
                  SizedBox(width: 8),
                  Text('振り返りを保存しました'),
                ],
              ),
              backgroundColor: AppTheme.success,
            ),
          );
        }
      },
      icon: const Icon(Icons.save),
      label: const Text('振り返りを保存'),
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        textStyle: const TextStyle(fontSize: 16),
      ),
    );
  }
}

class _RoutineCheckItem extends StatelessWidget {
  final Routine routine;
  final ValueNotifier<Set<int>> completedIds;

  const _RoutineCheckItem({required this.routine, required this.completedIds});

  @override
  Widget build(BuildContext context) {
    final isCompleted = completedIds.value.contains(routine.id);

    return CheckboxListTile(
      value: isCompleted,
      onChanged: (value) {
        final newSet = Set<int>.from(completedIds.value);
        if (value == true) {
          if (routine.id != null) {
            newSet.add(routine.id!);
          }
        } else {
          newSet.remove(routine.id);
        }
        completedIds.value = newSet;
      },
      title: Text(
        routine.title,
        style: TextStyle(
          decoration: isCompleted ? TextDecoration.lineThrough : null,
          color: isCompleted ? AppTheme.textSecondary : AppTheme.textPrimary,
        ),
      ),
      subtitle: Text(
        routine.timeString,
        style: TextStyle(
          color: isCompleted ? AppTheme.textHint : AppTheme.textSecondary,
        ),
      ),
      secondary: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: isCompleted
              ? AppTheme.success.withValues(alpha: 0.1)
              : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          isCompleted ? Icons.check_circle : Icons.circle_outlined,
          color: isCompleted ? AppTheme.success : AppTheme.textHint,
        ),
      ),
      activeColor: AppTheme.success,
      controlAffinity: ListTileControlAffinity.trailing,
    );
  }
}
