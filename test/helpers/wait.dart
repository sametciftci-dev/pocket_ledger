import 'package:flutter_bloc/flutter_bloc.dart';

/// The cubit's state once [test] holds, now or after later changes.
Future<S> until<S>(BlocBase<S> bloc, bool Function(S) test) =>
    test(bloc.state) ? Future.value(bloc.state) : bloc.stream.firstWhere(test);
