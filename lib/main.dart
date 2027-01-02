import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import 'app.dart';
import 'data/repository.dart';
import 'data/supabase_repository.dart';
import 'state.dart';
import 'ui/theme.dart';
import 'ui/widgets.dart';

const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseKey = String.fromEnvironment('SUPABASE_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final server = await _serverConfig();
  if (server == null) return runApp(const _MissingConfig());
  await initializeDateFormatting('tr_TR');
  runApp(
    ProviderScope(
      overrides: [repositoryProvider.overrideWithValue(await _openRepository(server))],
      child: const SplitPayApp(),
    ),
  );
}

typedef _Server = ({String url, String key});

/// Build-time values win; otherwise the bundled file, so that a plain `flutter run` works too.
Future<_Server?> _serverConfig() async {
  if (_supabaseUrl.isNotEmpty && _supabaseKey.isNotEmpty) return (url: _supabaseUrl, key: _supabaseKey);
  try {
    final json = jsonDecode(await rootBundle.loadString('assets/config/config.json')) as Map;
    return (url: json['SUPABASE_URL'] as String, key: json['SUPABASE_KEY'] as String);
  } on FlutterError {
    return null; // The file is not in this build.
  }
}

Future<Repository> _openRepository(_Server server) async {
  await Supabase.initialize(url: server.url, publishableKey: server.key);
  return SupabaseRepository(Supabase.instance.client);
}

/// Only a developer sees this: the build was made without the server's address.
class _MissingConfig extends StatelessWidget {
  const _MissingConfig();

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildTheme(Brightness.light),
    darkTheme: buildTheme(Brightness.dark),
    home: const Scaffold(
      body: Guidance(
        title: 'Sunucu ayarı eksik',
        body:
            'assets/config içindeki config.example.json dosyasını config.json olarak kopyala, '
            'doldur ve uygulamayı yeniden derle.',
      ),
    ),
  );
}
