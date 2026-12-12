import 'package:material_ui/material_ui.dart';

import '../subnet.dart';
import '../history.dart';
import '../widgets.dart';

class SubnetScreen extends StatefulWidget {
  const SubnetScreen({super.key, this.initialInput});

  final String? initialInput;

  @override
  State<SubnetScreen> createState() => _SubnetScreenState();
}

class _SubnetScreenState extends State<SubnetScreen> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialInput ?? '192.168.1.10/24',
  );
  SubnetResult? _result;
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
      final SubnetResult result = calculateSubnet(_controller.text);
      setState(() {
        _result = result;
        _error = null;
      });
      recordHistory(
        tool: 'subnet',
        toolLabel: 'حاسبة الشبكات',
        input: _controller.text.trim(),
        summary: '${result.network}/${result.prefix} · ${result.hostCount} مضيفاً',
      );
    } on SubnetInputException catch (e) {
      setState(() {
        _result = null;
        _error = e.message;
      });
    }
  }

  void _useExample(String value) {
    _controller.text = value;
    _calculate();
  }

  String _copyText(SubnetResult result) => <String>[
    'العنوان: ${result.ip}/${result.prefix}',
    'قناع الشبكة: ${result.mask}',
    'القناع المعاكس: ${result.wildcard}',
    'عنوان الشبكة: ${result.network}',
    'عنوان البث: ${result.broadcast}',
    'أول مضيف: ${result.firstHost}',
    'آخر مضيف: ${result.lastHost}',
    'عدد المضيفين: ${result.hostCount}',
    'الفئة: ${result.ipClass}',
    'النطاق: ${result.scope}',
  ].join('\n');

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SubnetResult? result = _result;
    return ToolPage(
      title: 'حاسبة الشبكات',
      subtitle:
          'اكتب عنواناً بصيغة CIDR لمعرفة عنوان الشبكة والبث والقناع ومدى المضيفين.',
      children: <Widget>[
        SectionCard(
          title: 'الإدخال',
          icon: Icons.edit_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextField(
                controller: _controller,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.left,
                style: const TextStyle(fontFamily: 'monospace'),
                keyboardType: TextInputType.text,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'عنوان IP مع طول القناع',
                  hintText: '192.168.1.10/24',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.tag),
                ),
                onSubmitted: (String _) => _calculate(),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _calculate,
                icon: const Icon(Icons.calculate_outlined),
                label: const Text('احسب'),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  ActionChip(
                    label: const Text('192.168.1.10/24'),
                    onPressed: () => _useExample('192.168.1.10/24'),
                  ),
                  ActionChip(
                    label: const Text('10.0.0.0/8'),
                    onPressed: () => _useExample('10.0.0.0/8'),
                  ),
                  ActionChip(
                    label: const Text('172.16.5.20/20'),
                    onPressed: () => _useExample('172.16.5.20/20'),
                  ),
                  ActionChip(
                    label: const Text('203.0.113.7/32'),
                    onPressed: () => _useExample('203.0.113.7/32'),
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
        if (result != null) ...<Widget>[
          SectionCard(
            title: 'النتيجة',
            icon: Icons.check_circle_outline,
            trailing: CopyIconButton(text: _copyText(result)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                KeyValueRow(label: 'العنوان', value: result.ip),
                KeyValueRow(label: 'طول القناع', value: '/${result.prefix}'),
                KeyValueRow(label: 'قناع الشبكة', value: result.mask),
                KeyValueRow(label: 'القناع الثنائي', value: result.maskBinary),
                KeyValueRow(label: 'القناع المعاكس', value: result.wildcard),
                KeyValueRow(label: 'عنوان الشبكة', value: result.network),
                KeyValueRow(label: 'عنوان البث', value: result.broadcast),
                KeyValueRow(label: 'أول مضيف', value: result.firstHost),
                KeyValueRow(label: 'آخر مضيف', value: result.lastHost),
                KeyValueRow(
                  label: 'عدد المضيفين',
                  value: '${result.hostCount}',
                ),
                KeyValueRow(
                  label: 'إجمالي العناوين',
                  value: '${result.totalAddresses}',
                ),
                KeyValueRow(label: 'الفئة', value: result.ipClass, monospace: false),
                KeyValueRow(label: 'النطاق', value: result.scope, monospace: false),
              ],
            ),
          ),
          NoticeBox(
            text: result.usableRangeNote,
            icon: Icons.info_outline,
          ),
          if (result.hostBitsSet) ...<Widget>[
            const SizedBox(height: 12),
            NoticeBox(
              tone: NoticeTone.warning,
              icon: Icons.warning_amber_outlined,
              text:
                  'العنوان ${result.ip} يحتوي على بتات مضيف داخل الشبكة، لذلك عنوان الشبكة الفعلي هو ${result.network}/${result.prefix}.',
            ),
          ],
          const SizedBox(height: 12),
          Text(
            'الحساب يتم على الجهاز فقط، بلا اتصال بالشبكة.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}
