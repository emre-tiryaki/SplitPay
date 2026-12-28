import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import 'app.dart';
import 'data/demo_repository.dart';
import 'data/repository.dart';
import 'data/supabase_repository.dart';
import 'state.dart';

const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseKey = String.fromEnvironment('SUPABASE_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr_TR');
  runApp(
    ProviderScope(
      overrides: [repositoryProvider.overrideWithValue(await _openRepository())],
      child: const SplitPayApp(),
    ),
  );
}

Future<Repository> _openRepository() async {
  if (_supabaseUrl.isEmpty || _supabaseKey.isEmpty) return DemoRepository.create();
  await Supabase.initialize(url: _supabaseUrl, publishableKey: _supabaseKey);
  return SupabaseRepository(Supabase.instance.client);
}
