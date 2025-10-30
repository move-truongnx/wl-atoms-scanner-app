import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'package:wl_atoms_app_package/core/services/logging/logging_service.dart';
import 'package:wl_atoms_app_package/package.init.dart';

import 'package:wl_atoms_scanner_app/app/bloc/network_cubit.dart';
import 'package:wl_atoms_scanner_app/app/bloc/scanner_cubit.dart';
import 'package:wl_atoms_scanner_app/app/core/config.dart';
import 'package:wl_atoms_scanner_app/app/core/di.dart';
import 'package:wl_atoms_scanner_app/app/screens/scanner_screen.dart';
import 'package:wl_atoms_scanner_app/app/services/scanner_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  LoggingService.init();
  await dotenv.load(isOptional: true);
  await AppConfig.load();

  initializeMappers();
  await setupDependencyInjection();

  if (AppConfig.sentryDSN.isNotEmpty) {
    await SentryFlutter.init((options) {
      options.dsn = AppConfig.sentryDSN;
      options.sendDefaultPii = true;
    }, appRunner: () => runApp(SentryWidget(child: ScannerApp())));
  } else {
    runApp(ScannerApp());
  }
}

class ScannerApp extends StatelessWidget {
  const ScannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => NetworkCubit()),
        BlocProvider(
          create:
              (context) => ScannerCubit(
                getIt<ScannerService>(),
                context.read<NetworkCubit>(),
              ),
        ),
      ],
      child: MaterialApp(
        title: 'WL ATOMS Scanner',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Color(0xFF1E4C7B)),
          useMaterial3: true,
        ),
        home: const ScannerScreen(),
      ),
    );
  }
}
