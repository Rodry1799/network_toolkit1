import 'package:material_ui/material_ui.dart';
import 'package:network_info_plus/network_info_plus.dart';

import '../history.dart';
import '../platform.dart';
import '../proc.dart';
import '../subnet.dart';
import '../widgets.dart';

class ArpEntry {
  const ArpEntry({required this.ip, required this.mac, required this.kind});

  final String ip;
  final String mac;
  final String kind;

  String get line => '$ip  $mac${kind.isEmpty ? '' : '  ($kind)'}';
}

class ArpScreen extends StatefulWidget {
  const ArpScreen({super.key});

  @override
  State<ArpScreen> createState() => _ArpScreenState();
}

class _ArpScreenState extends State<ArpScreen> {
  final TextEditingController _baseController = TextEditingController();
  final List<ArpEntry> _entries = <ArpEntry>[];

  bool _running = false;
  bool _sweep = true;
  String? _error;
  String? _status;

  static final RegExp _rowPattern = RegExp(
    r'(\d{1,3}(?:\.\d{1,3}){3})\s+([0-9a-fA-F]{2}(?:[-:][0-9a-fA-F]{2}){5})\s*(\S+)?',
  );

  @override
  void initState() {
    super.initState();
    _fillBase();
  }

  @override
  void dispose() {
    _baseController.dispose();
    super.dispose();
  }

  Future<void> _fillBase() async {
    try {
      final String? ip = await NetworkInfo().getWifiIP();
      final String? base = base24FromIp(ip);
      if (!mounted || base == null) return;
      setState(() {
        _baseController.text = base;
      });
    } on Object {
      // لا شيء: يكتب المستخدم النطاق يدوياً.
    }
  }

  Future<void> _start() async {
    if (!isWindows) return;
    final String raw = _baseController.text.trim();
    final List<String> parts = raw.replaceAll('/24', '').split('.');
    final String? base = parts.length == 3 && parts.every((String p) {
      final int? v = int.tryParse(p);
      return v != null && v >= 0 && v <= 255;
    })
        ? parts.join('.')
        : null;
    if (base == null) {
      setState(() {
        _error = 'اكتب بداية الشبكة بثلاثة أجزاء، مثال: 192.168.1';
      });
      return;
    }

    setState(() {
      _running = true;
      _error = null;
      _entries.clear();
      _status = _sweep ? 'جاري فحص الشبكة بـ ping قبل قراءة جدول ARP…' : 'جاري قراءة جدول ARP…';
    });

    if (_sweep) {
      for (int start = 1; start <= 254; start += 32) {
        if (!mounted) return;
        final List<int> batch = <int>[
          for (int i = start; i < start + 32 && i <= 254; i++) i,
        ];
        await Future.wait(
          batch.map(
            (int last) => runCapture('ping', <String>[
              '-n',
              '1',
              '-w',
              '400',
              '$base.$last',
            ]).catchError((Object _) => <String>[]),
          ),
        );
        if (!mounted) return;
        setState(() {
          _status = 'فحص ping: حتى $base.${batch.last}';
        });
      }
    }

    List<String> lines;
    try {
      lines = await runCapture('arp', <String>['-a']);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _running = false;
        _error = 'تعذّر تشغيل arp: $e';
      });
      return;
    }

    final List<ArpEntry> found = <ArpEntry>[];
    for (final String line in lines) {
      final RegExpMatch? match = _rowPattern.firstMatch(line);
      if (match == null) continue;
      final String ip = match.group(1)!;
      if (!ip.startsWith('$base.')) continue;
      found.add(
        ArpEntry(
          ip: ip,
          mac: match.group(2)!.toUpperCase(),
          kind: (match.group(3) ?? '').trim(),
        ),
      );
    }
    found.sort((ArpEntry a, ArpEntry b) {
      final List<String> pa = a.ip.split('.');
      final List<String> pb = b.ip.split('.');
      return (int.tryParse(pa.last) ?? 0).compareTo(int.tryParse(pb.last) ?? 0);
    });

    if (!mounted) return;
    setState(() {
      _entries.addAll(found);
      _running = false;
      _status = 'تم العثور على ${found.length} جهازاً في $base.0/24';
    });
    recordHistory(
      tool: 'arp',
      toolLabel: 'الأجهزة المتصلة (ARP)',
      input: '$base.0/24',
      summary: '${found.length} جهازاً',
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String copyText = _entries.map((ArpEntry e) => e.line).join('\n');

    return ToolPage(
      title: 'الأجهزة المتصلة (ARP)',
      subtitle: 'يقرأ جدول ARP في ويندوز ليعرض الأجهزة التي تفاعلت معها الشبكة مؤخراً.',
      children: <Widget>[
        if (!isWindows) ...<Widget>[
          const NoticeBox(
            tone: NoticeTone.warning,
            icon: Icons.block_outlined,
            text:
                'هذه الأداة تعمل على ويندوز فقط. أندرويد يمنع التطبيقات من قراءة جدول ARP منذ أندرويد 10 (لا صلاحية ولا ملف متاح)، لذلك لا توجد طريقة صادقة لعرضه على الهاتف.',
          ),
          const SizedBox(height: 12),
          NoticeBox(
            icon: Icons.lightbulb_outline,
            text:
                'على الهاتف استعمل «فحص المنافذ» لمعرفة الأجهزة التي تردّ على الشبكة. النظام الحالي: $platformLabel.',
          ),
        ] else ...<Widget>[
          SectionCard(
            title: 'النطاق',
            icon: Icons.lan_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TextField(
                  controller: _baseController,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.left,
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'بداية الشبكة',
                    hintText: '192.168.1',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.router_outlined),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _sweep,
                  onChanged: _running
                      ? null
                      : (bool value) {
                          setState(() {
                            _sweep = value;
                          });
                        },
                  title: const Text('فحص ping لكل /24 قبل قراءة الجدول'),
                  subtitle: const Text(
                    'يجعل الأجهزة تظهر في جدول ARP، لكنه يستهلك وقتاً أكبر (حتى دقيقة).',
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _running ? null : _start,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('اقرأ جدول ARP'),
                ),
              ],
            ),
          ),
          if (_running)
            const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: LinearProgressIndicator(),
            ),
          if (_status != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                _status!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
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
          SectionCard(
            title: 'الأجهزة (${_entries.length})',
            icon: Icons.devices_other_outlined,
            trailing: _entries.isEmpty ? null : CopyIconButton(text: copyText),
            child: _entries.isEmpty
                ? Text(
                    'لا نتائج بعد.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  )
                : Column(
                    children: <Widget>[
                      for (final ArpEntry entry in _entries)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: SelectableText(
                                  entry.ip,
                                  textDirection: TextDirection.ltr,
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: SelectableText(
                                  entry.mac,
                                  textDirection: TextDirection.ltr,
                                  style: const TextStyle(fontFamily: 'monospace'),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
          const NoticeBox(
            text:
                'جدول ARP يعرض ما تعرفه الشبكة المحلية الآن فقط؛ الجهاز الذي لم يتحدّث مؤخراً قد لا يظهر حتى مع تفعيل فحص ping.',
            icon: Icons.info_outline,
          ),
        ],
      ],
    );
  }
}
