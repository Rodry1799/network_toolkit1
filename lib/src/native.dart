import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel(
  'com.mohamedbazza.networktoolkit/native',
);

/// معلومات إضافية عن الواي فاي لا توفّرها الحزم العامة (قوة الإشارة، التردد، سرعة الرابط).
class WifiExtras {
  const WifiExtras({
    this.rssi,
    this.frequencyMhz,
    this.linkSpeedMbps,
    this.wifiStandard,
  });

  final int? rssi;
  final int? frequencyMhz;
  final int? linkSpeedMbps;
  final String? wifiStandard;
}

String? _standardName(int? code) {
  switch (code) {
    case 1:
      return '802.11 قديم (Legacy)';
    case 4:
      return 'Wi-Fi 4 (802.11n)';
    case 5:
      return 'Wi-Fi 5 (802.11ac)';
    case 6:
      return 'Wi-Fi 6 (802.11ax)';
    case 7:
      return '802.11ad (WiGig)';
    case 8:
      return 'Wi-Fi 7 (802.11be)';
    default:
      return null;
  }
}

/// يقرأ القيم الإضافية من كود أندرويد. يرجع null إذا لم تتوفر.
Future<WifiExtras?> readWifiExtras() async {
  try {
    final Map<String, Object?>? raw = await _channel
        .invokeMapMethod<String, Object?>('wifiExtras');
    if (raw == null) return null;
    return WifiExtras(
      rssi: raw['rssi'] is int ? raw['rssi'] as int : null,
      frequencyMhz: raw['frequency'] is int ? raw['frequency'] as int : null,
      linkSpeedMbps: raw['linkSpeed'] is int ? raw['linkSpeed'] as int : null,
      wifiStandard: _standardName(
        raw['wifiStandard'] is int ? raw['wifiStandard'] as int : null,
      ),
    );
  } on Object {
    return null;
  }
}

/// يفتح شاشة إعدادات الموقع في أندرويد (لتفعيل خدمة الموقع).
Future<bool> openLocationSettings() async {
  try {
    final bool? opened = await _channel.invokeMethod<bool>(
      'openLocationSettings',
    );
    return opened ?? false;
  } on Object {
    return false;
  }
}
