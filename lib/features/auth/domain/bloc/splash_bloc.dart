import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../data/repositories/auth_repository.dart';

enum SplashDestination { pending, login, pin }

sealed class SplashEvent extends Equatable {
  const SplashEvent();
  @override
  List<Object?> get props => [];
}

class SplashStarted extends SplashEvent {
  const SplashStarted();
}

class SplashState extends Equatable {
  const SplashState({this.destination = SplashDestination.pending});
  final SplashDestination destination;
  @override
  List<Object?> get props => [destination];
}

/// Décide de l'écran d'entrée : numéro mémorisé → PIN/biométrie, sinon login.
class SplashBloc extends Bloc<SplashEvent, SplashState> {
  SplashBloc({required AuthRepository authRepository})
      : _auth = authRepository,
        super(const SplashState()) {
    on<SplashStarted>(_onStarted);
  }

  final AuthRepository _auth;

  Future<void> _onStarted(SplashStarted event, Emitter<SplashState> emit) async {
    final results = await Future.wait([
      _auth.hasRestorableSession(),
      Future.delayed(AppConfig.splashMinDuration),
    ]);
    final restorable = results.first as bool;
    emit(SplashState(
      destination: restorable ? SplashDestination.pin : SplashDestination.login,
    ));
  }
}
