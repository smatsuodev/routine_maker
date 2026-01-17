import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../model/routine.dart';
import '../../model/day_type.dart';
import '../theme/app_theme.dart';
import '../providers/app_providers.dart';

/// ルーティン編集画面
class RoutineEditScreen extends HookConsumerWidget {
  final Routine? routine;
  final DayType? initialDayType;

  const RoutineEditScreen({super.key, this.routine, this.initialDayType});

  bool get isEditing => routine != null;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final formKey = useMemoized(() => GlobalKey<FormState>());
    final titleController = useTextEditingController(
      text: routine?.title ?? '',
    );
    final descriptionController = useTextEditingController(
      text: routine?.description ?? '',
    );

    final selectedTime = useState<TimeOfDay>(
      routine != null
          ? TimeOfDay(hour: routine!.hour, minute: routine!.minute)
          : const TimeOfDay(hour: 7, minute: 0),
    );
    final selectedDayType = useState<DayType>(
      routine?.dayType ?? initialDayType ?? DayType.weekday,
    );
    final notifyMinutesBefore = useState<int>(
      routine?.notifyMinutesBefore ?? 5,
    );
    final isActive = useState<bool>(routine?.isActive ?? true);

    Future<void> selectTime() async {
      final picked = await showTimePicker(
        context: context,
        initialTime: selectedTime.value,
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          );
        },
      );
      if (picked != null) {
        selectedTime.value = picked;
      }
    }

    Future<void> save() async {
      if (!formKey.currentState!.validate()) return;

      final newRoutine = Routine(
        id: routine?.id,
        title: titleController.text.trim(),
        description: descriptionController.text.trim().isEmpty
            ? null
            : descriptionController.text.trim(),
        hour: selectedTime.value.hour,
        minute: selectedTime.value.minute,
        dayType: selectedDayType.value,
        isActive: isActive.value,
        notifyMinutesBefore: notifyMinutesBefore.value,
        createdAt: routine?.createdAt ?? DateTime.now(),
      );

      if (isEditing) {
        await ref.read(appNotifierProvider.notifier).updateRoutine(newRoutine);
      } else {
        await ref.read(appNotifierProvider.notifier).addRoutine(newRoutine);
      }

      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(isEditing ? '変更を保存しました' : 'ルーティンを追加しました')),
        );
      }
    }

    Future<void> confirmDelete() async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('削除の確認'),
          content: Text('「${routine!.title}」を削除しますか？'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('キャンセル'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: AppTheme.error),
              child: const Text('削除'),
            ),
          ],
        ),
      );

      if (confirmed == true) {
        await ref
            .read(appNotifierProvider.notifier)
            .deleteRoutine(routine!.id!);
        if (context.mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('ルーティンを削除しました')));
        }
      }
    }

    String formatTime(TimeOfDay time) {
      final hour = time.hour.toString().padLeft(2, '0');
      final minute = time.minute.toString().padLeft(2, '0');
      return '$hour:$minute';
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'ルーティンを編集' : 'ルーティンを追加'),
        actions: [
          if (isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: confirmDelete,
            ),
        ],
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // タイトル
            TextFormField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'タイトル *',
                hintText: '例: 起床、朝食、運動など',
                prefixIcon: Icon(Icons.title),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'タイトルを入力してください';
                }
                return null;
              },
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),

            // 説明
            TextFormField(
              controller: descriptionController,
              decoration: const InputDecoration(
                labelText: '説明（任意）',
                hintText: '詳細やメモを入力',
                prefixIcon: Icon(Icons.description_outlined),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 24),

            // 時間設定
            Card(
              child: ListTile(
                leading: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.access_time,
                    color: AppTheme.primaryColor,
                  ),
                ),
                title: const Text('時間'),
                subtitle: Text(
                  formatTime(selectedTime.value),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: selectTime,
              ),
            ),
            const SizedBox(height: 16),

            // 日タイプ選択
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.calendar_today,
                          color: AppTheme.textSecondary,
                        ),
                        SizedBox(width: 8),
                        Text(
                          '適用する日',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _DayTypeButton(
                            type: DayType.weekday,
                            label: '平日',
                            icon: Icons.work_outline,
                            color: AppTheme.weekdayColor,
                            isSelected:
                                selectedDayType.value == DayType.weekday,
                            onTap: () =>
                                selectedDayType.value = DayType.weekday,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _DayTypeButton(
                            type: DayType.holiday,
                            label: '休日',
                            icon: Icons.weekend_outlined,
                            color: AppTheme.holidayColor,
                            isSelected:
                                selectedDayType.value == DayType.holiday,
                            onTap: () =>
                                selectedDayType.value = DayType.holiday,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 通知設定
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.notifications_outlined,
                          color: AppTheme.textSecondary,
                        ),
                        SizedBox(width: 8),
                        Text(
                          '通知',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _NotifyOption(
                          minutes: 0,
                          label: '通知なし',
                          isSelected: notifyMinutesBefore.value == 0,
                          onTap: () => notifyMinutesBefore.value = 0,
                        ),
                        _NotifyOption(
                          minutes: 5,
                          label: '5分前',
                          isSelected: notifyMinutesBefore.value == 5,
                          onTap: () => notifyMinutesBefore.value = 5,
                        ),
                        _NotifyOption(
                          minutes: 10,
                          label: '10分前',
                          isSelected: notifyMinutesBefore.value == 10,
                          onTap: () => notifyMinutesBefore.value = 10,
                        ),
                        _NotifyOption(
                          minutes: 15,
                          label: '15分前',
                          isSelected: notifyMinutesBefore.value == 15,
                          onTap: () => notifyMinutesBefore.value = 15,
                        ),
                        _NotifyOption(
                          minutes: 30,
                          label: '30分前',
                          isSelected: notifyMinutesBefore.value == 30,
                          onTap: () => notifyMinutesBefore.value = 30,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 有効/無効スイッチ
            Card(
              child: SwitchListTile(
                title: const Text('このルーティンを有効にする'),
                subtitle: Text(
                  isActive.value ? 'スケジュールに表示されます' : 'スケジュールに表示されません',
                ),
                value: isActive.value,
                onChanged: (value) => isActive.value = value,
                activeTrackColor: AppTheme.primaryColor.withValues(alpha: 0.5),
                thumbColor: WidgetStateProperty.resolveWith((states) {
                  return states.contains(WidgetState.selected)
                      ? AppTheme.primaryColor
                      : null;
                }),
              ),
            ),
            const SizedBox(height: 32),

            // 保存ボタン
            ElevatedButton(
              onPressed: save,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(
                isEditing ? '変更を保存' : 'ルーティンを追加',
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayTypeButton extends StatelessWidget {
  final DayType type;
  final String label;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _DayTypeButton({
    required this.type,
    required this.label,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.15)
              : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? color : AppTheme.textSecondary,
              size: 28,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? color : AppTheme.textSecondary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotifyOption extends StatelessWidget {
  final int minutes;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NotifyOption({
    required this.minutes,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onTap(),
      selectedColor: AppTheme.primaryColor.withValues(alpha: 0.2),
      labelStyle: TextStyle(
        color: isSelected ? AppTheme.primaryColor : AppTheme.textSecondary,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }
}
