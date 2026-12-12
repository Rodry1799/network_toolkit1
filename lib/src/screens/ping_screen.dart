import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../proc.dart';
import '../history.dart';
import '../platform.dart';
import '../widgets.dart';

class PingReply {
  PingReply({required this.seq, this.timeMs, this.ttl, this.ok = true, this.note});

  final int seq;
  final double? timeMs;
  final int? ttl;
  final bool ok;
  final String? note;
}

class PingScreen extends StatefulWidget {
  const PingScreen({super.key, this.initialInput});

  final String? initialInput;

  @override
  State<PingScreen> createState() => _PingScreenState();
}

class _PingScreenState extends State<PingScreen> {
  late final TextEditingController _hostController = TextEditingController(
    text: widget.initialInput ?? '8.8.8.8',
  );
  final List<PingReply> _replies = <PingReply>[];
  final List<String> _rawLines = <String>[];

  int _count = 4;
  bool _running = false;
  String? _error;
  String? _method;
  RunHandle? _handle;

  @override
  void dispose() {
    _handle?.kill();
    _hostController.dispose();
    super.dispose();
  }

  static final RegExp _timePattern = RegExp(r'time[=<]\s*([\d.]+)\s*ms');
  static final RegExp _seqPattern = RegExp(r'icmp_seq=(\d+)');
  static final RegExp _ttlPattern = RegExp(r'ttl=(\d+)', caseSensitive: false);

  void _onLine(String line) {
    if (!mounted) return;
    final String lower = line.toLowerCase();
    final bool isReply = lower.contains('bytes from') ||
        lower.contains('reply from') ||
        lower.contains('icmp_seq=') ||
        lower.contains('time=') ||
        lower.contains('time<');
    final bool unreachable =
        lower.contains('unreachable') || lower.contains('time to live exceeded');

    setState(() {
      _rawLines.add(line);
      if (isReply) {
        final RegExpMatch? seqMatch = _seqPattern.firstMatch(line);
        final RegExpMatch? timeMatch = _timePattern.firstMatch(line);
        final RegExpMatch? ttlMatch = _ttlPattern.firstMatch(line);
        _replies.add(
          PingReply(
            seq: seqMatch == null ? _replies.length + 1 : int.parse(seqMatch.group(1)!),
            timeMs: timeMatch == null ? null : double.tryParse(timeMatch.group(1)!),
            ttl: ttlMatch == null ? null : int.tryParse(ttlMatch.group(1)!),
            ok: !unreachable,
            note: unreachable ? 'المسار غير متاح من هذه العقدة' : null,
          ),
        );
      }
      if (lower.contains('unknown host') ||
          lower.contains('name or service not known') ||
          lower.contains('cannot resolve')) {
        _error = 'تعذّر تحويل اسم المضيف إلى عنوان IP. تحقّق من الاسم أو استعمل عنواناً مباشراً.';
      }
      if (lower.contains('operation not permitted') ||
          lower.contains('permission denied')) {
        _error =
            'نظام أندرويد منع تشغيل ping لهذا التطبيق على هذا الجهاز. جرّب فحص المنافذ (TCP) بدل ICMP.';
      }
    });
  }

  Future<void> _start() async {
    final String host = _hostController.text.trim();
    if (host.isEmpty) {
      setState(() {
        _error = 'أدخل اسم مضيف أو عنوان IP قبل البدء.';
      });
      return;
    }
    String? pingBinary;
    List<String> arguments;
    if (isWindows) {
      pingBinary = 'ping';
      arguments = <String>['-n', '$_count', '-w', '2000', host];
    } else if (isMacOS) {
      pingBinary = 'ping';
      arguments = <String>['-c', '$_count', '-W', '2000', host];
    } else if (isLinux) {
      pingBinary = 'ping';
      arguments = <String>['-c', '$_count', '-W', '2', host];
    } else {
      pingBinary = firstExistingBinary(<String>[
        '/system/bin/ping',
        '/system/xbin/ping',
        '/system/bin/toybox',
      ]);
      arguments = pingBinary != null && pingBinary.endsWith('toybox')
          ? <String>['ping', '-c', '$_count', '-W', '2', host]
          : <String>['-c', '$_count', '-W', '2', host];
    }
    if (pingBinary == null) {
      setState(() {
        _error = 'لم أجد أمر ping في هذا النظام، لذلك لا يمكن إجراء الفحص.';
      });
      return;
    }

    setState(() {
      _running = true;
      _error = null;
      _replies.clear();
      _rawLines.clear();
      _method = '$pingBinary ${arguments.join(' ')}';
    });

    try {
      final RunHandle handle = await startProcess(
        pingBinary,
        arguments,
        onLine: _onLine,
      );
      _handle = handle;
      final int exitCode = await handle.done;
      if (!mounted) return;
      setState(() {
        _running = false;
        _handle = null;
        if (_replies.isEmpty && _error == null) {
          _error = exitCode == 0
              ? 'انتهى الأمر بلا ردود. تحقّق من المضيف ومن اتصال الشبكة.'
              : 'فشل الأمر (رمز الخروج $exitCode). قد يكون المضيف غير موجود أو الشبكة تحجب ICMP.';
        }
      });
      if (_replies.isNotEmpty) {
        recordHistory(
          tool: 'ping',
          toolLabel: 'Ping',
          input: host,
          summary:
              '${_replies.where((PingReply r) => r.ok).length}/${_replies.length} رد',
        );
      }
    } on SocketException catch (e) {
      if (!mounted) return;
      setState(() {
        _running = false;
        _handle = null;
        _error = 'تعذّر تشغيل ping: ${e.message}';
      });
    } on ProcessException catch (e) {
      if (!mounted) return;
      setState(() {
        _running = false;
        _handle = null;
        _error = 'تعذّر تشغيل ping: ${e.message}';
      });
    }
  }

  void _stop() {
    _handle?.kill();
    setState(() {
      _running = false;
      _handle = null;
    });
  }

  String _copySummary(int received, int lossPercent, List<double> times) {
    final String stats = times.isEmpty
        ? 'لا توجد قياسات'
        : '${times.reduce((double a, double b) => a < b ? a : b).toStringAsFixed(1)} / '
            '${(times.reduce((double a, double b) => a + b) / times.length).toStringAsFixed(1)} / '
            '${times.reduce((double a, double b) => a > b ? a : b).toStringAsFixed(1)} ms';
    return <String>[
      'Ping ${_hostController.text.trim()}',
      'أُرسل: ${_replies.length} · استُقبل: $received · الفقدان: $lossPercent%',
      'الأدنى/المتوسط/الأعلى: $stats',
      for (final PingReply reply in _replies)
        'حزمة ${reply.seq}: ${reply.ok ? '${reply.timeMs?.toStringAsFixed(1) ?? '?'} ms' : 'لا رد'}',
    ].join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final int received = _replies.where((PingReply r) => r.ok).length;
    final List<double> times = _replies
        .where((PingReply r) => r.ok && r.timeMs != null)
        .map((PingReply r) => r.timeMs!)
        .toList();
    final double? min = times.isEmpty ? null : times.reduce((double a, double b) => a < b ? a : b);
    final double? max = times.isEmpty ? null : times.reduce((double a, double b) => a > b ? a : b);
    final double? avg = times.isEmpty
        ? null
        : times.reduce((double a, double b) => a + b) / times.length;
    final int lossPercent = _replies.isEmpty
        ? 0
        : (((_replies.length - received) / _replies.length) * 100).round();

    return ToolPage(
      title: 'Ping',
      subtitle:
          'يقيس زمن الاستجابة وفقدان الحزم باستخدام أمر ping الموجود في أندرويد.',
      children: <Widget>[
        SectionCard(
          title: 'الهدف',
          icon: Icons.gps_fixed,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextField(
                controller: _hostController,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.left,
                style: const TextStyle(fontFamily: 'monospace'),
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'مضيف أو عنوان IP',
                  hintText: '8.8.8.8',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.language),
                ),
                onSubmitted: (String _) {
                  if (!_running) _start();
                },
              ),
              const SizedBox(height: 12),
              Text('عدد الحزم', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              SegmentedButton<int>(
                segments: const <ButtonSegment<int>>[
                  ButtonSegment<int>(value: 4, label: Text('4')),
                  ButtonSegment<int>(value: 8, label: Text('8')),
                  ButtonSegment<int>(value: 12, label: Text('12')),
                ],
                selected: <int>{_count},
                onSelectionChanged: (Set<int> value) {
                  setState(() {
                    _count = value.first;
                  });
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _running ? null : _start,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('ابدأ'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _running ? _stop : null,
                      icon: const Icon(Icons.stop),
                      label: const Text('إيقاف'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (_running)
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: LinearProgressIndicator(),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: NoticeBox(
              tone: NoticeTone.warning,
              icon: Icons.error_outline,
              text: _error!,
            ),
          ),
        if (_method != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: NoticeBox(
              icon: Icons.terminal,
              text: 'الأمر المستعمل: $_method',
            ),
          ),
        if (_replies.isNotEmpty) ...<Widget>[
          SectionCard(
            title: 'النتائج',
            icon: Icons.swap_vert,
            child: Column(
              children: <Widget>[
                for (final PingReply reply in _replies)
                  KeyValueRow(
                    label: 'حزمة ${reply.seq}',
                    value: reply.ok
                        ? '${reply.timeMs?.toStringAsFixed(1) ?? '؟'} ms'
                            '${reply.ttl != null ? '  ·  TTL ${reply.ttl}' : ''}'
                        : (reply.note ?? 'لا رد'),
                    valueColor: reply.ok ? null : theme.colorScheme.error,
                  ),
              ],
            ),
          ),
          SectionCard(
            title: 'الخلاصة',
            icon: Icons.summarize_outlined,
            trailing: CopyIconButton(text: _copySummary(received, lossPercent, times)),
            child: Column(
              children: <Widget>[
                KeyValueRow(label: 'أُرسل', value: '${_replies.length}'),
                KeyValueRow(label: 'استُقبل', value: '$received'),
                KeyValueRow(
                  label: 'نسبة الفقدان',
                  value: '$lossPercent%',
                  valueColor: lossPercent == 0 ? null : theme.colorScheme.error,
                ),
                KeyValueRow(
                  label: 'الأدنى / المتوسط / الأعلى',
                  value: times.isEmpty
                      ? 'لا توجد قياسات'
                      : '${min!.toStringAsFixed(1)} / ${avg!.toStringAsFixed(1)} / ${max!.toStringAsFixed(1)} ms',
                ),
              ],
            ),
          ),
        ],
        if (_rawLines.isNotEmpty)
          SectionCard(
            title: 'مخرجات الأمر',
            icon: Icons.article_outlined,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: SelectableText(
                _rawLines.join('\n'),
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.left,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
          ),
        const NoticeBox(
          text:
              'بعض أجهزة أندرويد تمنع تطبيقات المستخدم من إرسال ICMP. إذا ظهر خطأ صلاحيات، استعمل فحص المنافذ TCP للتأكد من وصول المضيف.',
          icon: Icons.info_outline,
        ),
      ],
    );
  }
}
