import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:splitpay/app.dart';
import 'package:splitpay/data/demo_repository.dart';
import 'package:splitpay/state.dart';

final testNow = DateTime(2026, 12, 27, 14);

/// Widget tests draw every glyph as a square unless the real fonts are loaded.
Future<void> loadAppFonts() async {
  final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(family['family'] as String);
    for (final font in (family['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

typedef TestApp = ({DemoRepository repository, GoRouter router});

Future<TestApp> pumpApp(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  String? user = 'deniz',
}) async {
  await initializeDateFormatting('tr_TR');
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  tester.platformDispatcher
    ..textScaleFactorTestValue = textScale
    ..platformBrightnessTestValue = brightness;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  final repository = await DemoRepository.create(now: () => testNow);
  repository.actAs(user);
  final container = ProviderContainer(
    overrides: [
      repositoryProvider.overrideWithValue(repository),
      nowProvider.overrideWithValue(() => testNow),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const SplitPayApp()));
  await tester.pumpAndSettle();
  return (repository: repository, router: container.read(routerProvider));
}
