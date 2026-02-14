import 'dart:async';
import 'package:flutter/foundation.dart';
import 'connectivity_service.dart';
import '../providers/transaction_provider.dart';
import '../providers/category_provider_simple.dart';
import '../providers/budget_provider_simple.dart';
import '../providers/savings_goal_provider.dart';

class SyncService {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  final ConnectivityService _connectivity = ConnectivityService();
  bool _isSyncing = false;
  DateTime? _lastSyncTime;
  
  StreamController<SyncStatus>? _syncStatusController;
  Stream<SyncStatus> get syncStatus {
    _syncStatusController ??= StreamController<SyncStatus>.broadcast();
    return _syncStatusController!.stream;
  }

  bool get isSyncing => _isSyncing;
  DateTime? get lastSyncTime => _lastSyncTime;

  void initialize() {
    _connectivity.initialize();
    _connectivity.connectionStatus.listen((isConnected) {
      if (isConnected && !_isSyncing) {
        _syncWhenOnline();
      }
    });
  }

  Future<void> _syncWhenOnline() async {
    // Attendre un peu pour s'assurer que la connexion est stable
    await Future.delayed(const Duration(seconds: 2));
    
    if (_connectivity.isConnected) {
      await performSync();
    }
  }

  Future<SyncResult> performSync() async {
    if (_isSyncing) {
      return SyncResult(success: false, message: 'Synchronisation déjà en cours');
    }

    if (!_connectivity.isConnected) {
      _notifyStatus(SyncStatus.offline);
      return SyncResult(success: false, message: 'Pas de connexion Internet');
    }

    _isSyncing = true;
    _notifyStatus(SyncStatus.syncing);

    try {
      if (kDebugMode) {
        print('Starting sync...');
      }

      // Simuler une synchronisation (à remplacer par vraie API)
      await Future.delayed(const Duration(seconds: 2));

      _lastSyncTime = DateTime.now();
      _isSyncing = false;
      _notifyStatus(SyncStatus.synced);

      if (kDebugMode) {
        print('Sync completed successfully');
      }

      return SyncResult(
        success: true,
        message: 'Synchronisation réussie',
        timestamp: _lastSyncTime,
      );
    } catch (e) {
      _isSyncing = false;
      _notifyStatus(SyncStatus.error);
      
      if (kDebugMode) {
        print('Sync failed: $e');
      }

      return SyncResult(
        success: false,
        message: 'Erreur de synchronisation: $e',
      );
    }
  }

  void _notifyStatus(SyncStatus status) {
    _syncStatusController?.add(status);
  }

  // Forcer la synchronisation manuelle
  Future<SyncResult> forceSync() async {
    return await performSync();
  }

  // Obtenir le statut actuel
  SyncStatus getCurrentStatus() {
    if (_isSyncing) return SyncStatus.syncing;
    if (!_connectivity.isConnected) return SyncStatus.offline;
    if (_lastSyncTime != null) return SyncStatus.synced;
    return SyncStatus.idle;
  }

  void dispose() {
    _connectivity.dispose();
    _syncStatusController?.close();
  }
}

enum SyncStatus {
  idle,
  syncing,
  synced,
  offline,
  error,
}

class SyncResult {
  final bool success;
  final String message;
  final DateTime? timestamp;

  SyncResult({
    required this.success,
    required this.message,
    this.timestamp,
  });
}
