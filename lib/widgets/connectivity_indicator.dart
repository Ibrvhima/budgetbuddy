import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/connectivity_service.dart';
import '../services/sync_service.dart';

class ConnectivityIndicator extends StatefulWidget {
  final bool showSyncButton;
  final VoidCallback? onSyncPressed;

  const ConnectivityIndicator({
    super.key,
    this.showSyncButton = true,
    this.onSyncPressed,
  });

  @override
  State<ConnectivityIndicator> createState() => _ConnectivityIndicatorState();
}

class _ConnectivityIndicatorState extends State<ConnectivityIndicator> {
  final ConnectivityService _connectivity = ConnectivityService();
  final SyncService _syncService = SyncService();
  
  bool _isConnected = true;
  SyncStatus _syncStatus = SyncStatus.idle;

  @override
  void initState() {
    super.initState();
    _connectivity.initialize();
    _syncService.initialize();
    
    _connectivity.connectionStatus.listen((isConnected) {
      if (mounted) {
        setState(() {
          _isConnected = isConnected;
        });
      }
    });
    
    _syncService.syncStatus.listen((status) {
      if (mounted) {
        setState(() {
          _syncStatus = status;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: _getBackgroundColor(),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _getBorderColor(),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          _buildStatusIcon(),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _getStatusText(),
                  style: TextStyle(
                    color: _getTextColor(),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (_syncService.lastSyncTime != null && _isConnected)
                  Text(
                    'Dernière sync: ${_formatTime(_syncService.lastSyncTime!)}',
                    style: TextStyle(
                      color: _getTextColor().withOpacity(0.7),
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
          if (widget.showSyncButton && _isConnected && _syncStatus != SyncStatus.syncing)
            _buildSyncButton(),
        ],
      ),
    );
  }

  Widget _buildStatusIcon() {
    IconData icon;
    Color color;

    switch (_syncStatus) {
      case SyncStatus.syncing:
        icon = Icons.sync;
        color = Colors.blue;
        break;
      case SyncStatus.error:
        icon = Icons.error;
        color = Colors.red;
        break;
      case SyncStatus.offline:
        icon = Icons.cloud_off;
        color = Colors.orange;
        break;
      case SyncStatus.synced:
        icon = Icons.cloud_done;
        color = Colors.green;
        break;
      default:
        icon = _isConnected ? Icons.cloud : Icons.cloud_off;
        color = _isConnected ? Colors.green : Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        icon,
        color: color,
        size: 20,
      ),
    );
  }

  Widget _buildSyncButton() {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        if (widget.onSyncPressed != null) {
          widget.onSyncPressed!();
        } else {
          _syncService.forceSync();
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.refresh,
              color: Colors.white,
              size: 16,
            ),
            const SizedBox(width: 6),
            Text(
              'Sync',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getStatusText() {
    switch (_syncStatus) {
      case SyncStatus.syncing:
        return 'Synchronisation...';
      case SyncStatus.error:
        return 'Erreur de synchronisation';
      case SyncStatus.offline:
        return 'Mode hors ligne';
      case SyncStatus.synced:
        return 'Synchronisé';
      default:
        return _isConnected ? 'En ligne' : 'Hors ligne';
    }
  }

  Color _getBackgroundColor() {
    switch (_syncStatus) {
      case SyncStatus.syncing:
        return Colors.blue.withOpacity(0.1);
      case SyncStatus.error:
        return Colors.red.withOpacity(0.1);
      case SyncStatus.offline:
        return Colors.orange.withOpacity(0.1);
      case SyncStatus.synced:
        return Colors.green.withOpacity(0.1);
      default:
        return _isConnected ? Colors.green.withOpacity(0.1) : Colors.grey.withOpacity(0.1);
    }
  }

  Color _getBorderColor() {
    switch (_syncStatus) {
      case SyncStatus.syncing:
        return Colors.blue.withOpacity(0.3);
      case SyncStatus.error:
        return Colors.red.withOpacity(0.3);
      case SyncStatus.offline:
        return Colors.orange.withOpacity(0.3);
      case SyncStatus.synced:
        return Colors.green.withOpacity(0.3);
      default:
        return _isConnected ? Colors.green.withOpacity(0.3) : Colors.grey.withOpacity(0.3);
    }
  }

  Color _getTextColor() {
    switch (_syncStatus) {
      case SyncStatus.syncing:
        return Colors.blue;
      case SyncStatus.error:
        return Colors.red;
      case SyncStatus.offline:
        return Colors.orange;
      case SyncStatus.synced:
        return Colors.green;
      default:
        return _isConnected ? Colors.green : Colors.grey;
    }
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inMinutes < 1) {
      return 'À l\'instant';
    } else if (difference.inHours < 1) {
      return 'Il y a ${difference.inMinutes} min';
    } else if (difference.inDays < 1) {
      return 'Il y a ${difference.inHours}h';
    } else {
      return 'Il y a ${difference.inDays}j';
    }
  }
}
