import 'package:flutter/material.dart';

Route createCyberRoute(Widget page) {
  return PageRouteBuilder(
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      const beginScale = 0.95;
      const endScale = 1.0;
      const curve = Curves.easeOutExpo;

      var twist = Tween(begin: beginScale, end: endScale).chain(CurveTween(curve: curve));
      var fade = Tween(begin: 0.0, end: 1.0).chain(CurveTween(curve: curve));

      return FadeTransition(
        opacity: animation.drive(fade),
        child: ScaleTransition(
          scale: animation.drive(twist),
          child: child,
        ),
      );
    },
    transitionDuration: const Duration(milliseconds: 500),
  );
}
