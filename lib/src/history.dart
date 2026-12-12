import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// عملية واحدة محفوظة في السجل المحلي.
class HistoryEntry {
  const HistoryEntry({
    required this.tool,
    required this.toolLabel,
    required this.input,
    required this.summary,
    required this.timestamp,
  });

  final String tool;
  final String toolLabel;
  final String input;
  final String summary;
  final DateTime timestamp;

  Map<String, Object?> toJson() => <String, Object?>{
    'tool': tool,
    'toolLabel': toolLabel,
    'input': input,
    'summary': summary,
    'ts': timestamp.millisecondsSinceEpoch,
  };

  static HistoryEntry? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final Object? tool = raw['tool'];
    final Object? input = raw['input'];
    final Object? ts = raw['ts'];
    if (tool is! String || input is! String || ts is! int) return null;
    return HistoryEntry(
      tool: tool,
      toolLabel: raw['toolLabel'] is String ? raw['toolLabel'] as String : tool,
      input: input,
      summary: raw['summary'] is String ? raw['summary'] as String : '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(ts),
    );
  }
}

/// سجل محلي بسيط في shared_preferences: آخر 20 عملية.
class HistoryStore {
  HistoryStore();

  static const String _key = 'history_v1';
  static const int maxEntries = 20;

  final ValueNotifier<List<HistoryEntry>> entries =
      ValueNotifier<List<HistoryEntry>>(<HistoryEntry>[]);

  bool _loaded = false;

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return;
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) return;
      final List<HistoryEntry> parsed = <HistoryEntry>[];
      for (final Object? item in decoded) {
        final HistoryEntry? entry = HistoryEntry.fromJson(item);
        if (entry != null) parsed.add(entry);
      }
      entries.value = parsed.take(maxEntries).toList();
    } on Object {
      // سجل تالف أو غير متاح: نبدأ بقائمة فارغة.
    }
  }

  Future<void> add(HistoryEntry entry) async {
    final List<HistoryEntry> next = <HistoryEntry>[
      entry,
      ...entries.value,
    ].take(maxEntries).toList();
    entries.value = next;
    await _persist();
  }

  Future<void> clear() async {
    entries.value = <HistoryEntry>[];
    await _persist();
  }

  Future<void> _persist() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final List<Map<String, Object?>> raw = entries.value
          .map((HistoryEntry e) => e.toJson())
          .toList();
      await prefs.setString(_key, jsonEncode(raw));
    } on Object {
      // لا نعطّل الأداة إذا فشل الحفظ.
    }
  }
}

final HistoryStore historyStore = HistoryStore();

/// صياغة الوقت بشكل قصير بالعربية.
String formatHistoryTime(DateTime time) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${time.year}/${two(time.month)}/${two(time.day)} '
      '${two(time.hour)}:${two(time.minute)}';
}

/// يسجّل عملية في السجل المحلي بلا انتظار.
void recordHistory({
  required String tool,
  required String toolLabel,
  required String input,
  required String summary,
}) {
  unawaited(
    historyStore.add(
      HistoryEntry(
        tool: tool,
        toolLabel: toolLabel,
        input: input,
        summary: summary,
        timestamp: DateTime.now(),
      ),
    ),
  );
}
