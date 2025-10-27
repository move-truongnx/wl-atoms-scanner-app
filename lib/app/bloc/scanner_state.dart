import 'package:equatable/equatable.dart';

enum ScannerStatus { ready, validating, success, error }

class ScannerState extends Equatable {
  final ScannerStatus status;
  final String? statusMessage;
  final String? connectionInfo;
  final String? errorMessage;

  const ScannerState({
    this.status = ScannerStatus.ready,
    this.statusMessage = 'Ready to scan',
    this.connectionInfo,
    this.errorMessage,
  });

  bool get isReady => status == ScannerStatus.ready;
  bool get isValidating => status == ScannerStatus.validating;
  bool get isSuccess => status == ScannerStatus.success;
  bool get hasError => status == ScannerStatus.error;

  ScannerState copyWith({
    ScannerStatus? status,
    String? statusMessage,
    String? connectionInfo,
    String? errorMessage,
  }) {
    return ScannerState(
      status: status ?? this.status,
      statusMessage: statusMessage ?? this.statusMessage,
      connectionInfo: connectionInfo ?? this.connectionInfo,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        statusMessage,
        connectionInfo,
        errorMessage,
      ];
}
