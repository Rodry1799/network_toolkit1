import 'package:material_ui/material_ui.dart';

import 'screens/arp_screen.dart';
import 'screens/dns_screen.dart';
import 'screens/ipv6_screen.dart';
import 'screens/ping_screen.dart';
import 'screens/port_scan_screen.dart';
import 'screens/speed_test_screen.dart';
import 'screens/split_screen.dart';
import 'screens/subnet_screen.dart';
import 'screens/traceroute_screen.dart';
import 'screens/wifi_screen.dart';

/// تعريف أداة واحدة. الـ[id] هو نفسه المستعمل في السجل المحلي.
class ToolDef {
  const ToolDef({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.builder,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget Function(String? initialInput) builder;
}

final List<ToolDef> toolCatalog = <ToolDef>[
  ToolDef(
    id: 'subnet',
    title: 'حاسبة الشبكات',
    subtitle: 'CIDR، القناع، البث، مدى المضيفين',
    icon: Icons.calculate_outlined,
    builder: (String? input) => SubnetScreen(initialInput: input),
  ),
  ToolDef(
    id: 'ping',
    title: 'Ping',
    subtitle: 'زمن الاستجابة وفقدان الحزم',
    icon: Icons.network_ping,
    builder: (String? input) => PingScreen(initialInput: input),
  ),
  ToolDef(
    id: 'traceroute',
    title: 'Traceroute',
    subtitle: 'مسار الطريق إلى المضيف',
    icon: Icons.route_outlined,
    builder: (String? input) => TracerouteScreen(initialInput: input),
  ),
  ToolDef(
    id: 'portscan',
    title: 'فحص المنافذ',
    subtitle: 'منافذ مفتوحة في شبكتك المحلية',
    icon: Icons.lan_outlined,
    builder: (String? input) => PortScanScreen(initialInput: input),
  ),
  ToolDef(
    id: 'wifi',
    title: 'معلومات الواي فاي',
    subtitle: 'الشبكة، IP، البوابة، الإشارة',
    icon: Icons.wifi_find_outlined,
    builder: (String? input) => const WifiScreen(),
  ),
  ToolDef(
    id: 'dns',
    title: 'DNS',
    subtitle: 'تحويل الأسماء إلى عناوين A و AAAA',
    icon: Icons.dns_outlined,
    builder: (String? input) => DnsScreen(initialInput: input),
  ),
  ToolDef(
    id: 'ipv6',
    title: 'حاسبة IPv6',
    subtitle: 'الصيغة الكاملة والمضغوطة والنوع',
    icon: Icons.tag,
    builder: (String? input) => Ipv6Screen(initialInput: input),
  ),
  ToolDef(
    id: 'split',
    title: 'تقسيم الشبكة',
    subtitle: 'شبكات فرعية متساوية أو حسب عدد المضيفين',
    icon: Icons.call_split,
    builder: (String? input) => SplitScreen(initialInput: input),
  ),
  ToolDef(
    id: 'speed',
    title: 'قياس السرعة',
    subtitle: 'سرعة التنزيل الفعلية بوحدة Mbit/s',
    icon: Icons.speed_outlined,
    builder: (String? input) => const SpeedTestScreen(),
  ),
  ToolDef(
    id: 'arp',
    title: 'الأجهزة المتصلة (ARP)',
    subtitle: 'جدول ARP — على ويندوز فقط',
    icon: Icons.devices_other_outlined,
    builder: (String? input) => const ArpScreen(),
  ),
];

ToolDef? toolById(String id) {
  for (final ToolDef tool in toolCatalog) {
    if (tool.id == id) return tool;
  }
  return null;
}
