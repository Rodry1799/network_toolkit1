import 'package:material_ui/material_ui.dart';

import '../history.dart';
import '../subnet.dart';
import '../subnet_split.dart';
import '../widgets.dart';

enum SplitMode { byCount, byHosts }

class SplitScreen extends StatefulWidget {
  const SplitScreen({super.key, this.initialInput});

  final String? initialInput;

  @override
  State<SplitScreen> createState() => _SplitScreenState();
}

class _SplitScreenState extends State<SplitScreen> {
  late final TextEditingController _baseController = TextEditingController(
    text: widget.initialInput ?? '192.168.1.0/24',
  );
  final TextEditingController _numberController = TextEditingController(
    text: '4',
  );
  SplitMode _mode = SplitMode.byCount;
  SplitResult? _result;
  String? _error;

  @override
  void dispose() {
    _baseController.dispose();
    _numberController.dispose();
    super.dispose();
  }

  void _calculate() {
    FocusManager.instance.primaryFocus?.unfocus();
    final int? number = int.tryParse(_numberController.text.trim());
    if (number == null) {
      setState(() {
        _result = null;
        _error = _mode == SplitMode.byCount
            ? 'اكتب عدد الشبكات المطلوب، مثال: 4'
            : 'اكتب عدد المضيفين المطلوب في كل شبكة، مثال: 50';
      });
      return;
    }
    try {
      final SplitResult result = _mode == SplitMode.byCount
          ? splitIntoParts(_baseController.text, number)
          : splitByHosts(_baseController.text, number);
      setState(() {
        _result = result;
        _error = null;
      });
      recordHistory(
        tool: 'split',
        toolLabel: 'تقسيم الشبكة',
        input: '${_baseController.text.trim()} · $number',
        summary: '${result.totalSubnets} شبكة بقناع /${result.newPrefix}',
      );
    } on SplitException catch (e) {
      setState(() {
        _result = null;
        _error = e.message;
      });
    } on SubnetInputException catch (e) {
      setState(() {
        _result = null;
        _error = e.message;
      });
    }
  }

  String _copyText(SplitResult result) {
    final StringBuffer buffer = StringBuffer(
      'الشبكة الأساسية: ${_baseController.text.trim()}\n'
      'القناع الجديد: /${result.newPrefix}\n'
      'عدد الشبكات: ${result.totalSubnets}\n\n',
    );
    for (final SplitSubnet subnet in result.subnets) {
      buffer.writeln(
        '${subnet.index}. ${subnet.cidr}  '
        'المدى: ${subnet.firstHost} - ${subnet.lastHost}  '
        'البث: ${subnet.broadcast}  '
        'المضيفون: ${subnet.hostCount}',
      );
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SplitResult? result = _result;
    final List<SplitSubnet> shown = result == null
        ? <SplitSubnet>[]
        : result.subnets.take(100).toList();

    return ToolPage(
      title: 'تقسيم الشبكة',
      subtitle:
          'قسّم شبكة IPv4 إلى شبكات فرعية متساوية، إمّا بعدد الشبكات أو بعدد المضيفين المطلوب في كل شبكة.',
      children: <Widget>[
        SectionCard(
          title: 'المعطيات',
          icon: Icons.call_split,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextField(
                controller: _baseController,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.left,
                style: const TextStyle(fontFamily: 'monospace'),
                decoration: const InputDecoration(
                  labelText: 'الشبكة الأساسية',
                  hintText: '192.168.1.0/24',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.tag),
                ),
              ),
              const SizedBox(height: 12),
              SegmentedButton<SplitMode>(
                segments: const <ButtonSegment<SplitMode>>[
                  ButtonSegment<SplitMode>(
                    value: SplitMode.byCount,
                    label: Text('عدد الشبكات'),
                    icon: Icon(Icons.grid_view_outlined),
                  ),
                  ButtonSegment<SplitMode>(
                    value: SplitMode.byHosts,
                    label: Text('حسب المضيفين'),
                    icon: Icon(Icons.people_outline),
                  ),
                ],
                selected: <SplitMode>{_mode},
                onSelectionChanged: (Set<SplitMode> value) {
                  setState(() {
                    _mode = value.first;
                    _numberController.text = _mode == SplitMode.byCount ? '4' : '50';
                    _result = null;
                    _error = null;
                  });
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _numberController,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.left,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: _mode == SplitMode.byCount
                      ? 'عدد الشبكات المطلوب'
                      : 'عدد المضيفين في كل شبكة',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.numbers),
                ),
                onSubmitted: (String _) => _calculate(),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _calculate,
                icon: const Icon(Icons.calculate_outlined),
                label: const Text('قسّم'),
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
          NoticeBox(text: result.note, icon: Icons.info_outline),
          const SizedBox(height: 16),
          SectionCard(
            title: 'الشبكات (${result.totalSubnets})',
            icon: Icons.grid_view_outlined,
            trailing: CopyIconButton(text: _copyText(result)),
            child: Column(
              children: <Widget>[
                for (final SplitSubnet subnet in shown)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        SelectableText(
                          '${subnet.index}. ${subnet.cidr}',
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'المدى ${subnet.firstHost} – ${subnet.lastHost}'
                          ' · البث ${subnet.broadcast}'
                          ' · ${subnet.hostCount} مضيفاً',
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (result.subnets.length > shown.length)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'يُعرض أول ${shown.length} من ${result.subnets.length} شبكة. زر النسخ يأخذ القائمة كاملة.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
