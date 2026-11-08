import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lectario_app/config/router/app_router.dart';
import 'package:lectario_app/config/theme/app_theme.dart';
import 'package:lectario_app/presentation/shared/app_toast.dart';

Future<void> main() async {
  await dotenv.load();
  // final deleteQuery = db.delete(db.bookshelf);
  // await deleteQuery.go();
  runApp(ProviderScope(child: const MainApp()));
}

class MainApp extends ConsumerWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    final appRouterProvider = ref.watch(goRouterProvider); //Se obtiene el provider para el router

    return MaterialApp.router(
      routerConfig: appRouterProvider,
      debugShowCheckedModeBanner: false,
      theme: AppTheme().getTheme(),
      builder: (context, child) => toastHost(child ?? const SizedBox.shrink()),
    );
  }
}
