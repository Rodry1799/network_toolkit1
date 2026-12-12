import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../history.dart';
import '../widgets.dart';

class SpeedTestScreen extends StatefulWidget {
  const SpeedTestScreen({super.key});

  @override
  State<SpeedTestScreen> createState() => _SpeedTestScreenState();
}

class _SpeedTestScreenState extends State<SpeedTestScreen> {
  static const String _serverLabel = 'speed.cloudflare.com (Cloudflare)';
  static const int _downloadBytes = 25000000;

  bool _running = false;
  bool _done = false;
  bool _cancelled = false;
  int _received = 0;
  double _mbit = 0;
  Duration _elapsed = Duration.zero;
  String? _error;
  HttpClient? _client;

  @override
  void dispose() {
    _cancelled = true;
    _client?.close(force: true);
    super.dispose();
  }

  double _mbitFor(int bytes, Duration elapsed) {
    if (elapsed.inMicroseconds <= 0) return 0;
    return bytes * 8 / (elapsed.inMicroseconds / 1000000) / 1000000;
  }

  Future<void> _start() async {
    setState(() {
      _running = true;
      _done = false;
      _cancelled = false;
      _error = null;
      _received = 0;
      _mbit = 0;
      _elapsed = Duration.zero;
    });

    final HttpClient client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    _client = client;
    final Stopwatch stopwatch = Stopwatch()..start();
    DateTime lastUpdate = DateTime.now();

    try {
      final HttpClientRequest request = await client.getUrl(
        Uri.parse('https://speed.cloudflare.com/__down?bytes=$_downloadBytes'),
      );
      request.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
      final HttpClientResponse response = await request.close();
      if (response.statusCode != 200) {
        throw HttpException('رمز الاستجابة ${response.statusCode}');
      }
      await for (final List<int> chunk in response) {
        if (_cancelled) break;
        _received += chunk.length;
        final DateTime now = DateTime.now();
        if (now.difference(lastUpdate).inMilliseconds >= 150 && mounted) {
          lastUpdate = now;
          setState(() {
            _elapsed = stopwatch.elapsed;
            _mbit = _mbitFor(_received, stopwatch.elapsed);
          });
        }
      }
      stopwatch.stop();
      if (!mounted) return;
      if (_cancelled) {
        setState(() {
          _running = false;
        });
        return;
      }
      setState(() {
        _running = false;
        _done = true;
        _elapsed = stopwatch.elapsed;
        _mbit = _mbitFor(_received, stopwatch.elapsed);
      });
      recordHistory(
        tool: 'speed',
        toolLabel: 'قياس السرعة',
        input: _serverLabel,
        summary: '${_mbit.toStringAsFixed(1)} Mbit/s تنزيل',
      );
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _running = false;
        if (!_cancelled) {
          _error = e is SocketException || e is HttpException
              ? 'تعذّر إكمال القياس: ${e.toString()}'
              : 'تعذّر إكمال القياس: $e';
        }
      });
    } finally {
      client.close(force: true);
      _client = null;
    }
  }

  void _cancel() {
    _cancelled = true;
    _client?.close(force: true);
    setState(() {
      _running = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final double megabytes = _received / 1000000;
    return ToolPage(
      title: 'قياس السرعة',
      subtitle:
          'يقيس سرعة التنزيل الفعلية بتحميل ملف من خادم عام ثم يحسب Mbit/s من البايتات التي وصلت فعلاً.',
      children: <Widget>[
        SectionCard(
          title: 'الخادم',
          icon: Icons.cloud_download_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const KeyValueRow(label: 'الخادم المستعمل', value: _serverLabel, monospace: false),
              const KeyValueRow(label: 'حجم التنزيل', value: '25 MB (25,000,000 بايت)'),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _running ? null : _start,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('ابدأ القياس'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _running ? _cancel : null,
                      icon: const Icon(Icons.stop),
                      label: const Text('إلغاء'),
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
        if (_running || _done)
          SectionCard(
            title: 'النتيجة',
            icon: Icons.speed,
            trailing: _done
                ? CopyIconButton(
                    text:
                        'سرعة التنزيل: ${_mbit.toStringAsFixed(2)} Mbit/s\n'
                        'البيانات: ${megabytes.toStringAsFixed(1)} MB في ${(_elapsed.inMilliseconds / 1000).toStringAsFixed(1)} ثانية\n'
                        'الخادم: $_serverLabel',
                  )
                : null,
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    _mbit.toStringAsFixed(1),
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                Text(
                  'Mbit/s تنزيل${_running ? ' (جارٍ القياس…)' : ''}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                KeyValueRow(
                  label: 'البيانات المنزّلة',
                  value: '${megabytes.toStringAsFixed(1)} MB',
                ),
                KeyValueRow(
                  label: 'المدة',
                  value: '${(_elapsed.inMilliseconds / 1000).toStringAsFixed(1)} ثانية',
                ),
                KeyValueRow(
                  label: 'متوسط السرعة',
                  value: _elapsed.inMilliseconds == 0
                      ? '—'
                      : '${(_received / 1000000 / (_elapsed.inMilliseconds / 1000) * 8).toStringAsFixed(1)} Mbit/s',
                ),
              ],
            ),
          ),
        const NoticeBox(
          text:
              'القياس تنزيل فقط. لا يوجد قياس رفع لأن ذلك يحتاج خادماً يستقبل بياناتك بصلاحية أو حساب، ولن نخترع نتيجة. يستهلك القياس 25 ميغابايت من بياناتك.',
          icon: Icons.info_outline,
        ),
      ],
    );
  }
}
