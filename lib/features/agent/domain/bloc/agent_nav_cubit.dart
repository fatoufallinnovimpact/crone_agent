import 'package:flutter_bloc/flutter_bloc.dart';

/// Onglets principaux de l'application Agent.
enum AgentTab { home, commissions, profile }

class AgentNavCubit extends Cubit<AgentTab> {
  AgentNavCubit() : super(AgentTab.home);

  void select(AgentTab tab) => emit(tab);
}
