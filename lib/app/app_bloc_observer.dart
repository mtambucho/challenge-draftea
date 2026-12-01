import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';

/// Logs the errors the Cubits report with `addError`: failures that are not
/// one of the declared repository errors, that is, bugs. The user still sees
/// an error state; this keeps the cause from being lost.
class AppBlocObserver extends BlocObserver {
  const new();

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    log(
      'Unexpected error in ${bloc.runtimeType}',
      name: 'pokedex',
      error: error,
      stackTrace: stackTrace,
    );
    super.onError(bloc, error, stackTrace);
  }
}
