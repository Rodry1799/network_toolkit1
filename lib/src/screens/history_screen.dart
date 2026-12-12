import 'package:material_ui/material_ui.dart';

import '../history.dart';
import '../tool_catalog.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  Widget? _screenFor(String tool, String input) {
    final ToolDef? def = toolById(tool);
    return def?.builder(input);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('السجل'),
        actions: <Widget>[
          ValueListenableBuilder<List<HistoryEntry>>(
            valueListenable: historyStore.entries,
            builder: (BuildContext context, List<HistoryEntry> entries, Widget? child) {
              return IconButton(
                tooltip: 'حذف السجل',
                icon: const Icon(Icons.delete_outline),
                onPressed: entries.isEmpty
                    ? null
                    : () async {
                        final bool? confirmed = await showDialog<bool>(
                          context: context,
                          builder: (BuildContext context) => AlertDialog(
                            title: const Text('حذف السجل'),
                            content: const Text(
                              'سيُحذف كل السجل المحفوظ على هذا الجهاز. هل تريد المتابعة؟',
                            ),
                            actions: <Widget>[
                              TextButton(
                                onPressed: () => Navigator.of(context).pop(false),
                                child: const Text('إلغاء'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.of(context).pop(true),
                                child: const Text('حذف'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed ?? false) {
                          await historyStore.clear();
                        }
                      },
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: ValueListenableBuilder<List<HistoryEntry>>(
          valueListenable: historyStore.entries,
          builder: (BuildContext context, List<HistoryEntry> entries, Widget? child) {
            if (entries.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.history_toggle_off,
                        size: 48,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'لا يوجد سجل بعد. كل عملية تشغّلها تُحفظ هنا (آخر 20 عملية) وتبقى على هذا الجهاز فقط.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: entries.length,
              separatorBuilder: (BuildContext context, int index) =>
                  const SizedBox(height: 10),
              itemBuilder: (BuildContext context, int index) {
                final HistoryEntry entry = entries[index];
                return Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      final Widget? screen = _screenFor(entry.tool, entry.input);
                      if (screen == null) return;
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (BuildContext context) => screen,
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  entry.toolLabel,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                formatHistoryTime(entry.timestamp),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            entry.input,
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (entry.summary.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 4),
                            Text(
                              entry.summary,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
