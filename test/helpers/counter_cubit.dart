import 'package:bloc/bloc.dart';

/// A tiny [Cubit] to exercise the bloc observer.
class CounterCubit extends Cubit<int> {
  new() : super(0);

  void increment() => emit(state + 1);

  void fail() => addError(StateError('boom'), StackTrace.empty);
}
