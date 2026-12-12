import 'subnet.dart';

/// تقسيم شبكة IPv4 إلى شبكات فرعية متساوية الحجم.
class SplitSubnet {
  const SplitSubnet({
    required this.index,
    required this.cidr,
    required this.network,
    required this.broadcast,
    required this.firstHost,
    required this.lastHost,
    required this.hostCount,
  });

  final int index;
  final String cidr;
  final String network;
  final String broadcast;
  final String firstHost;
  final String lastHost;
  final int hostCount;
}

class SplitResult {
  const SplitResult({
    required this.newPrefix,
    required this.subnets,
    required this.totalSubnets,
    required this.note,
  });

  final int newPrefix;
  final List<SplitSubnet> subnets;
  final int totalSubnets;
  final String note;
}

class SplitException implements Exception {
  SplitException(this.message);

  final String message;

  @override
  String toString() => message;
}

int _ceilLog2(int value) {
  int bits = 0;
  int capacity = 1;
  while (capacity < value) {
    capacity <<= 1;
    bits++;
  }
  return bits;
}

String _ipFromInt(int value) =>
    '${(value >> 24) & 0xFF}.${(value >> 16) & 0xFF}.${(value >> 8) & 0xFF}.${value & 0xFF}';

int _intFromIp(String ip) {
  final List<String> parts = ip.split('.');
  int value = 0;
  for (final String part in parts) {
    value = (value << 8) | (int.tryParse(part) ?? 0);
  }
  return value;
}

const int _maxListed = 512;

SplitResult _build(SubnetResult base, int newPrefix, int wantedCount, String note) {
  final int blockSize = 1 << (32 - newPrefix);
  final int maxCount = 1 << (newPrefix - base.prefix);
  final int count = wantedCount < maxCount ? wantedCount : maxCount;
  final int baseNetwork = _intFromIp(base.network);
  final List<SplitSubnet> subnets = <SplitSubnet>[];
  for (int i = 0; i < count && i < _maxListed; i++) {
    final int start = baseNetwork + i * blockSize;
    final int end = start + blockSize - 1;
    final bool pointToPoint = blockSize == 2;
    final bool single = blockSize == 1;
    subnets.add(
      SplitSubnet(
        index: i + 1,
        cidr: '${_ipFromInt(start)}/$newPrefix',
        network: _ipFromInt(start),
        broadcast: _ipFromInt(end),
        firstHost: single || pointToPoint ? _ipFromInt(start) : _ipFromInt(start + 1),
        lastHost: single || pointToPoint ? _ipFromInt(end) : _ipFromInt(end - 1),
        hostCount: blockSize > 2 ? blockSize - 2 : blockSize,
      ),
    );
  }
  return SplitResult(
    newPrefix: newPrefix,
    subnets: subnets,
    totalSubnets: count,
    note: note,
  );
}

/// تقسيم إلى [parts] شبكة متساوية الحجم.
SplitResult splitIntoParts(String baseCidr, int parts) {
  final SubnetResult base = calculateSubnet(baseCidr);
  if (parts < 2) {
    throw SplitException('عدد الشبكات يجب أن يكون 2 على الأقل.');
  }
  final int bits = _ceilLog2(parts);
  if (base.prefix + bits > 32) {
    throw SplitException(
      'الشبكة ${base.network}/${base.prefix} صغيرة جداً: لا تتّسع لـ$parts شبكة.',
    );
  }
  final int newPrefix = base.prefix + bits;
  final int capacity = 1 << bits;
  final String note = capacity == parts
      ? 'كل شبكة جديدة بالحجم نفسه، والقناع الجديد /$newPrefix.'
      : 'عدد الشبكات ليس قوة للاثنين، فالقناع الجديد /$newPrefix يعطي $capacity شبكة، نعرض منها $parts.';
  return _build(base, newPrefix, parts, note);
}

/// تقسيم حسب عدد المضيفين المطلوب في كل شبكة (كل الشبكات بالحجم نفسه).
SplitResult splitByHosts(String baseCidr, int hostsPerSubnet) {
  final SubnetResult base = calculateSubnet(baseCidr);
  if (hostsPerSubnet < 1) {
    throw SplitException('عدد المضيفين المطلوب يجب أن يكون 1 على الأقل.');
  }
  final int needed = hostsPerSubnet + 2;
  int hostBits = _ceilLog2(needed);
  if (hostBits > 31) {
    throw SplitException('عدد المضيفين $hostsPerSubnet أكبر من أي شبكة IPv4.');
  }
  final int newPrefix = 32 - hostBits;
  if (newPrefix < base.prefix) {
    throw SplitException(
      'الشبكة ${base.network}/${base.prefix} أصغر من شبكة واحدة تتّسع لـ$hostsPerSubnet مضيفاً.',
    );
  }
  final int capacity = 1 << (newPrefix - base.prefix);
  final String note =
      'قناع /$newPrefix يتّسع لـ${(1 << hostBits) - 2} مضيفاً، أي $capacity شبكة داخل ${base.network}/${base.prefix}. كل الشبكات بالحجم نفسه؛ التقسيم بأحجام مختلفة (VLSM) يحتاج تخطيطاً يدوياً لكل شبكة.';
  return _build(base, newPrefix, capacity, note);
}
