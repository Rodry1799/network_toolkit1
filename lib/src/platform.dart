import 'dart:io';

bool get isAndroid => Platform.isAndroid;
bool get isWindows => Platform.isWindows;
bool get isLinux => Platform.isLinux;
bool get isMacOS => Platform.isMacOS;
bool get isDesktop => isWindows || isLinux || isMacOS;

/// اسم النظام بالعربية للعرض في الواجهة.
String get platformLabel {
  if (isAndroid) return 'أندرويد';
  if (isWindows) return 'ويندوز';
  if (isLinux) return 'لينكس';
  if (isMacOS) return 'ماك';
  return Platform.operatingSystem;
}
