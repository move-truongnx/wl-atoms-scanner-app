import 'package:equatable/equatable.dart';

enum NetworkStatus { undefined, online, offline }

class NetworkState extends Equatable {
  final NetworkStatus status;
  final NetworkStatus previousStatus;

  const NetworkState({
    this.status = NetworkStatus.undefined,
    this.previousStatus = NetworkStatus.undefined,
  });

  bool get isOnline => status == NetworkStatus.online;
  bool get wasOnline => previousStatus == NetworkStatus.online;

  bool get isOffline => status == NetworkStatus.offline;
  bool get wasOffline => previousStatus == NetworkStatus.offline;

  NetworkState copyWith({NetworkStatus? status}) {
    return NetworkState(
      status: status ?? this.status,
      previousStatus: this.status,
    );
  }

  @override
  List<Object?> get props => [status, previousStatus];
}
