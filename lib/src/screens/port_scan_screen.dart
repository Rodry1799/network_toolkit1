import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:network_info_plus/network_info_plus.dart';

import '../subnet.dart';
import '../history.dart';
import '../widgets.dart';

class OpenPort {
  const OpenPort(this.host, this.port);

  final String host;
  final int port;

  String get label => '$host:$port';
}

class PortScanScreen extends StatefulWidget {
  const PortScanScreen({super.key, this.initialInput});

  final String? initialInput;

  @override
  State<PortScanScreen> createState() => _PortScanScreenState();
}

class _PortScanScreenState extends State<PortScanScreen> {
  static const List<int> _ports = <int>[
    21,
    22,
    23,
    53,
    80,
    443,
    445,
    554,
    3389,
    8080,
    8443,
  ];
  static const int _hostsPerBatch = 8;
  static const Duration _connectTimeout = Duration(milliseconds: 400);

  late final TextEditingController _baseController = TextEditingController(
    text: widget.initialInput ?? '',
  );
  final List<OpenPort> _open = <OpenPort>[];

  bool _running = false;
  bool _stopRequested = false;
  int _scannedHosts = 0;
  int _totalHosts = 0;
  String? _error;
  String? _autoNote;
  Duration _elapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    if (_baseController.text.trim().isEmpty) {
      _fillLocalBase();
    }
  }

  @override
  void dispose() {
    _baseController.dispose();
    super.dispose();
  }

  Future<void> _fillLocalBase() async {
    try {
      final String? ip = await NetworkInfo().getWifiIP();
      final String? base = base24FromIp(ip);
      if (!mounted) return;
      if (base == null) {
        setState(() {
          _autoNote = 'لم أستطع قراءة عنوان الواي فاي. اكتب بداية الشبكة يدوياً، مثال: 192.168.1';
        });
        return;
      }
      setState(() {
        _baseController.text = base;
        _autoNote = 'استخرجت بداية الشبكة من عنوان جهازك: $ip';
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _autoNote = 'لم أستطع قراءة عنوان الواي فاي. اكتب بداية الشبكة يدوياً.';
      });
    }
  }

  String? _parseBase(String raw) {
    String text = raw.trim();
    if (text.endsWith('/24')) {
      text = text.substring(0, text.length - 3);
    }
    final List<String> parts = text.split('.');
    if (parts.length == 4) {
      parts.removeLast();
    }
    if (parts.length != 3) return null;
    for (final String part in parts) {
      final int? value = int.tryParse(part);
      if (value == null || value < 0 || value > 255) return null;
    }
    return parts.join('.');
  }

  Future<void> _start() async {
    final String? base = _parseBase(_baseController.text);
    if (base == null) {
      setState(() {
        _error =
            'بداية الشبكة غير صالحة. اكتب ثلاثة أجزاء مثل 192.168.1 أو عنواناً مثل 192.168.1.0/24.';
      });
      return;
    }
    final Stopwatch stopwatch = Stopwatch()..start();
    setState(() {
      _running = true;
      _stopRequested = false;
      _open.clear();
      _error = null;
      _scannedHosts = 0;
      _totalHosts = 254;
      _elapsed = Duration.zero;
    });

    for (int start = 1; start <= 254; start += _hostsPerBatch) {
      if (_stopRequested || !mounted) break;
      final List<int> batch = <int>[
        for (int i = start; i < start + _hostsPerBatch && i <= 254; i++) i,
      ];
      await Future.wait(
        batch.map((int lastOctet) => _scanHost('$base.$lastOctet')),
      );
      if (!mounted) return;
      setState(() {
        _scannedHosts += batch.length;
        _elapsed = stopwatch.elapsed;
      });
    }

    stopwatch.stop();
    if (!mounted) return;
    setState(() {
      _running = false;
      _elapsed = stopwatch.elapsed;
    });
    recordHistory(
      tool: 'portscan',
      toolLabel: 'فحص المنافذ',
      input: '$base.0/24',
      summary: '${_open.length} منفذ مفتوح',
    );
  }

  Future<void> _scanHost(String host) async {
    await Future.wait(
      _ports.map((int port) async {
        if (_stopRequested) return;
        try {
          final Socket socket = await Socket.connect(
            host,
            port,
            timeout: _connectTimeout,
          );
          socket.destroy();
          if (!mounted) return;
          setState(() {
            _open.add(OpenPort(host, port));
          });
        } on Object {
          // المنفذ مغلق أو لا يوجد رد: لا شيء نعرضه.
        }
      }),
    );
  }

  void _stop() {
    setState(() {
      _stopRequested = true;
      _running = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final double progress = _totalHosts == 0 ? 0 : _scannedHosts / _totalHosts;
    final List<OpenPort> sorted = List<OpenPort>.of(_open)
      ..sort((OpenPort a, OpenPort b) {
        final int byHost = a.host.compareTo(b.host);
        return byHost != 0 ? byHost : a.port.compareTo(b.port);
      });

    return ToolPage(
      title: 'فحص المنافذ',
      subtitle:
          'يفحص 254 عنواناً في شبكتك المحلية على منافذ شائعة عبر TCP، ويعرض المفتوح منها أثناء الفحص.',
      children: <Widget>[
        const NoticeBox(
          tone: NoticeTone.warning,
          icon: Icons.gpp_maybe_outlined,
          text:
              'افحص فقط الشبكات التي تملكها أو لديك إذن صريح بفحصها. فحص شبكات الآخرين قد يكون مخالفاً للقانون.',
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'نطاق الفحص',
          icon: Icons.lan_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextField(
                controller: _baseController,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.left,
                style: const TextStyle(fontFamily: 'monospace'),
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'بداية الشبكة',
                  hintText: '192.168.1',
                  helperText: 'يُفحص من 1 إلى 254 في هذا النطاق',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.router_outlined),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'المنافذ المفحوصة: ${_ports.join(', ')}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (_autoNote != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  _autoNote!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _running ? null : _start,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('ابدأ الفحص'),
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
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: NoticeBox(
              tone: NoticeTone.warning,
              icon: Icons.error_outline,
              text: _error!,
            ),
          ),
        if (_running || _scannedHosts > 0)
          SectionCard(
            title: 'التقدّم',
            icon: Icons.speed,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                LinearProgressIndicator(value: progress),
                const SizedBox(height: 8),
                Text(
                  'فُحص $_scannedHosts من $_totalHosts عنواناً · ${_elapsed.inSeconds} ثانية'
                  '${_running ? '' : ' · توقّف'}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        SectionCard(
          title: 'المنافذ المفتوحة (${sorted.length})',
          icon: Icons.lock_open_outlined,
          trailing: sorted.isEmpty
              ? null
              : CopyIconButton(
                  text: sorted.map((OpenPort e) => e.label).join('\n'),
                ),
          child: sorted.isEmpty
              ? Text(
                  _running
                      ? 'لم يُعثر على منفذ مفتوح بعد…'
                      : 'لا نتائج بعد. ابدأ الفحص أو وسّع النطاق.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              : Column(
                  children: <Widget>[
                    for (final OpenPort entry in sorted)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: SelectableText(
                                entry.label,
                                textDirection: TextDirection.ltr,
                                textAlign: TextAlign.left,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            StatusPill(
                              label: 'مفتوح',
                              color: theme.colorScheme.primary,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        const NoticeBox(
          text:
              'الفحص TCP فقط: المنفذ يُعدّ مفتوحاً إذا نجح الاتصال. الأجهزة التي تُسقط الحزم بصمت قد تظهر مغلقة.',
          icon: Icons.info_outline,
        ),
      ],
    );
  }
}
