import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../history.dart';
import '../widgets.dart';

class DnsScreen extends StatefulWidget {
  const DnsScreen({super.key, this.initialInput});

  final String? initialInput;

  @override
  State<DnsScreen> createState() => _DnsScreenState();
}

class _DnsScreenState extends State<DnsScreen> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialInput ?? '',
  );
  final List<InternetAddress> _v4 = <InternetAddress>[];
  final List<InternetAddress> _v6 = <InternetAddress>[];

  bool _loading = false;
  bool _hasRun = false;
  String? _error;
  String? _v4Error;
  String? _v6Error;
  String? _queried;

  @override
  void initState() {
    super.initState();
    if (_controller.text.trim().isNotEmpty) {
      _lookup();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _describeError(Object error) {
    if (error is SocketException) {
      final String message = error.message.toLowerCase();
      if (message.contains('failed host lookup') ||
          message.contains('no address associated') ||
          message.contains('not known')) {
        return 'لم أجد عنواناً لهذا الاسم. تحقّق من كتابته ومن اتصال الشبكة.';
      }
      return error.message;
    }
    return error.toString();
  }

  Future<void> _lookup() async {
    final String host = _controller.text.trim();
    if (host.isEmpty) {
      setState(() {
        _error = 'اكتب اسم نطاق أولاً، مثال: example.com';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _v4Error = null;
      _v6Error = null;
      _v4.clear();
      _v6.clear();
      _queried = host;
    });

    try {
      final List<InternetAddress> addresses = await InternetAddress.lookup(
        host,
        type: InternetAddressType.IPv4,
      );
      _v4.addAll(addresses);
    } on Object catch (e) {
      _v4Error = _describeError(e);
    }

    try {
      final List<InternetAddress> addresses = await InternetAddress.lookup(
        host,
        type: InternetAddressType.IPv6,
      );
      _v6.addAll(addresses);
    } on Object catch (e) {
      _v6Error = _describeError(e);
    }

    if (!mounted) return;
    setState(() {
      _loading = false;
      _hasRun = true;
    });
    recordHistory(
      tool: 'dns',
      toolLabel: 'DNS',
      input: host,
      summary: 'A: ${_v4.length} · AAAA: ${_v6.length}',
    );
  }

  Widget _addressList(
    List<InternetAddress> addresses,
    String? error,
    String emptyText,
  ) {
    final ThemeData theme = Theme.of(context);
    if (error != null) {
      return NoticeBox(
        tone: NoticeTone.warning,
        icon: Icons.error_outline,
        text: error,
      );
    }
    if (addresses.isEmpty) {
      return Text(
        emptyText,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final InternetAddress address in addresses)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.circle,
                  size: 8,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SelectableText(
                    address.address,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.left,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return ToolPage(
      title: 'DNS',
      subtitle:
          'يحوّل اسم النطاق إلى عناوين IPv4 (سجل A) و IPv6 (سجل AAAA) باستخدام محلّل النظام.',
      children: <Widget>[
        SectionCard(
          title: 'الاسم',
          icon: Icons.dns_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextField(
                controller: _controller,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.left,
                style: const TextStyle(fontFamily: 'monospace'),
                autocorrect: false,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'اسم النطاق',
                  hintText: 'example.com',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.language),
                ),
                onSubmitted: (String _) {
                  if (!_loading) _lookup();
                },
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _loading ? null : _lookup,
                icon: const Icon(Icons.search),
                label: const Text('ابحث'),
              ),
            ],
          ),
        ),
        if (_loading)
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
        if (_hasRun) ...<Widget>[
          SectionCard(
            title: 'سجل A — IPv4 (${_v4.length})',
            icon: Icons.filter_4_outlined,
            trailing: _v4.isEmpty
                ? null
                : CopyIconButton(
                    text: _v4.map((InternetAddress a) => a.address).join('\n'),
                  ),
            child: _addressList(
              _v4,
              _v4Error,
              'لا عناوين IPv4 لهذا الاسم.',
            ),
          ),
          SectionCard(
            title: 'سجل AAAA — IPv6 (${_v6.length})',
            icon: Icons.filter_6_outlined,
            trailing: _v6.isEmpty
                ? null
                : CopyIconButton(
                    text: _v6.map((InternetAddress a) => a.address).join('\n'),
                  ),
            child: _addressList(
              _v6,
              _v6Error,
              'لا عناوين IPv6 لهذا الاسم. كثير من الشبكات لا توفّر IPv6.',
            ),
          ),
          Text(
            'الاسم المفحوص: ${_queried ?? ''}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: 16),
        const NoticeBox(
          text:
              'التحويل يتم عبر محلّل DNS في النظام، وقد تكون النتيجة محفوظة مؤقتاً في الجهاز أو في الشبكة، لذلك قد تختلف عن استعلام جديد على سيرفر آخر.',
          icon: Icons.info_outline,
        ),
      ],
    );
  }
}
