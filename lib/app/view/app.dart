import 'package:material_ui/material_ui.dart';
import 'package:zombie_shooter/l10n/l10n.dart';

class App extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(useMaterial3: true),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const Scaffold(body: Center(child: _Placeholder())),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Text(context.l10n.appTitle);
}
