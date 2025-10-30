import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/network_cubit.dart';
import '../bloc/network_state.dart';
import '../bloc/scanner_cubit.dart';
import '../bloc/scanner_state.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ScannerCubit>().initializeScanner();
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<NetworkCubit, NetworkState>(
      listener: (context, state) {
        SnackBar? snackbar;
        if (state.wasOffline && state.isOnline) {
          final textTheme = Theme.of(context).textTheme;

          snackbar = SnackBar(
            content: Text(
              'Back online',
              style: textTheme.titleMedium!.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.normal,
              ),
              textAlign: TextAlign.center,
            ),
            backgroundColor: _getStatusColor(ScannerStatus.success),
            duration: Duration(seconds: 3),
          );
        }

        if (snackbar != null) {
          ScaffoldMessenger.of(context).showSnackBar(snackbar);
        }
      },
      child: Scaffold(
        body: Column(
          children: [
            Expanded(
              child: BlocBuilder<ScannerCubit, ScannerState>(
                builder: (context, state) {
                  return _buildContent(state);
                },
              ),
            ),
            BlocBuilder<NetworkCubit, NetworkState>(
              builder: (context, networkState) {
                if (!networkState.isOffline) return const SizedBox.shrink();
                return _buildOfflineMessage(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOfflineMessage(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.all(8.0),
      color: _getStatusColor(ScannerStatus.error),
      child: Text(
        'No internet connection',
        style: textTheme.titleMedium!.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.normal,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildContent(ScannerState state) {
    switch (state.status) {
      case ScannerStatus.ready:
        return _buildReadyState(state);
      case ScannerStatus.validating:
        return _buildValidateState(state);
      case ScannerStatus.success:
        return _buildSuccessState(state);
      case ScannerStatus.error:
        return _buildErrorState(state);
    }
  }

  Widget _buildReadyState(ScannerState state) {
    return _buildContentState(
      state,
      title: 'Welcome Onboard',
      subtitle: 'Please hold your QR code in front of the scanner below.',
    );
  }

  Widget _buildValidateState(ScannerState state) {
    return _buildContentState(
      state,
      icon: const SizedBox(
        width: 120,
        height: 120,
        child: CircularProgressIndicator(
          strokeWidth: 6,
          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      ),
      title: 'Validating Ticket',
      subtitle: 'Please wait while we verify your ticket.',
    );
  }

  Widget _buildSuccessState(ScannerState state) {
    return _buildContentState(
      state,
      title: 'Successful',
      subtitle:
          'Welcome onboard! '
          'Please proceed safely, and enjoy your journey.',
    );
  }

  Widget _buildErrorState(ScannerState state) {
    return _buildContentState(
      state,
      title: 'Invalid Ticket',
      subtitle:
          state.errorMessage ??
          'The QR code you\'ve provided is invalid.\n'
              'Please check your QR code and try again.',
    );
  }

  Widget _buildContentState(
    ScannerState state, {
    Widget? icon,
    required String title,
    required String subtitle,
  }) {
    return LayoutBuilder(
      builder: (context, _) {
        final textTheme = Theme.of(context).textTheme;

        return Container(
          key: ValueKey(state.status),
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: _getStatusDecoration(state.status),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                title,
                style: textTheme.headlineLarge!.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              icon ?? _buildIconState(state),
              const SizedBox(height: 24),
              Text(
                subtitle,
                style: textTheme.titleLarge!.copyWith(
                  fontWeight: FontWeight.normal,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildIconState(ScannerState state) {
    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 6),
      ),
      child: Icon(_getStatusIcon(state.status), size: 60, color: Colors.white),
    );
  }

  IconData _getStatusIcon(ScannerStatus status) {
    switch (status) {
      case ScannerStatus.ready:
        return Icons.qr_code_scanner;
      case ScannerStatus.validating:
        return Icons.sync;
      case ScannerStatus.success:
        return Icons.check;
      case ScannerStatus.error:
        return Icons.close;
    }
  }

  Color _getStatusColor(ScannerStatus status) {
    switch (status) {
      case ScannerStatus.ready:
        return const Color(0xFF1E4C7B);
      case ScannerStatus.validating:
        return const Color(0xFF1E4C7B);
      case ScannerStatus.success:
        return const Color(0xFF1E6F51);
      case ScannerStatus.error:
        return const Color(0xFFAE1A19);
    }
  }

  BoxDecoration _getStatusDecoration(ScannerStatus status) {
    switch (status) {
      case ScannerStatus.ready:
      case ScannerStatus.validating:
        return BoxDecoration(
          image: const DecorationImage(
            image: AssetImage('assets/background.png'),
            fit: BoxFit.cover,
            opacity: 0.25,
          ),
          color: _getStatusColor(status),
        );
      case ScannerStatus.success:
        return BoxDecoration(color: _getStatusColor(status));
      case ScannerStatus.error:
        return BoxDecoration(color: _getStatusColor(status));
    }
  }
}
