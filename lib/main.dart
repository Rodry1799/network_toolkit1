import 'package:material_ui/material_ui.dart';

import 'src/history.dart';
import 'src/shell.dart';
import 'src/theme.dart';

void main() {
  historyStore.load();
  runApp(const NetworkToolkitApp());
}

class NetworkToolkitApp extends StatelessWidget {
  const NetworkToolkitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeMode,
      builder: (BuildContext context, ThemeMode mode, Widget? child) {
        return MaterialApp(
          title: 'Network Toolkit',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(Brightness.light),
          darkTheme: buildAppTheme(Brightness.dark),
          themeMode: mode,
          locale: const Locale('ar'),
          supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const AppShell(),
        );
      },
    );
  }
}
