import 'package:material_ui/material_ui.dart';

import '../proc.dart';
import '../history.dart';
import '../platform.dart';
import '../widgets.dart';

class TraceHop {
  TraceHop({
    required this.ttl,
    this.address,
    this.timeMs,
    this.reachedDestination = false,
    this.note,
  });

  final int ttl;
  final String? address;
  final double? timeMs;
  final bool reachedDestination;
  final String? note;
}

class TracerouteScreen extends StatefulWidget {
  const TracerouteScreen({super.key, this.initialInput});

  final String? initialInput;

  @override
  State<TracerouteScreen> createState() => _TracerouteScreenState();
}

class _TracerouteScreenState extends State<TracerouteScreen> {
  late final TextEditingController _hostController = TextEditingController(
    text: widget.initialInput ?? '8.8.8.8',
  );
  final List<TraceHop> _hops = <TraceHop>[];

  bool _running = false;
  bool _stopRequested = false;
  String? _error;
  String? _method;
  RunHandle? _handle;

  static const int _maxHops = 20;
  static final RegExp _ipPattern = RegExp(r'(\d{1,3}(?:\.\d{1,3}){3})');
  static final RegExp _timePattern = RegExp(r'([\d.]+)\s*ms');

  @override
  void dispose() {
    _handle?.kill();
    _hostController.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final String host = _hostController.text.trim();
    if (host.isEmpty) {
      setState(() {
        _error = 'أدخل اسم مضيف أو عنوان IP قبل البدء.';
      });
      return;
    }
    setState(() {
      _running = true;
      _stopRequested = false;
      _error = null;
      _hops.clear();
      _method = null;
    });

    if (isWindows) {
      await _runTraceroute('tracert', host);
      return;
    }
    final String? traceroute = firstExistingBinary(<String>[
      '/system/bin/traceroute',
      '/system/xbin/traceroute',
      '/usr/sbin/traceroute',
      '/usr/bin/traceroute',
    ]);
    if (traceroute != null) {
      await _runTraceroute(traceroute, host);
    } else {
      await _runTtlPing(host);
    }
  }

  Future<void> _runTraceroute(String binary, String host) async {
    setState(() {
      _method = 'traceroute ($binary)';
    });
    final List<String> args = isWindows
        ? <String>['-h', '$_maxHops', '-w', '2000', host]
        : <String>['-m', '$_maxHops', '-w', '2', '-q', '1', host];
    try {
      final RunHandle handle = await startProcess(
        binary,
        args,
        onLine: (String line) {
          if (!mounted) return;
          final RegExpMatch? hopMatch = RegExp(r'^\s*(\d+)\s').firstMatch(line);
          if (hopMatch == null) return;
          final int ttl = int.parse(hopMatch.group(1)!);
          final RegExpMatch? ipMatch = _ipPattern.firstMatch(line);
          final RegExpMatch? timeMatch = _timePattern.firstMatch(line);
          setState(() {
            _hops.add(
              TraceHop(
                ttl: ttl,
                address: ipMatch?.group(1),
                timeMs: timeMatch == null ? null : double.tryParse(timeMatch.group(1)!),
                reachedDestination: ipMatch != null && timeMatch != null,
              ),
            );
          });
        },
      );
      _handle = handle;
      final int exitCode = await handle.done;
      if (!mounted) return;
      setState(() {
        _running = false;
        _handle = null;
        if (_hops.isEmpty) {
          _error = 'لم يرجع traceroute أي مسار (رمز الخروج $exitCode). تحقّق من المضيف ومن الشبكة.';
        }
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _running = false;
        _handle = null;
        _error = 'تعذّر تشغيل traceroute: $e';
      });
    }
  }

  Future<void> _runTtlPing(String host) async {
    final String? ping = firstExistingBinary(<String>[
      '/system/bin/ping',
      '/system/xbin/ping',
    ]);
    if (ping == null) {
      setState(() {
        _running = false;
        _error = 'لا يوجد traceroute ولا ping في هذا النظام، لذلك لا يمكن تتبّع المسار.';
      });
      return;
    }
    setState(() {
      _method = 'ping مع زيادة TTL ($ping) — لأن traceroute غير متوفر في هذا النظام';
    });

    for (int ttl = 1; ttl <= _maxHops; ttl++) {
      if (_stopRequested || !mounted) break;
      List<String> lines;
      try {
        lines = await runCapture(ping, <String>[
          '-c',
          '1',
          '-W',
          '2',
          '-t',
          '$ttl',
          host,
        ]);
      } on Object catch (e) {
        if (!mounted) return;
        setState(() {
          _error = 'تعذّر تشغيل ping: $e';
          _running = false;
        });
        return;
      }
      if (!mounted) return;
      final String joined = lines.join('\n').toLowerCase();
      if (joined.contains('unknown host') || joined.contains('name or service not known')) {
        setState(() {
          _running = false;
          _error = 'تعذّر تحويل اسم المضيف إلى عنوان IP. تحقّق من الاسم.';
        });
        return;
      }
      final String original = lines.join('\n');
      final RegExpMatch? ipMatch = _ipPattern.firstMatch(original);
      final RegExpMatch? timeMatch = _timePattern.firstMatch(original);
      final bool ttlExceeded = joined.contains('time to live exceeded');
      final bool arrived = joined.contains('bytes from') && !ttlExceeded;

      setState(() {
        _hops.add(
          TraceHop(
            ttl: ttl,
            address: ipMatch?.group(1),
            timeMs: timeMatch == null ? null : double.tryParse(timeMatch.group(1)!),
            reachedDestination: arrived,
            note: ipMatch == null ? 'لا رد' : null,
          ),
        );
      });

      if (arrived) break;
    }

    if (!mounted) return;
    setState(() {
      _running = false;
    });
    if (_hops.isNotEmpty) {
      recordHistory(
        tool: 'traceroute',
        toolLabel: 'Traceroute',
        input: host,
        summary: '${_hops.length} قفزة',
      );
    }
  }

  void _stop() {
    _stopRequested = true;
    _handle?.kill();
    setState(() {
      _running = false;
      _handle = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return ToolPage(
      title: 'Traceroute',
      subtitle:
          'يتبع خطوات الطريق نحو المضيف. يستعمل traceroute إن وُجد، وإلا يعتمد على ping مع زيادة TTL.',
      children: <Widget>[
        SectionCard(
          title: 'الهدف',
          icon: Icons.route_outlined,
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
            child: NoticeBox(icon: Icons.alt_route, text: 'الطريقة المستعملة: $_method'),
          ),
        if (_hops.isNotEmpty)
          SectionCard(
            title: 'المسار',
            icon: Icons.timeline,
            trailing: CopyIconButton(
              text: _hops
                  .map(
                    (TraceHop hop) =>
                        '${hop.ttl}  ${hop.address ?? 'لا رد'}'
                        '${hop.timeMs != null ? '  ${hop.timeMs!.toStringAsFixed(1)} ms' : ''}',
                  )
                  .join('\n'),
            ),
            child: Column(
              children: <Widget>[
                for (final TraceHop hop in _hops)
                  KeyValueRow(
                    label: 'قفزة ${hop.ttl}',
                    value: hop.address == null
                        ? (hop.note ?? 'لا رد')
                        : '${hop.address}'
                            '${hop.timeMs != null ? '  ·  ${hop.timeMs!.toStringAsFixed(1)} ms' : ''}'
                            '${hop.reachedDestination ? '  ·  الهدف' : ''}',
                    valueColor: hop.address == null
                        ? theme.colorScheme.error
                        : (hop.reachedDestination ? theme.colorScheme.primary : null),
                  ),
              ],
            ),
          ),
        const NoticeBox(
          text:
              'أندرويد لا يوفّر traceroute في كل الأجهزة. عند غيابه نستعمل ping مع TTL متزايد، وهي طريقة أبطأ لكنها تعطي نفس الفكرة.',
          icon: Icons.info_outline,
        ),
      ],
    );
  }
}
