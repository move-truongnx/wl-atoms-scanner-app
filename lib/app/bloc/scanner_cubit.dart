import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:wl_atoms_app_package/core/services/http/wl_atoms/http_client.dart';
import 'package:wl_atoms_app_package/domain/services/booking_service.dart';
import 'package:wl_atoms_scanner_app/app/core/di.dart';
import 'package:wl_atoms_scanner_app/app/services/scanner_service.dart';
import 'network_cubit.dart';
import 'scanner_state.dart';

class ScannerCubit extends Cubit<ScannerState> {
  final player = AudioPlayer();

  late final IBookingService _bookingService;
  final ScannerService _scannerService;

  final NetworkCubit _networkCubit;

  StreamSubscription<String>? _scanSubscription;
  StreamSubscription<String>? _statusSubscription;
  Timer? _autoResetTimer;

  ScannerCubit(this._scannerService, this._networkCubit)
    : super(const ScannerState()) {
    _initialize();
  }

  void _initialize() async {
    _bookingService = await getIt.getAsync();
    _initializeListeners();
  }

  void _initializeListeners() {
    _scanSubscription = _scannerService.scanStream.listen(_onBarcodeScanned);
    _statusSubscription = _scannerService.statusStream.listen(_onStatusChanged);
  }

  void _onBarcodeScanned(String barcode) async {
    _addBreadcrumb(message: 'Scanned: ${barcode}');

    if (!state.isReady || _networkCubit.state.isOffline) return;

    _autoResetTimer?.cancel();

    _addBreadcrumb(message: 'Validating QR code: ${barcode}');
    emit(
      state.copyWith(
        status: ScannerStatus.validating,
        statusMessage: 'Validating ticket',
        errorMessage: null,
      ),
    );

    _validateTicket(barcode);
  }

  void _onStatusChanged(String statusMessage) {
    if (statusMessage.contains('initialized') ||
        statusMessage.contains('Ready')) {
      emit(
        state.copyWith(
          connectionInfo: 'Scanner connected',
          statusMessage: 'Ready to scan',
        ),
      );
    }
  }

  Future<void> _validateTicket(String barcode) async {
    try {
      bool isValid = await _bookingService.validatePassengerTicket(barcode);
      if (!isValid) {
        await Sentry.captureException(
          Exception('Invalid QR code'),
          message: SentryMessage(
            'Result on /booking/passenger_onboard: is_valid=${isValid}',
          ),
        );

        _handleValidationError();
        return;
      }

      _handleValidationSuccess(barcode);
    } catch (e, trace) {
      await Sentry.captureException(
        e,
        stackTrace: trace,
        message: SentryMessage(
          'Exception on /booking/passenger_onboard: ${barcode}',
        ),
      );

      String? errorMessage;
      if (e is WlAtomsApiException) {
        switch (e.error) {
          case WlAtomsApiErrors.invalidBooking:
            errorMessage =
                'The QR code you\'ve provided is currently invalid.\n'
                'Please check your QR code and try again.';
            break;
          case WlAtomsApiErrors.passengerOnboarded:
            errorMessage =
                'The QR code you\'ve provided has already been used today.\n'
                'Please check your QR code and try again.';
            break;
          default:
        }
      }

      _handleValidationError(errorMessage);
    }
  }

  void _handleValidationSuccess(String barcode) async {
    await player.play(AssetSource('sounds/success.mp3'));

    emit(
      state.copyWith(
        status: ScannerStatus.success,
        statusMessage: 'Valid ticket',
        errorMessage: null,
      ),
    );

    _autoResetTimer = Timer(const Duration(seconds: 3), () {
      emit(
        state.copyWith(
          status: ScannerStatus.ready,
          statusMessage: 'Ready to scan',
        ),
      );
    });
  }

  void _handleValidationError([String? errorMessage]) async {
    await player.play(AssetSource('sounds/error.mp3'));

    emit(
      state.copyWith(
        status: ScannerStatus.error,
        statusMessage: 'Invalid ticket',
        errorMessage: errorMessage,
      ),
    );

    _autoResetTimer = Timer(const Duration(seconds: 3), () {
      emit(
        state.copyWith(
          status: ScannerStatus.ready,
          statusMessage: 'Ready to scan',
          errorMessage: null,
        ),
      );
    });
  }

  Future<void> initializeScanner() async {
    _addBreadcrumb(message: 'Initializing scanner');
    emit(
      state.copyWith(
        status: ScannerStatus.ready,
        statusMessage: 'Initializing scanner',
      ),
    );

    try {
      final success = await _scannerService.initialize();

      if (success) {
        _addBreadcrumb(message: 'Ready to scan');

        emit(
          state.copyWith(
            status: ScannerStatus.ready,
            statusMessage: 'Ready to scan',
            connectionInfo: 'Scanner connected',
          ),
        );
      } else {
        _addBreadcrumb(
          message: 'Scanner initialization failed',
          level: SentryLevel.error,
        );

        emit(
          state.copyWith(
            status: ScannerStatus.error,
            statusMessage: 'Scanner initialization failed',
            errorMessage: 'Could not initialize the scanner',
          ),
        );
      }
    } catch (e, trace) {
      await Sentry.captureException(e, stackTrace: trace);

      emit(
        state.copyWith(
          status: ScannerStatus.error,
          statusMessage: 'Scanner error',
          errorMessage: e.toString(),
        ),
      );
    }
  }

  void clearError() {
    if (state.hasError) {
      emit(
        state.copyWith(
          status: ScannerStatus.ready,
          statusMessage: 'Ready to scan',
          errorMessage: null,
        ),
      );
    }
  }

  void _addBreadcrumb({
    required String message,
    SentryLevel level = SentryLevel.info,
  }) async {
    await Sentry.addBreadcrumb(Breadcrumb(level: level, message: message));
  }

  @override
  Future<void> close() {
    _scanSubscription?.cancel();
    _statusSubscription?.cancel();
    _autoResetTimer?.cancel();
    _scannerService.dispose();
    return super.close();
  }
}
