import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../models/custom_holiday.dart';
import '../services/date_helper.dart';
import '../theme/app_theme.dart';

/// 設定画面 - 臨時休日の設定など
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('設定')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 臨時休日設定
          _buildCustomHolidaysSection(context),
          const SizedBox(height: 24),

          // アプリ情報
          _buildAppInfoSection(context),
        ],
      ),
    );
  }

  Widget _buildCustomHolidaysSection(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, child) {
        final holidays = provider.customHolidays;

        return Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.holidayColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.event_busy,
                        color: AppTheme.holidayColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '臨時休日',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '有給休暇などの臨時休日を設定',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.add_circle,
                        color: AppTheme.primaryColor,
                      ),
                      onPressed: () => _addCustomHoliday(context),
                    ),
                  ],
                ),
              ),
              if (holidays.isNotEmpty) ...[
                const Divider(height: 1),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: holidays.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final holiday = holidays[index];
                    return _buildHolidayItem(context, holiday, provider);
                  },
                ),
              ] else
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: Text(
                      '臨時休日はありません',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHolidayItem(
    BuildContext context,
    CustomHoliday holiday,
    AppProvider provider,
  ) {
    final isPast = holiday.date.isBefore(DateTime.now());

    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: isPast
              ? Colors.grey.shade100
              : AppTheme.holidayColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          Icons.event,
          color: isPast ? AppTheme.textHint : AppTheme.holidayColor,
        ),
      ),
      title: Text(
        DateHelper.formatDate(holiday.date),
        style: TextStyle(
          color: isPast ? AppTheme.textSecondary : AppTheme.textPrimary,
        ),
      ),
      subtitle: holiday.note != null && holiday.note!.isNotEmpty
          ? Text(
              holiday.note!,
              style: const TextStyle(color: AppTheme.textSecondary),
            )
          : null,
      trailing: IconButton(
        icon: const Icon(Icons.delete_outline, color: AppTheme.error),
        onPressed: () => _confirmDeleteHoliday(context, holiday, provider),
      ),
    );
  }

  Future<void> _addCustomHoliday(BuildContext context) async {
    final now = DateTime.now();
    DateTime? selectedDate;
    String? note;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('臨時休日を追加'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 日付選択ボタン
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: selectedDate ?? now,
                    firstDate: now,
                    lastDate: now.add(const Duration(days: 365)),
                  );
                  if (picked != null) {
                    setState(() {
                      selectedDate = picked;
                    });
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today,
                        color: AppTheme.primaryColor,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        selectedDate != null
                            ? DateHelper.formatDate(selectedDate!)
                            : '日付を選択',
                        style: TextStyle(
                          color: selectedDate != null
                              ? AppTheme.textPrimary
                              : AppTheme.textHint,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // メモ入力
              TextField(
                decoration: const InputDecoration(
                  labelText: 'メモ（任意）',
                  hintText: '例: 有給休暇、振替休日など',
                ),
                onChanged: (value) {
                  note = value;
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('キャンセル'),
            ),
            ElevatedButton(
              onPressed: selectedDate != null
                  ? () => Navigator.pop(context, true)
                  : null,
              child: const Text('追加'),
            ),
          ],
        ),
      ),
    );

    if (result == true && selectedDate != null && context.mounted) {
      final provider = context.read<AppProvider>();
      await provider.addCustomHoliday(selectedDate!, note: note);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${DateHelper.formatDate(selectedDate!)}を臨時休日に設定しました',
            ),
          ),
        );
      }
    }
  }

  Future<void> _confirmDeleteHoliday(
    BuildContext context,
    CustomHoliday holiday,
    AppProvider provider,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('削除の確認'),
        content: Text('${DateHelper.formatDate(holiday.date)}を臨時休日から削除しますか？'),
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

    if (confirmed == true && context.mounted) {
      await provider.removeCustomHoliday(holiday.date);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('臨時休日を削除しました')));
    }
  }

  Widget _buildAppInfoSection(BuildContext context) {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.info_outline,
                color: AppTheme.primaryColor,
              ),
            ),
            title: const Text('Metro（めとろ）'),
            subtitle: const Text('バージョン 1.0.0'),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const SizedBox(width: 40),
            title: const Text('このアプリについて'),
            subtitle: const Text('規則正しい生活を送るためのToDoアプリ'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showAboutDialog(context),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.train, color: AppTheme.primaryColor),
            SizedBox(width: 8),
            Text('Metro'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Metro（めとろ）は、規則正しい生活を送るためのToDoアプリです。',
              style: TextStyle(height: 1.5),
            ),
            SizedBox(height: 12),
            Text('機能:', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 4),
            Text('• 平日/休日ごとのルーティン設定'),
            Text('• 時間になったらプッシュ通知'),
            Text('• 臨時休日の設定'),
            Text('• 1日の振り返りと日記'),
            Text('• 達成率の推移グラフ'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('閉じる'),
          ),
        ],
      ),
    );
  }
}
