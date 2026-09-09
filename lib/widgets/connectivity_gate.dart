import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../screens/no_connection_screen.dart';
import '../services/api_client.dart';
import '../theme/app_colors.dart';

/// Gates the whole app behind an internet check. The app is online-only, so
/// until the backend is reachable it shows [NoConnectionScreen]; once online it
/// renders [child]. Reachability is probed against the public `/app-config/`
/// endpoint (so it also confirms the configured server URL is reachable).
class ConnectivityGate extends ConsumerStatefulWidget {
  final Widget child;
  const ConnectivityGate({super.key, required this.child});

  @override
  ConsumerState<ConnectivityGate> createState() => _ConnectivityGateState();
}

enum _Status { checking, online, offline }

class _ConnectivityGateState extends ConsumerState<ConnectivityGate> {
  _Status _status = _Status.checking;
  Timer? _retryTimer;

  @override
  void initState() {
    super.initState();
    _check();
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    if (mounted && _status != _Status.online) {
      setState(() => _status = _Status.checking);
    }
    final online = await _hasInternet();
    if (!mounted) return;
    setState(() => _status = online ? _Status.online : _Status.offline);
    if (online) {
      _retryTimer?.cancel();
      _retryTimer = null;
    } else {
      // Keep probing so the app recovers on its own once the network returns.
      _retryTimer ??=
          Timer.periodic(const Duration(seconds: 5), (_) => _check());
    }
  }

  Future<bool> _hasInternet() async {
    try {
      final res = await ref.read(apiClientProvider).get('/app-config/');
      // Any HTTP response (even an error status) proves we reached the server.
      return res.statusCode != null;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    switch (_status) {
      case _Status.online:
        return widget.child;
      case _Status.offline:
        return NoConnectionScreen(onRetry: _check);
      case _Status.checking:
        return const _CheckingScreen();
    }
  }
}

/// Brand-coloured loader shown during the very first connectivity probe.
class _CheckingScreen extends StatelessWidget {
  const _CheckingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: CircularProgressIndicator(color: AppColors.white),
      ),
    );
  }
}
