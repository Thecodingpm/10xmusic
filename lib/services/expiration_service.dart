import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ExpirationService extends ChangeNotifier {
  static final ExpirationService instance = ExpirationService._();
  ExpirationService._();

  static const String _installDateKey = 'app_install_date';
  static const String _dismissedKey = 'expiration_warning_dismissed';
  static const int expirationDays = 7;
  static const int warningDays = 2; // Show warning 2 days before expiration

  DateTime? _installDate;
  bool _isDismissed = false;
  
  DateTime? get installDate => _installDate;
  bool get isDismissed => _isDismissed;
  
  int get daysRemaining {
    if (_installDate == null) return expirationDays;
    final expireDate = _installDate!.add(const Duration(days: expirationDays));
    final remaining = expireDate.difference(DateTime.now()).inDays;
    return remaining.clamp(0, expirationDays);
  }

  // Get precise time remaining (for display)
  Duration get timeRemaining {
    if (_installDate == null) return Duration(days: expirationDays);
    final expireDate = _installDate!.add(const Duration(days: expirationDays));
    final remaining = expireDate.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  // Formatted time remaining string (e.g., "6 days 14 hours 23 min")
  String get formattedTimeRemaining {
    final duration = timeRemaining;
    final days = duration.inDays;
    final hours = duration.inHours.remainder(24);
    final minutes = duration.inMinutes.remainder(60);
    
    if (days > 0) {
      if (hours > 0) {
        return '$days days $hours hours';
      }
      return '$days days';
    } else if (hours > 0) {
      if (minutes > 0) {
        return '$hours hours $minutes min';
      }
      return '$hours hours';
    } else if (minutes > 0) {
      return '$minutes minutes';
    } else {
      return 'Expired';
    }
  }
  
  bool get isExpiringSoon => daysRemaining <= warningDays;
  
  bool get isExpired => daysRemaining <= 0;
  
  // Always show the banner (not just when expiring soon) so user always knows days remaining
  bool get shouldShowWarning => !_isDismissed;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final storedDate = prefs.getString(_installDateKey);
    
    if (storedDate != null) {
      _installDate = DateTime.tryParse(storedDate);
    }
    
    final now = DateTime.now();
    
    // Check if this is a fresh rebuild/install
    // We detect this by checking if a "last_rebuild" marker exists
    final lastRebuildMarker = prefs.getString('last_rebuild_marker');
    final currentBuildMarker = _getCurrentBuildMarker();
    
    // If the build marker changed, it means the app was rebuilt - auto-reset!
    final isFreshRebuild = lastRebuildMarker != currentBuildMarker;
    
    if (isFreshRebuild) {
      print('🔄 Fresh rebuild detected! Auto-resetting timer to 7 days...');
      await prefs.setString('last_rebuild_marker', currentBuildMarker);
      await resetInstallDate();
    } else {
      // Not a fresh rebuild, check if we should reset based on expiration
      // Reset install date if:
      // 1. No install date exists
      // 2. Install date is in the future (invalid)
      // 3. App has expired (more than 7 days old)
      final shouldReset = _installDate == null || 
                          _installDate!.isAfter(now) ||
                          _installDate!.isBefore(now.subtract(const Duration(days: expirationDays)));
      
      if (shouldReset) {
        await resetInstallDate();
      }
    }
    
    // NOTE: We DO NOT load dismissed state from prefs anymore
    // This makes the banner always show when app is reopened (session-only dismiss)
    _isDismissed = false;
    
    notifyListeners();
  }

  // Generate a build marker based on current timestamp
  // This changes every time the app is rebuilt
  String _getCurrentBuildMarker() {
    // Use a combination of date to detect different builds
    // In production, you could use build number from package info
    final now = DateTime.now();
    // Create a marker that changes with each build but stays same during app runtime
    return '${now.year}-${now.month}-${now.day}-${now.hour}';
  }

  Future<void> resetInstallDate() async {
    _installDate = DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_installDateKey, _installDate!.toIso8601String());
    // No longer saving dismissed state to prefs - session-only
    _isDismissed = false;
    notifyListeners();
  }

  // Dismiss only for this session (not persistent)
  void dismissWarning() {
    _isDismissed = true;
    // Do NOT save to SharedPreferences - only dismiss for current session
    notifyListeners();
  }

  String get expirationMessage {
    if (daysRemaining == 0) {
      return '⚠️ App expires in ${formattedTimeRemaining}! Rebuild NOW.';
    } else if (daysRemaining == 1) {
      return '⚠️ App expires in ${formattedTimeRemaining}! Rebuild soon.';
    } else {
      return 'ℹ️ App expires in ${formattedTimeRemaining}. Rebuild to refresh.';
    }
  }
}
