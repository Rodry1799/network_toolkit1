import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// عملية قيد التشغيل مع إمكانية إيقافها.
class RunHandle {
  RunHandle(this.process, this.done);

  final Process process;
  final Future<int> done;

  void kill() {
    try {
      process.kill();
    } on Object {
      // العملية انتهت أصلاً.
    }
  }
}

/// يشغّل أمراً ويبثّ أسطره (stdout و stderr) فور وصولها.
Future<RunHandle> startProcess(
  String executable,
  List<String> arguments, {
  required void Function(String line) onLine,
}) async {
  final Process process = await Process.start(executable, arguments);
  final Completer<int> done = Completer<int>();
  final List<StreamSubscription<String>> subs = <StreamSubscription<String>>[
    process.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen(
      (String line) {
        if (line.trim().isNotEmpty) onLine(line);
      },
    ),
    process.stderr.transform(utf8.decoder).transform(const LineSplitter()).listen(
      (String line) {
        if (line.trim().isNotEmpty) onLine(line);
      },
    ),
  ];
  unawaited(
    process.exitCode.then((int code) {
      for (final StreamSubscription<String> sub in subs) {
        unawaited(sub.cancel());
      }
      if (!done.isCompleted) done.complete(code);
    }),
  );
  return RunHandle(process, done.future);
}

/// يشغّل أمراً وينتظر نتيجته كاملة، ويرجع الأسطر غير الفارغة.
Future<List<String>> runCapture(String executable, List<String> arguments) async {
  final ProcessResult result = await Process.run(executable, arguments);
  final String combined = '${result.stdout}\n${result.stderr}';
  return combined
      .split('\n')
      .map((String line) => line.trim())
      .where((String line) => line.isNotEmpty)
      .toList();
}

/// أول مسار موجود من بين المرشّحين، أو null.
String? firstExistingBinary(List<String> candidates) {
  for (final String path in candidates) {
    if (File(path).existsSync()) return path;
  }
  return null;
}
