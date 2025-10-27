import 'package:get_it/get_it.dart';

import 'package:wl_atoms_app_package/core/services/http/base/http_client.dart';
import 'package:wl_atoms_app_package/core/services/http/wl_atoms/http_client.dart';
import 'package:wl_atoms_app_package/core/services/storage/flutter_secure_storage_service.dart';
import 'package:wl_atoms_app_package/core/services/storage/wl_atoms/token_manager.dart';
import 'package:wl_atoms_app_package/data/repositories/booking_repository.dart';
import 'package:wl_atoms_app_package/data/services/booking_service.dart';
import 'package:wl_atoms_app_package/domain/entities/token_credentials.dart';
import 'package:wl_atoms_app_package/domain/repositories/booking_repository.dart';
import 'package:wl_atoms_app_package/domain/services/booking_service.dart';
import 'package:wl_atoms_app_package/domain/services/data_storage_service.dart';
import 'package:wl_atoms_app_package/domain/services/storage_manager.dart';
import 'package:wl_atoms_scanner_app/app/services/scanner_service.dart';

import 'config.dart';

final getIt = GetIt.instance;

Future<void> setupDependencyInjection() async {
  getIt.registerLazySingletonAsync<IDataStorageService>(() async {
    final storage = FlutterSecureStorageService();
    await storage.initialize();
    return storage;
  });

  getIt.registerLazySingletonAsync<IStorageManager<TokenCredentials>>(
    () async => WlAtomsTokenManager(storage: await getIt.getAsync()),
  );

  getIt.registerLazySingletonAsync<IHttpClient>(
    () async => WlAtomsHttpClient(
      baseUrl: AppConfig.wlAtomsApiUrl,
      tokenManager: await getIt.getAsync(),
      certificateData: AppConfig.wlAtomsSslCertificate,
    ),
  );

  getIt.registerLazySingletonAsync<IBookingRepository>(
    () async => BookingRepository(client: await getIt.getAsync()),
  );

  getIt.registerLazySingletonAsync<IBookingService>(
    () async => BookingService(bookingRepository: await getIt.getAsync()),
  );

  getIt.registerSingletonAsync<ScannerService>(() async {
    return ScannerService();
  });

  await getIt.allReady();
}
