import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/biometric/biometric_service.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/services/push_notification_service.dart';
import '../../../../core/storage/session_storage.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../data/repositories/agent_repository.dart';
import '../../domain/bloc/agent_home_bloc.dart';
import '../../domain/bloc/agent_nav_cubit.dart';
import '../../domain/bloc/agent_profile_bloc.dart';
import '../../domain/bloc/commissions_bloc.dart';
import '../../domain/bloc/notifications_bloc.dart';
import 'agent_home_page.dart';
import 'agent_profile_page.dart';
import 'commissions_page.dart';

/// Conteneur principal de l'application Agent (3 onglets) avec
/// rafraîchissement automatique et silencieux en temps réel.
class AgentShellPage extends StatelessWidget {
  const AgentShellPage({super.key, this.initialHomeState});

  final AgentHomeState? initialHomeState;

  @override
  Widget build(BuildContext context) {
    final hasPreloaded = initialHomeState != null &&
        initialHomeState!.status == AgentHomeStatus.loaded;

    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => AgentNavCubit()),
        BlocProvider(
          create: (ctx) {
            final bloc = AgentHomeBloc(
              authRepository: ctx.read<AuthRepository>(),
              agentRepository: ctx.read<AgentRepository>(),
              initialState: initialHomeState,
            );
            if (!hasPreloaded) bloc.add(const AgentHomeLoaded());
            return bloc;
          },
        ),
        BlocProvider(
          create: (ctx) =>
              CommissionsBloc(agentRepository: ctx.read<AgentRepository>())
                ..add(const CommissionsRefreshRequested(silent: true)),
        ),
        BlocProvider(
          create: (ctx) =>
              NotificationsBloc(agentRepository: ctx.read<AgentRepository>())
                ..add(const NotificationsLoaded(silent: true)),
        ),
        BlocProvider(
          create: (ctx) => AgentProfileBloc(
            authRepository: ctx.read<AuthRepository>(),
            biometricService: ctx.read<BiometricService>(),
          )..add(const AgentProfileStarted()),
        ),
      ],
      child: const _AgentShellView(),
    );
  }
}

class _AgentShellView extends StatefulWidget {
  const _AgentShellView();

  @override
  State<_AgentShellView> createState() => _AgentShellViewState();
}

class _AgentShellViewState extends State<_AgentShellView>
    with WidgetsBindingObserver {
  Timer? _liveTimer;
  StreamSubscription<dynamic>? _pushSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startLiveRefresh();
    _ensurePushSubscription();
    _pushSub = PushNotificationService.instance.onForegroundMessage
        .listen((_) => _refreshSilently());
  }

  Future<void> _ensurePushSubscription() async {
    final userId = await context.read<SessionStorage>().getUserId();
    await PushNotificationService.instance.subscribeToUserTopic(userId);
  }

  @override
  void dispose() {
    _pushSub?.cancel();
    _liveTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _startLiveRefresh() {
    _liveTimer?.cancel();
    _liveTimer = Timer.periodic(
      AppConfig.liveRefreshInterval,
      (_) => _refreshSilently(),
    );
  }

  void _refreshSilently() {
    if (!mounted) return;
    context.read<AgentHomeBloc>().add(const AgentHomeLoaded(silent: true));
    context
        .read<CommissionsBloc>()
        .add(const CommissionsRefreshRequested(silent: true));
    context
        .read<NotificationsBloc>()
        .add(const NotificationsLoaded(silent: true));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshSilently();
      _startLiveRefresh();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _liveTimer?.cancel();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Abonne le shell (dont la BottomNavigationBar) aux changements de langue.
    context.locale;
    return BlocBuilder<AgentNavCubit, AgentTab>(
      builder: (context, tab) {
        return Scaffold(
          backgroundColor: AppColors.background,
          body: IndexedStack(
            index: tab.index,
            children: const [
              AgentHomePage(),
              CommissionsPage(),
              AgentProfilePage(),
            ],
          ),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              color: AppColors.white,
              border: Border(
                top: BorderSide(
                  color: AppColors.dividerLight,
                  width: AppDimens.borderThin,
                ),
              ),
            ),
            child: BottomNavigationBar(
              currentIndex: tab.index,
              onTap: (i) {
                final next = AgentTab.values[i];
                context.read<AgentNavCubit>().select(next);
                // Rafraîchissement silencieux immédiat au changement d'onglet.
                if (next == AgentTab.home) {
                  context
                      .read<AgentHomeBloc>()
                      .add(const AgentHomeLoaded(silent: true));
                } else if (next == AgentTab.commissions) {
                  context
                      .read<CommissionsBloc>()
                      .add(const CommissionsRefreshRequested(silent: true));
                }
              },
              backgroundColor: AppColors.white,
              elevation: 0,
              selectedItemColor: AppColors.navyLight,
              unselectedItemColor: AppColors.grey,
              selectedLabelStyle: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.navyLight,
              ),
              unselectedLabelStyle: AppTextStyles.caption,
              type: BottomNavigationBarType.fixed,
              items: [
                BottomNavigationBarItem(
                  icon: const Icon(Icons.home_outlined),
                  activeIcon: const Icon(Icons.home_rounded),
                  label: 'nav.home'.tr(),
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.account_balance_wallet_outlined),
                  activeIcon: const Icon(Icons.account_balance_wallet_rounded),
                  label: 'nav.commissions'.tr(),
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.person_outline_rounded),
                  activeIcon: const Icon(Icons.person_rounded),
                  label: 'nav.profile'.tr(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
