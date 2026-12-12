import 'package:material_ui/material_ui.dart';

import '../history.dart';
import '../ipv6.dart';
import '../widgets.dart';

class Ipv6Screen extends StatefulWidget {
  const Ipv6Screen({super.key, this.initialInput});

  final String? initialInput;

  @override
  State<Ipv6Screen> createState() => _Ipv6ScreenState();
}

class _Ipv6ScreenState extends State<Ipv6Screen> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialInput ?? '2001:db8::1/64',
  );
  Ipv6Result? _result;
  String? _error;

  @override
  void initState() {
    super.initState();
    _calculate();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _calculate() {
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      final Ipv6Result result = calculateIpv6(_controller.text);
      setState(() {
        _result = result;
        _error = null;
      });
      recordHistory(
        tool: 'ipv6',
        toolLabel: 'حاسبة IPv6',
        input: _controller.text.trim(),
        summary: '${result.type} · /${result.prefixLength}',
      );
    } on Ipv6Exception catch (e) {
      setState(() {
        _result = null;
        _error = e.message;
      });
    }
  }

  String _copyText(Ipv6Result result) => <String>[
    'العنوان المضغوط: ${result.compressed}/${result.prefixLength}',
    'العنوان الكامل: ${result.expanded}',
    'الشبكة: ${result.network}',
    'أول عنوان: ${result.first}',
    'آخر عنوان: ${result.last}',
    'النوع: ${result.type}',
  ].join('\n');

  @override
  Widget build(BuildContext context) {
    final Ipv6Result? result = _result;
    return ToolPage(
      title: 'حاسبة IPv6',
      subtitle:
          'أدخل عنوان IPv6 كاملاً أو مضغوطاً مع القناع لمعرفة الصيغة الكاملة والشبكة والنطاق والنوع.',
      children: <Widget>[
        SectionCard(
          title: 'الإدخال',
          icon: Icons.tag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextField(
                controller: _controller,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.left,
                style: const TextStyle(fontFamily: 'monospace'),
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'عنوان IPv6 مع القناع',
                  hintText: '2001:db8::1/64',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.language),
                ),
                onSubmitted: (String _) => _calculate(),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _calculate,
                icon: const Icon(Icons.calculate_outlined),
                label: const Text('احسب'),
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
        if (result != null) ...<Widget>[
          SectionCard(
            title: 'النتيجة',
            icon: Icons.check_circle_outline,
            trailing: CopyIconButton(text: _copyText(result)),
            child: Column(
              children: <Widget>[
                KeyValueRow(
                  label: 'الصيغة المضغوطة',
                  value: '${result.compressed}/${result.prefixLength}',
                ),
                KeyValueRow(label: 'الصيغة الكاملة', value: result.expanded),
                KeyValueRow(
                  label: 'طول القناع',
                  value: '/${result.prefixLength}',
                ),
                KeyValueRow(label: 'عنوان الشبكة', value: result.network),
                KeyValueRow(label: 'أول عنوان', value: result.first),
                KeyValueRow(label: 'آخر عنوان', value: result.last),
                KeyValueRow(label: 'النوع', value: result.type, monospace: false),
              ],
            ),
          ),
          NoticeBox(text: result.prefixNote, icon: Icons.info_outline),
        ],
      ],
    );
  }
}
