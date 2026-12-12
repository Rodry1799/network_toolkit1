import 'package:material_ui/material_ui.dart';

import 'platform.dart';
import 'screens/history_screen.dart';
import 'theme.dart';
import 'tool_catalog.dart';

/// الهيكل العام: قائمة جانبية على الشاشات العريضة (ويندوز/تابلت)، وشبكة على الهاتف.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selected = 0;

  void _openHistory(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const HistoryScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    final bool wide = isWindows ? width >= 720 : width >= 900;

    if (!wide) {
      return _PhoneHome(
        onOpenHistory: () => _openHistory(context),
      );
    }

    final bool extended = width >= 1150;
    final ToolDef selected = toolCatalog[_selected];

    return Scaffold(
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _Rail(
              selectedIndex: _selected,
              extended: extended,
              onSelect: (int index) {
                setState(() {
                  _selected = index;
                });
              },
              onOpenHistory: () => _openHistory(context),
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 980),
                  child: selected.builder(null),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Rail extends StatelessWidget {
  const _Rail({
    required this.selectedIndex,
    required this.extended,
    required this.onSelect,
    required this.onOpenHistory,
  });

  final int selectedIndex;
  final bool extended;
  final ValueChanged<int> onSelect;
  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      width: extended ? 280 : 92,
      color: theme.colorScheme.surfaceContainerLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
            child: Row(
              children: <Widget>[
                Icon(Icons.hub_outlined, color: theme.colorScheme.primary),
                if (extended) ...<Widget>[
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Network Toolkit',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: <Widget>[
                IconButton(
                  tooltip: 'السجل',
                  icon: const Icon(Icons.history),
                  onPressed: onOpenHistory,
                ),
                ValueListenableBuilder<ThemeMode>(
                  valueListenable: themeMode,
                  builder: (BuildContext context, ThemeMode mode, Widget? child) {
                    return IconButton(
                      tooltip: 'الوضع: ${themeModeLabel(mode)} — اضغط للتبديل',
                      icon: Icon(themeModeIcon(mode)),
                      onPressed: () {
                        themeMode.value = nextThemeMode(mode);
                      },
                    );
                  },
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: toolCatalog.length,
              itemBuilder: (BuildContext context, int index) {
                final ToolDef tool = toolCatalog[index];
                final bool isSelected = index == selectedIndex;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  child: Material(
                    color: isSelected
                        ? theme.colorScheme.secondaryContainer
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => onSelect(index),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              tool.icon,
                              size: 20,
                              color: isSelected
                                  ? theme.colorScheme.onSecondaryContainer
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                            if (extended) ...<Widget>[
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  tool.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// شاشة الهاتف: شبكة الأدوات كما في الإصدار الأول.
class _PhoneHome extends StatelessWidget {
  const _PhoneHome({required this.onOpenHistory});

  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Network Toolkit'),
        actions: <Widget>[
          IconButton(
            tooltip: 'السجل',
            icon: const Icon(Icons.history),
            onPressed: onOpenHistory,
          ),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: themeMode,
            builder: (BuildContext context, ThemeMode mode, Widget? child) {
              return IconButton(
                tooltip: 'الوضع: ${themeModeLabel(mode)} — اضغط للتبديل',
                icon: Icon(themeModeIcon(mode)),
                onPressed: () {
                  themeMode.value = nextThemeMode(mode);
                },
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: <Widget>[
            Text(
              'أدوات شبكة تعمل على الجهاز نفسه، بلا سيرفر ولا بيانات وهمية.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: toolCatalog.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.98,
              ),
              itemBuilder: (BuildContext context, int index) {
                final ToolDef tool = toolCatalog[index];
                return Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (BuildContext context) => tool.builder(null),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Icon(
                            tool.icon,
                            size: 28,
                            color: theme.colorScheme.primary,
                          ),
                          const Spacer(),
                          Text(
                            tool.title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tool.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
