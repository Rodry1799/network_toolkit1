/// حساب عناوين IPv6 (صيغة كاملة ومضغوطة) مع الشبكة والنطاق والنوع.
class Ipv6Exception implements Exception {
  Ipv6Exception(this.message);

  final String message;

  @override
  String toString() => message;
}

class Ipv6Result {
  const Ipv6Result({
    required this.expanded,
    required this.compressed,
    required this.prefixLength,
    required this.network,
    required this.first,
    required this.last,
    required this.type,
    required this.prefixNote,
  });

  final String expanded;
  final String compressed;
  final int prefixLength;
  final String network;
  final String first;
  final String last;
  final String type;
  final String prefixNote;
}

List<int>? _parseGroups(String text) {
  if (text.isEmpty) return <int>[];
  final List<String> parts = text.split(':');
  final List<int> out = <int>[];
  for (final String part in parts) {
    if (!RegExp(r'^[0-9a-fA-F]{1,4}$').hasMatch(part)) return null;
    out.add(int.parse(part, radix: 16));
  }
  return out;
}

List<int>? _parseAddress(String raw) {
  String text = raw.trim();
  if (text.isEmpty) return null;
  if (text.contains('.')) {
    final int index = text.lastIndexOf(':');
    if (index < 0) return null;
    final List<String> quad = text.substring(index + 1).split('.');
    if (quad.length != 4) return null;
    final List<int> values = <int>[];
    for (final String part in quad) {
      final int? value = int.tryParse(part);
      if (value == null || value < 0 || value > 255) return null;
      values.add(value);
    }
    final int high = (values[0] << 8) | values[1];
    final int low = (values[2] << 8) | values[3];
    text =
        '${text.substring(0, index + 1)}'
        '${high.toRadixString(16)}:${low.toRadixString(16)}';
  }

  final List<String> sides = text.split('::');
  if (sides.length > 2) return null;
  if (sides.length == 1) {
    final List<int>? groups = _parseGroups(text);
    if (groups == null || groups.length != 8) return null;
    return groups;
  }
  final List<int>? head = _parseGroups(sides[0]);
  final List<int>? tail = _parseGroups(sides[1]);
  if (head == null || tail == null) return null;
  final int missing = 8 - head.length - tail.length;
  if (missing < 1) return null;
  return <int>[...head, ...List<int>.filled(missing, 0), ...tail];
}

String _expanded(List<int> groups) =>
    groups.map((int g) => g.toRadixString(16).padLeft(4, '0')).join(':');

String _compressed(List<int> groups) {
  int bestStart = -1;
  int bestLength = 0;
  int currentStart = -1;
  int currentLength = 0;
  for (int i = 0; i < groups.length; i++) {
    if (groups[i] == 0) {
      if (currentStart < 0) {
        currentStart = i;
        currentLength = 1;
      } else {
        currentLength++;
      }
      if (currentLength > bestLength) {
        bestLength = currentLength;
        bestStart = currentStart;
      }
    } else {
      currentStart = -1;
      currentLength = 0;
    }
  }
  if (bestLength < 2) {
    return groups.map((int g) => g.toRadixString(16)).join(':');
  }
  final String left = groups
      .sublist(0, bestStart)
      .map((int g) => g.toRadixString(16))
      .join(':');
  final String right = groups
      .sublist(bestStart + bestLength)
      .map((int g) => g.toRadixString(16))
      .join(':');
  return '$left::$right';
}

List<int> _applyPrefix(List<int> groups, int prefix) {
  final List<int> out = List<int>.of(groups);
  int remaining = prefix;
  for (int i = 0; i < 8; i++) {
    if (remaining >= 16) {
      remaining -= 16;
      continue;
    }
    if (remaining <= 0) {
      out[i] = 0;
      continue;
    }
    out[i] = out[i] & ((0xFFFF << (16 - remaining)) & 0xFFFF);
    remaining = 0;
  }
  return out;
}

List<int> _lastAddress(List<int> network, int prefix) {
  final List<int> out = List<int>.of(network);
  int remaining = prefix;
  for (int i = 0; i < 8; i++) {
    if (remaining >= 16) {
      remaining -= 16;
      continue;
    }
    if (remaining <= 0) {
      out[i] = 0xFFFF;
      continue;
    }
    final int hostBits = 16 - remaining;
    out[i] = out[i] | ((1 << hostBits) - 1);
    remaining = 0;
  }
  return out;
}

String _typeOf(List<int> g) {
  final bool allZero = g.every((int v) => v == 0);
  if (allZero) return 'غير محدّد (::)';
  if (g.sublist(0, 7).every((int v) => v == 0) && g[7] == 1) {
    return 'حلقة محلية Loopback (::1)';
  }
  if (g.sublist(0, 5).every((int v) => v == 0) && g[5] == 0xFFFF) {
    return 'عنوان IPv4 مُضمَّن (IPv4-mapped)';
  }
  if ((g[0] & 0xFFC0) == 0xFE80) return 'رابط محلي Link-local (fe80::/10)';
  if ((g[0] & 0xFE00) == 0xFC00) return 'محلي فريد ULA (fc00::/7)';
  if ((g[0] & 0xFF00) == 0xFF00) return 'بث متعدد Multicast (ff00::/8)';
  if ((g[0] & 0xE000) == 0x2000) return 'عام Global Unicast (2000::/3)';
  return 'نطاق آخر (محجوز أو خاص)';
}

String _prefixNote(int prefix) {
  if (prefix == 128) return 'قناع /128 يعني عنواناً واحداً فقط.';
  if (prefix == 127) return 'قناع /127 يُستعمل عادةً لرابط نقطة لنقطة بين جهازين.';
  if (prefix == 64) {
    return 'قناع /64 هو المعتاد لكل شبكة محلية: 64 بت للشبكة و64 بت للمضيف.';
  }
  if (prefix == 56) return 'قناع /56 شائع للمزوّدين: 256 شبكة /64.';
  if (prefix == 48) return 'قناع /48 شائع للمواقع: 65536 شبكة /64.';
  if (prefix > 64) {
    return 'قناع /$prefix يعطي ${128 - prefix} بت للمضيف، أقل من المعتاد في /64.';
  }
  return 'قناع /$prefix: $prefix بت للشبكة و${128 - prefix} بت للمضيف.';
}

Ipv6Result calculateIpv6(String input) {
  final String text = input.trim();
  if (text.isEmpty) {
    throw Ipv6Exception('أدخل عنوان IPv6 مع القناع، مثال: 2001:db8::1/64');
  }
  final List<String> parts = text.split('/');
  if (parts.length == 1) {
    throw Ipv6Exception('طول القناع ناقص. أضف /عدد البتات، مثال: ${parts[0]}/64');
  }
  if (parts.length > 2) {
    throw Ipv6Exception('يُسمح بشرطة مائلة واحدة فقط. مثال: 2001:db8::1/64');
  }
  final int? prefix = int.tryParse(parts[1].trim());
  if (prefix == null) {
    throw Ipv6Exception('طول القناع «${parts[1]}» ليس رقماً. اكتب رقماً من 0 إلى 128.');
  }
  if (prefix < 0 || prefix > 128) {
    throw Ipv6Exception('طول القناع $prefix خارج المجال. يجب أن يكون بين 0 و128.');
  }
  final List<int>? groups = _parseAddress(parts[0]);
  if (groups == null) {
    throw Ipv6Exception(
      'العنوان «${parts[0]}» غير صالح. مثال صحيح: 2001:db8::1 أو 2001:0db8:0000:0000:0000:0000:0000:0001',
    );
  }
  final List<int> network = _applyPrefix(groups, prefix);
  final List<int> last = _lastAddress(network, prefix);
  return Ipv6Result(
    expanded: _expanded(groups),
    compressed: _compressed(groups),
    prefixLength: prefix,
    network: '${_compressed(network)}/$prefix',
    first: _compressed(network),
    last: _compressed(last),
    type: _typeOf(groups),
    prefixNote: _prefixNote(prefix),
  );
}
