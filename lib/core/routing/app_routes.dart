import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';

class AppRoutes {
  AppRoutes._();

  static Route<T> fade<T>(Widget page) => PageRouteBuilder<T>(
        pageBuilder: (_, _, _) => page,
        transitionDuration: AppConfig.fadeTransition,
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          child: child,
        ),
      );

  static Route<T> slide<T>(Widget page, {Offset begin = const Offset(1, 0)}) {
    if (defaultTargetPlatform == TargetPlatform.iOS && begin.dy == 0) {
      return CupertinoPageRoute<T>(builder: (_) => page);
    }
    return PageRouteBuilder<T>(
      pageBuilder: (_, _, _) => page,
      transitionDuration: AppConfig.slideTransition,
      transitionsBuilder: (_, animation, _, child) => SlideTransition(
        position: Tween<Offset>(begin: begin, end: Offset.zero).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        ),
        child: child,
      ),
    );
  }

  static Route<T> slideUp<T>(Widget page) =>
      slide<T>(page, begin: const Offset(0, 1));
}
