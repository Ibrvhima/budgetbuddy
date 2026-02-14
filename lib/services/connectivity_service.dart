import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';

class ConnectivityService {
  static final ConnectivityService _instance = ConnectivityService._internal();
  factory ConnectivityService() => _instance;
  ConnectivityService._internal();

  bool _isConnected = true;
  StreamController<bool>? _connectionStatusController;
  Timer? _connectionTimer;

  Stream<bool> get connectionStatus {
    _connectionStatusController ??= StreamController<bool>.broadcast();
    return _connectionStatusController!.stream;
  }

  bool get isConnected => _isConnected;

  void initialize() {
    _checkConnection();
    _startPeriodicCheck();
  }

  void dispose() {
    _connectionTimer?.cancel();
    _connectionStatusController?.close();
  }

  void _checkConnection() async {
    bool newConnectionStatus = await _hasInternetConnection();
    
    if (newConnectionStatus != _isConnected) {
      _isConnected = newConnectionStatus;
      _connectionStatusController?.add(_isConnected);
      
      if (kDebugMode) {
        print('Connectivity changed: ${_isConnected ? "Online" : "Offline"}');
      }
    }
  }

  void _startPeriodicCheck() {
    _connectionTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      _checkConnection();
    });
  }

  Future<bool> _hasInternetConnection() async {
    try {
      // Test de connexion avec plusieurs méthodes
      final result = await Future.any([
        _pingTest(),
        _dnsLookupTest(),
        _httpTest(),
      ]);
      
      return result;
    } catch (e) {
      if (kDebugMode) {
        print('Connectivity check failed: $e');
      }
      return false;
    }
  }

  Future<bool> _pingTest() async {
    try {
      final result = await InternetAddress.lookup('google.com').timeout(const Duration(seconds: 5));
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  Future<bool> _dnsLookupTest() async {
    try {
      final result = await InternetAddress.lookup('8.8.8.8').timeout(const Duration(seconds: 5));
      return result.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  Future<bool> _httpTest() async {
    try {
      final client = HttpClient();
      final request = await client.getUrl(Uri.parse('https://www.google.com'))
          .timeout(const Duration(seconds: 5));
      final response = await request.close().timeout(const Duration(seconds: 5));
      client.close();
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // Méthode simple pour vérifier rapidement
  Future<bool> quickCheck() async {
    try {
      final result = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 2));
      return result.isNotEmpty;
    } catch (e) {
      return false;
    }
  }
}
