import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile_wedding/builder/screen/builder_screen.dart';
import 'package:mobile_wedding/router/app_router.dart';
import 'package:mobile_wedding/screen/image_viewer_screen.dart';
import 'package:mobile_wedding/util/const.dart';

Future<void> main() async {
  await initializeDateFormatting('ko_KR');
  runApp(const BuilderApp());
}

class BuilderApp extends StatelessWidget {
  const BuilderApp({super.key});

  @override
  Widget build(BuildContext context) {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (context, state) => const BuilderScreen()),
        GoRoute(
          path: '/viewer',
          pageBuilder: (context, state) {
            final params = state.extra as ImageViewerParams?;
            return CustomTransitionPage(
              key: state.pageKey,
              child: ImageViewerScreen(params: params),
              transitionsBuilder: (
                context,
                animation,
                secondaryAnimation,
                child,
              ) {
                return FadeTransition(opacity: animation, child: child);
              },
            );
          },
        ),
      ],
    );

    return MaterialApp.router(
      title: '청첩장 빌더',
      theme: ThemeData(
        fontFamily: 'NotoSansKR',
        colorSchemeSeed: backgroundColor,
      ),
      debugShowCheckedModeBanner: false,
      routerConfig: router,
    );
  }
}
