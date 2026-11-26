import 'package:zombie_shooter/app/app.dart';
import 'package:zombie_shooter/bootstrap.dart';

Future<void> main() async {
  await bootstrap(() => const App());
}
