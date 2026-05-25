import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile_wedding/builder/screen/builder_screen.dart';
import 'package:mobile_wedding/util/const.dart';

Future<void> main() async {
  await initializeDateFormatting('ko_KR');
  runApp(const BuilderApp());
}

class BuilderApp extends StatelessWidget {
  const BuilderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '청첩장 빌더',
      theme: ThemeData(
        fontFamily: 'NotoSansKR',
        colorSchemeSeed: backgroundColor,
      ),
      debugShowCheckedModeBanner: false,
      home: const BuilderScreen(),
    );
  }
}
