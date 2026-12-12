import 'package:material_ui/material_ui.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import '../native.dart';
import '../history.dart';
import '../widgets.dart';

class WifiScreen extends StatefulWidget {
  const WifiScreen({super.key});

  @override
  State<WifiScreen> createState() => _WifiScreenState();
}

class _WifiScreenState extends State<WifiScreen> {
  bool _loading = false;
  String? _error;
  bool _locationDenied = false;
  bool _permanentlyDenied = false;
  bool _serviceDisabled = false;

  String? _ssid;
  String? _bssid;
  String? _ip;
  String? _ipv6;
  String? _gateway;
  String? _mask;
  String? _broadcast;
  WifiExtras? _extras;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _orUnknown(String? value) {
    if (value == null) return 'غير متاح';
    final String trimmed = value.trim();
    if (trimmed.isEmpty || trimmed == 'null') return 'غير متاح';
    return trimmed;
  }

  String? _signalLabel(int? rssi) {
    if (rssi == null) return null;
    if (rssi >= -50) return 'ممتازة';
    if (rssi >= -60) return 'جيدة';
    if (rssi >= -70) return 'متوسطة';
    if (rssi >= -80) return 'ضعيفة';
    return 'ضعيفة جداً';
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _locationDenied = false;
      _permanentlyDenied = false;
      _serviceDisabled = false;
    });

    try {
      final PermissionStatus status = await Permission.location.request();
      if (!status.isGranted) {
        _locationDenied = true;
        _permanentlyDenied = status.isPermanentlyDenied;
      }
      final ServiceStatus service = await Permission.location.serviceStatus;
      _serviceDisabled = service == ServiceStatus.disabled;

      final NetworkInfo info = NetworkInfo();
      _ip = await info.getWifiIP();
      _ipv6 = await info.getWifiIPv6();
      _gateway = await info.getWifiGatewayIP();
      _mask = await info.getWifiSubmask();
      _broadcast = await info.getWifiBroadcast();
      _extras = await readWifiExtras();

      if (_locationDenied) {
        _ssid = null;
        _bssid = null;
      } else {
        final String? name = await info.getWifiName();
        final String? bssid = await info.getWifiBSSID();
        _ssid = (name != null && name.startsWith('"') && name.endsWith('"'))
            ? name.substring(1, name.length - 1)
            : name;
        _bssid = bssid;
      }

      if (!_locationDenied && (_ssid == null || _ssid!.isEmpty) && _ip == null) {
        _error = 'لا يبدو أن الجهاز متصل بشبكة واي فاي حالياً.';
      }
    } on Object catch (e) {
      _error = 'تعذّرت قراءة معلومات الشبكة: $e';
    }

    if (!mounted) return;
    setState(() {
      _loading = false;
    });
    recordHistory(
      tool: 'wifi',
      toolLabel: 'معلومات الواي فاي',
      input: _orUnknown(_ssid),
      summary: '${_orUnknown(_ip)} · ${_extras?.rssi ?? 'إشارة غير متاحة'}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WifiExtras? extras = _extras;
    final String? quality = _signalLabel(extras?.rssi);

    return ToolPage(
      title: 'معلومات الواي فاي',
      subtitle:
          'الشبكة المتصلة الآن، عنوان الجهاز، البوابة، وقوة الإشارة إن كانت متاحة للنظام.',
      actions: <Widget>[
        IconButton(
          tooltip: 'تحديث',
          onPressed: _loading ? null : _load,
          icon: const Icon(Icons.refresh),
        ),
      ],
      children: <Widget>[
        if (_loading)
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: LinearProgressIndicator(),
          ),
        if (_locationDenied) ...<Widget>[
          NoticeBox(
            tone: NoticeTone.warning,
            icon: Icons.location_off_outlined,
            text: _permanentlyDenied
                ? 'صلاحية الموقع مرفوضة نهائياً. أندرويد يمنع قراءة اسم الشبكة (SSID) وعنوان الراوتر (BSSID) بلا هذه الصلاحية. افتح إعدادات التطبيق وامنح «الموقع».'
                : 'صلاحية الموقع مرفوضة. اسم الشبكة وعنوان الراوتر يظهران «غير متاح» حتى تمنح صلاحية الموقع.',
          ),
          const SizedBox(height: 8),
          if (_permanentlyDenied)
            OutlinedButton.icon(
              onPressed: () async {
                await openAppSettings();
              },
              icon: const Icon(Icons.settings_outlined),
              label: const Text('فتح إعدادات التطبيق'),
            )
          else
            OutlinedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.location_on_outlined),
              label: const Text('طلب الصلاحية مرة أخرى'),
            ),
          const SizedBox(height: 16),
        ],
        if (_serviceDisabled) ...<Widget>[
          const NoticeBox(
            tone: NoticeTone.warning,
            icon: Icons.location_disabled_outlined,
            text:
                'خدمة الموقع مطفيّة في النظام. أندرويد يحتاجها لعرض اسم الشبكة وعنوان الراوتر حتى مع منح الصلاحية.',
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () async {
              await openLocationSettings();
            },
            icon: const Icon(Icons.settings_outlined),
            label: const Text('فتح إعدادات الموقع'),
          ),
          const SizedBox(height: 16),
        ],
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
          title: 'الشبكة',
          icon: Icons.wifi,
          trailing: CopyIconButton(
            text: <String>[
              'SSID: ${_orUnknown(_ssid)}',
              'BSSID: ${_orUnknown(_bssid)}',
              'IP: ${_orUnknown(_ip)}',
              'IPv6: ${_orUnknown(_ipv6)}',
              'البوابة: ${_orUnknown(_gateway)}',
              'القناع: ${_orUnknown(_mask)}',
              'البث: ${_orUnknown(_broadcast)}',
            ].join('\n'),
          ),
          child: Column(
            children: <Widget>[
              KeyValueRow(label: 'اسم الشبكة (SSID)', value: _orUnknown(_ssid)),
              KeyValueRow(label: 'عنوان الراوتر (BSSID)', value: _orUnknown(_bssid)),
              KeyValueRow(label: 'عنوان IP', value: _orUnknown(_ip)),
              KeyValueRow(label: 'عنوان IPv6', value: _orUnknown(_ipv6)),
              KeyValueRow(label: 'البوابة', value: _orUnknown(_gateway)),
              KeyValueRow(label: 'قناع الشبكة', value: _orUnknown(_mask)),
              KeyValueRow(label: 'عنوان البث', value: _orUnknown(_broadcast)),
            ],
          ),
        ),
        SectionCard(
          title: 'الإشارة والرابط',
          icon: Icons.signal_wifi_4_bar,
          trailing: CopyIconButton(
            text: <String>[
              'قوة الإشارة: ${_extras?.rssi ?? 'غير متاح'} dBm',
              'التردد: ${_extras?.frequencyMhz ?? 'غير متاح'} MHz',
              'سرعة الرابط: ${_extras?.linkSpeedMbps ?? 'غير متاح'} Mbps',
              'المعيار: ${_extras?.wifiStandard ?? 'غير متاح'}',
            ].join('\n'),
          ),
          child: Column(
            children: <Widget>[
              KeyValueRow(
                label: 'قوة الإشارة',
                value: extras?.rssi == null
                    ? 'غير متاح على هذا الجهاز'
                    : '${extras!.rssi} dBm${quality != null ? '  ·  $quality' : ''}',
              ),
              KeyValueRow(
                label: 'التردد',
                value: extras?.frequencyMhz == null
                    ? 'غير متاح'
                    : '${extras!.frequencyMhz} MHz',
              ),
              KeyValueRow(
                label: 'سرعة الرابط',
                value: extras?.linkSpeedMbps == null
                    ? 'غير متاح'
                    : '${extras!.linkSpeedMbps} Mbps',
              ),
              KeyValueRow(
                label: 'معيار الواي فاي',
                value: extras?.wifiStandard ?? 'غير متاح',
                monospace: false,
              ),
            ],
          ),
        ),
        const NoticeBox(
          text:
              'منذ أندرويد 8.1 صار قراءة اسم الشبكة وعنوان الراوتر تتطلّب صلاحية الموقع وخدمة الموقع مفعّلة. التطبيق لا يجمع موقعك ولا يرسله لأي جهة.',
          icon: Icons.privacy_tip_outlined,
        ),
        const SizedBox(height: 12),
        Text(
          'المصدر: واجهة النظام في الجهاز، والقيم غير المتوفرة تُعرض «غير متاح» بلا تقدير.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
