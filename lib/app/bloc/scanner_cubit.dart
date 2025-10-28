import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:wl_atoms_app_package/domain/services/booking_service.dart';
import 'package:wl_atoms_scanner_app/app/core/di.dart';
import '../services/scanner_service.dart';
import 'scanner_state.dart';

class ScannerCubit extends Cubit<ScannerState> {
  late final IBookingService _bookingService;
  final ScannerService _scannerService;
  StreamSubscription<String>? _scanSubscription;
  StreamSubscription<String>? _statusSubscription;
  Timer? _autoResetTimer;

  ScannerCubit(this._scannerService) : super(const ScannerState()) {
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

  void _onBarcodeScanned(String barcode) {
    if (!state.isReady) return;

    _autoResetTimer?.cancel();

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
        _handleValidationError();
        return;
      }

      _handleValidationSuccess(barcode);
    } catch (e, trace) {
      await Sentry.captureException(
        e,
        stackTrace: trace,
        message: SentryMessage('Scanned: ${barcode}'),
      );

      _handleValidationError();
    }
  }

  void _handleValidationSuccess(String barcode) {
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

  void _handleValidationError() {
    emit(
      state.copyWith(
        status: ScannerStatus.error,
        statusMessage: 'Invalid ticket',
        errorMessage: 'Ticket is not valid',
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
    emit(
      state.copyWith(
        status: ScannerStatus.ready,
        statusMessage: 'Initializing scanner',
      ),
    );

    try {
      final success = await _scannerService.initialize();

      if (success) {
        emit(
          state.copyWith(
            status: ScannerStatus.ready,
            statusMessage: 'Ready to scan',
            connectionInfo: 'Scanner connected',
          ),
        );
      } else {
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

  @override
  Future<void> close() {
    _scanSubscription?.cancel();
    _statusSubscription?.cancel();
    _autoResetTimer?.cancel();
    _scannerService.dispose();
    return super.close();
  }
}
