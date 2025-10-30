import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'network_state.dart';

class NetworkCubit extends Cubit<NetworkState> {
  late final InternetConnectionChecker _connectionChecker;
  late final StreamSubscription<InternetConnectionStatus> _subscription;

  NetworkCubit() : super(const NetworkState()) {
    _initialize();
  }

  void _initialize() {
    _connectionChecker = InternetConnectionChecker.createInstance();

    _connectionChecker.addresses = [
      AddressCheckOption(
        uri: Uri.parse('https://www.google.com'),
        timeout: const Duration(seconds: 3),
      ),
    ];

    _subscription = _connectionChecker.onStatusChange.listen(_onStatusChange);
  }

  void _onStatusChange(InternetConnectionStatus status) {
    var networkStatus =
        status == InternetConnectionStatus.disconnected
            ? NetworkStatus.offline
            : NetworkStatus.online;

    emit(state.copyWith(status: networkStatus));
  }

  Future<void> checkNetworkStatus() async {
    try {
      final isConnected = await _connectionChecker.hasConnection;
      emit(
        state.copyWith(
          status: isConnected ? NetworkStatus.online : NetworkStatus.offline,
        ),
      );
    } catch (e) {
      emit(state.copyWith(status: NetworkStatus.offline));
    }
  }

  bool shouldShowBackOnlineMessage() {
    return state.wasOffline == true && !state.isOffline;
  }

  bool shouldShowOfflineMessage() {
    return state.isOffline;
  }

  @override
  Future<void> close() {
    _subscription.cancel();
    return super.close();
  }
}
