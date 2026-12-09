import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/agent/data/datasources/agent_remote_data_source.dart';
import '../../features/agent/data/repositories/agent_repository.dart';
import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/repositories/auth_repository.dart';
import '../../features/kyc/data/datasources/kyc_remote_data_source.dart';
import '../../features/kyc/data/repositories/kyc_repository.dart';
import '../biometric/biometric_service.dart';
import '../network/api_client.dart';
import '../storage/session_storage.dart';

/// Injection de dépendances centrale (RepositoryProvider).
class AppProviders extends StatelessWidget {
  const AppProviders({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final storage = SessionStorage();
    final apiClient = ApiClient(storage: storage);
    final biometricService = BiometricService(storage: storage);
    final agentRepository = AgentRepositoryImpl(AgentRemoteDataSource(apiClient));
    final kycRepository = KycRepositoryImpl(
      remote: KycRemoteDataSource(coreClient: apiClient),
    );
    final authRepository = AuthRepositoryImpl(
      remote: AuthRemoteDataSource(apiClient),
      storage: storage,
      biometricService: biometricService,
    );

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<SessionStorage>.value(value: storage),
        RepositoryProvider<ApiClient>.value(value: apiClient),
        RepositoryProvider<BiometricService>.value(value: biometricService),
        RepositoryProvider<AgentRepository>.value(value: agentRepository),
        RepositoryProvider<KycRepository>.value(value: kycRepository),
        RepositoryProvider<AuthRepository>.value(value: authRepository),
      ],
      child: child,
    );
  }
}
