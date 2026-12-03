import 'package:bloc/bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/bootstrap.dart';

class _Counter extends Cubit<int> {
  new() : super(0);

  void increment() => emit(state + 1);

  void fail() => addError(StateError('boom'), StackTrace.empty);
}

void main() {
  group('AppBlocObserver', () {
    test('observes changes and errors without throwing', () async {
      final previous = Bloc.observer;
      Bloc.observer = const AppBlocObserver();
      addTearDown(() => Bloc.observer = previous);

      final counter = _Counter();
      addTearDown(counter.close);
      counter
        ..increment()
        ..fail();
      expect(counter.state, 1);
    });
  });

  group('bootstrap', () {
    testWidgets('installs the observer and runs the app', (tester) async {
      final previousObserver = Bloc.observer;
      final previousOnError = FlutterError.onError;
      addTearDown(() {
        Bloc.observer = previousObserver;
        FlutterError.onError = previousOnError;
      });

      await bootstrap(
        () => const Text('app', textDirection: TextDirection.ltr),
      );
      await tester.pump();

      expect(Bloc.observer, isA<AppBlocObserver>());
      expect(find.text('app'), findsOneWidget);
    });

    testWidgets('logs framework errors instead of crashing', (tester) async {
      final previousOnError = FlutterError.onError;
      final previousObserver = Bloc.observer;
      addTearDown(() {
        FlutterError.onError = previousOnError;
        Bloc.observer = previousObserver;
      });
      await bootstrap(() => const SizedBox());
      expect(
        () => FlutterError.onError!(
          FlutterErrorDetails(exception: StateError('x')),
        ),
        returnsNormally,
      );
    });
  });
}
