// lib/core/network/network_info.dart
import 'package:internet_connection_checker/internet_connection_checker.dart';

/// Abstraction over connectivity checks — makes it easy to mock in tests.
abstract class NetworkInfo {
  Future<bool> get isConnected;
  Stream<bool> get onConnectivityChanged;
}

class NetworkInfoImpl implements NetworkInfo {
  final InternetConnectionChecker connectionChecker;

  NetworkInfoImpl(this.connectionChecker);

  @override
  Future<bool> get isConnected => connectionChecker.hasConnection;

  @override
  Stream<bool> get onConnectivityChanged {
    return connectionChecker.onStatusChange.map(
      (status) => status == InternetConnectionStatus.connected,
    );
  }
}
