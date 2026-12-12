/// حساب شبكات IPv4 من صيغة CIDR، بلا أي مكتبة خارجية.
class SubnetInputException implements Exception {
  SubnetInputException(this.message);

  final String message;

  @override
  String toString() => message;
}

class SubnetResult {
  const SubnetResult({
    required this.ip,
    required this.prefix,
    required this.network,
    required this.broadcast,
    required this.mask,
    required this.wildcard,
    required this.firstHost,
    required this.lastHost,
    required this.hostCount,
    required this.totalAddresses,
    required this.ipClass,
    required this.scope,
    required this.hostBitsSet,
    required this.maskBinary,
    required this.usableRangeNote,
  });

  final String ip;
  final int prefix;
  final String network;
  final String broadcast;
  final String mask;
  final String wildcard;
  final String firstHost;
  final String lastHost;
  final int hostCount;
  final int totalAddresses;
  final String ipClass;
  final String scope;
  final bool hostBitsSet;
  final String maskBinary;
  final String usableRangeNote;
}

String _ipToString(int value) {
  return '${(value >> 24) & 0xFF}.${(value >> 16) & 0xFF}.${(value >> 8) & 0xFF}.${value & 0xFF}';
}

String _binaryString(int value) {
  final String bits = (value & 0xFFFFFFFF).toRadixString(2).padLeft(32, '0');
  return '${bits.substring(0, 8)}.${bits.substring(8, 16)}.${bits.substring(16, 24)}.${bits.substring(24, 32)}';
}

int _parseOctet(String raw, int index) {
  final String part = raw.trim();
  if (part.isEmpty) {
    throw SubnetInputException(
      'الجزء رقم $index من عنوان IP فارغ. مثال صحيح: 192.168.1.10/24',
    );
  }
  if (!RegExp(r'^\d{1,3}$').hasMatch(part)) {
    throw SubnetInputException(
      'الجزء «$part» ليس رقماً صالحاً. كل جزء من عنوان IP يجب أن يكون رقماً من 0 إلى 255.',
    );
  }
  final int value = int.parse(part);
  if (value > 255) {
    throw SubnetInputException(
      'الجزء «$part» أكبر من 255. كل جزء من عنوان IP يجب أن يكون بين 0 و255.',
    );
  }
  return value;
}

/// يحلّل نصاً مثل `192.168.1.10/24` ويرمي [SubnetInputException] برسالة عربية عند الخطأ.
SubnetResult calculateSubnet(String input) {
  final String text = input.trim();
  if (text.isEmpty) {
    throw SubnetInputException(
      'أدخل عنواناً بصيغة CIDR، مثال: 192.168.1.10/24',
    );
  }

  final List<String> parts = text.split('/');
  if (parts.length > 2) {
    throw SubnetInputException(
      'يُسمح بشرطة مائلة واحدة فقط. الصيغة الصحيحة: 192.168.1.10/24',
    );
  }
  if (parts.length == 1) {
    throw SubnetInputException(
      'طول القناع ناقص. أضف /عدد البتات بعد العنوان، مثال: ${parts[0]}/24',
    );
  }

  final String prefixText = parts[1].trim();
  if (prefixText.isEmpty) {
    throw SubnetInputException(
      'طول القناع بعد الشرطة المائلة فارغ. مثال: ${parts[0]}/24',
    );
  }
  if (!RegExp(r'^\d{1,2}$').hasMatch(prefixText)) {
    throw SubnetInputException(
      'طول القناع «$prefixText» غير صالح. اكتب رقماً من 0 إلى 32.',
    );
  }
  final int prefix = int.parse(prefixText);
  if (prefix < 0 || prefix > 32) {
    throw SubnetInputException(
      'طول القناع $prefix خارج المجال. يجب أن يكون بين 0 و32.',
    );
  }

  final List<String> octetTexts = parts[0].trim().split('.');
  if (octetTexts.length != 4) {
    throw SubnetInputException(
      'عنوان IP يجب أن يتكوّن من أربعة أجزاء مفصولة بنقاط، مثل 192.168.1.10. عندك ${octetTexts.length} جزء.',
    );
  }

  int ip = 0;
  for (int i = 0; i < 4; i++) {
    ip = (ip << 8) | _parseOctet(octetTexts[i], i + 1);
  }

  final int mask = prefix == 0 ? 0 : (0xFFFFFFFF << (32 - prefix)) & 0xFFFFFFFF;
  final int wildcard = (~mask) & 0xFFFFFFFF;
  final int network = ip & mask;
  final int broadcast = (network | wildcard) & 0xFFFFFFFF;
  final int totalAddresses = 1 << (32 - prefix);

  int hostCount;
  String firstHost;
  String lastHost;
  String usableRangeNote;
  if (prefix >= 31) {
    // /31 شبكة نقطة لنقطة، و /32 عنوان واحد.
    hostCount = prefix == 31 ? 2 : 1;
    firstHost = _ipToString(network);
    lastHost = _ipToString(broadcast);
    usableRangeNote = prefix == 31
        ? 'شبكة /31 مخصّصة لرابط نقطة لنقطة: العنوانان صالحان للاستخدام.'
        : 'قناع /32 يعني عنواناً واحداً فقط، بلا شبكة ولا بث.';
  } else {
    hostCount = totalAddresses - 2;
    firstHost = _ipToString(network + 1);
    lastHost = _ipToString(broadcast - 1);
    usableRangeNote = 'عدد المضيفين الصالحين = $totalAddresses − 2 (عنوان الشبكة وعنوان البث غير قابلين للاستخدام).';
  }

  final int firstOctet = (ip >> 24) & 0xFF;
  String ipClass;
  if (firstOctet == 0) {
    ipClass = 'محجوز (0.0.0.0/8)';
  } else if (firstOctet <= 126) {
    ipClass = 'الفئة A (1–126)';
  } else if (firstOctet == 127) {
    ipClass = 'حلقة محلية Loopback (127/8)';
  } else if (firstOctet <= 191) {
    ipClass = 'الفئة B (128–191)';
  } else if (firstOctet <= 223) {
    ipClass = 'الفئة C (192–223)';
  } else if (firstOctet <= 239) {
    ipClass = 'الفئة D — بث متعدد Multicast (224–239)';
  } else {
    ipClass = 'الفئة E — محجوز (240–255)';
  }

  String scope;
  if ((ip & 0xFF000000) == 0x0A000000) {
    scope = 'خاص — RFC 1918 (10.0.0.0/8)';
  } else if ((ip & 0xFFF00000) == 0xAC100000) {
    scope = 'خاص — RFC 1918 (172.16.0.0/12)';
  } else if ((ip & 0xFFFF0000) == 0xC0A80000) {
    scope = 'خاص — RFC 1918 (192.168.0.0/16)';
  } else if ((ip & 0xFF000000) == 0x7F000000) {
    scope = 'محلي — Loopback';
  } else if ((ip & 0xFFFF0000) == 0xA9FE0000) {
    scope = 'محلي — Link-local (169.254.0.0/16)';
  } else if ((ip & 0xF0000000) == 0xE0000000) {
    scope = 'عام — Multicast';
  } else {
    scope = 'عام — عنوان قابل للتوجيه على الإنترنت';
  }

  return SubnetResult(
    ip: _ipToString(ip),
    prefix: prefix,
    network: _ipToString(network),
    broadcast: _ipToString(broadcast),
    mask: _ipToString(mask),
    wildcard: _ipToString(wildcard),
    firstHost: firstHost,
    lastHost: lastHost,
    hostCount: hostCount,
    totalAddresses: totalAddresses,
    ipClass: ipClass,
    scope: scope,
    hostBitsSet: (ip & wildcard) != 0,
    maskBinary: _binaryString(mask),
    usableRangeNote: usableRangeNote,
  );
}

/// يستخرج عنوان الشبكة /24 من عنوان IP محلي، لاستخدامه في فحص المنافذ.
String? base24FromIp(String? ip) {
  if (ip == null) return null;
  final List<String> parts = ip.split('.');
  if (parts.length != 4) return null;
  for (final String part in parts) {
    final int? value = int.tryParse(part);
    if (value == null || value < 0 || value > 255) return null;
  }
  return '${parts[0]}.${parts[1]}.${parts[2]}';
}
