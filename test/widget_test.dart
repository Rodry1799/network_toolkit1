import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:networktoolkit/main.dart';
import 'package:networktoolkit/src/ipv6.dart';
import 'package:networktoolkit/src/subnet.dart';
import 'package:networktoolkit/src/subnet_split.dart';

void main() {
  group('حاسبة الشبكات', () {
    test('شبكة /24 قياسية', () {
      final SubnetResult result = calculateSubnet('192.168.1.10/24');
      expect(result.network, '192.168.1.0');
      expect(result.broadcast, '192.168.1.255');
      expect(result.mask, '255.255.255.0');
      expect(result.firstHost, '192.168.1.1');
      expect(result.lastHost, '192.168.1.254');
      expect(result.hostCount, 254);
    });

    test('أخطاء الإدخال تُشرح بالعربية', () {
      expect(() => calculateSubnet(''), throwsA(isA<SubnetInputException>()));
      expect(
        () => calculateSubnet('192.168.1.300/24'),
        throwsA(isA<SubnetInputException>()),
      );
    });
  });

  group('حاسبة IPv6', () {
    test('صيغة مضغوطة وكاملة', () {
      final Ipv6Result result = calculateIpv6('2001:db8::1/64');
      expect(result.expanded, '2001:0db8:0000:0000:0000:0000:0000:0001');
      expect(result.compressed, '2001:db8::1');
      expect(result.network, '2001:db8::/64');
      expect(result.last, '2001:db8::ffff:ffff:ffff:ffff');
      expect(result.type, contains('عام'));
    });

    test('أنواع العناوين', () {
      expect(calculateIpv6('::1/128').type, contains('Loopback'));
      expect(calculateIpv6('fe80::1/64').type, contains('Link-local'));
      expect(calculateIpv6('fd00::1/8').type, contains('ULA'));
      expect(calculateIpv6('ff02::1/16').type, contains('Multicast'));
    });

    test('IPv4 مُضمَّن وأخطاء', () {
      expect(calculateIpv6('::ffff:192.168.1.1/96').expanded, '0000:0000:0000:0000:0000:ffff:c0a8:0101');
      expect(() => calculateIpv6('2001:db8::1'), throwsA(isA<Ipv6Exception>()));
      expect(() => calculateIpv6('2001:zzzz::1/64'), throwsA(isA<Ipv6Exception>()));
    });
  });

  group('تقسيم الشبكة', () {
    test('أربع شبكات من /24', () {
      final SplitResult result = splitIntoParts('192.168.1.0/24', 4);
      expect(result.newPrefix, 26);
      expect(result.totalSubnets, 4);
      expect(result.subnets.first.cidr, '192.168.1.0/26');
      expect(result.subnets.first.hostCount, 62);
      expect(result.subnets.last.cidr, '192.168.1.192/26');
    });

    test('حسب عدد المضيفين', () {
      final SplitResult result = splitByHosts('10.0.0.0/16', 50);
      expect(result.newPrefix, 26);
      expect(result.subnets.first.hostCount, 62);
    });

    test('أخطاء التقسيم', () {
      expect(() => splitIntoParts('192.168.1.0/24', 1), throwsA(isA<SplitException>()));
      expect(() => splitByHosts('192.168.1.0/24', 500), throwsA(isA<SplitException>()));
    });
  });

  testWidgets('الشاشة الرئيسية تعرض الأدوات', (WidgetTester tester) async {
    await tester.pumpWidget(const NetworkToolkitApp());
    await tester.pumpAndSettle();
    expect(find.text('Network Toolkit'), findsOneWidget);
    expect(find.text('حاسبة الشبكات'), findsOneWidget);
    expect(find.text('قياس السرعة'), findsOneWidget);
  });

  testWidgets('تخطيط عريض يعرض القائمة الجانبية', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const NetworkToolkitApp());
    await tester.pumpAndSettle();
    expect(find.text('Network Toolkit'), findsOneWidget);
    expect(find.text('حاسبة IPv6'), findsWidgets);
  });
}
