import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserLocationContext {
  const UserLocationContext({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.capturedAt,
  });

  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final DateTime capturedAt;

  Map<String, dynamic> toJson() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'accuracyMeters': accuracyMeters,
      'capturedAt': capturedAt.toUtc().toIso8601String(),
    };
  }

  factory UserLocationContext.fromPosition(Position position) {
    return UserLocationContext(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracyMeters: position.accuracy,
      capturedAt: DateTime.now(),
    );
  }
}

class LocationContextService {
  static const _enabledKey = 'location_aware_assistant_enabled';

  Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_enabledKey) ?? false;
  }

  Future<void> setEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, value);
  }

  Future<UserLocationContext?> currentContextIfEnabled() async {
    if (!await isEnabled()) return null;
    return currentContext();
  }

  Future<bool> requestAccess() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      return permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
    } catch (_) {
      return false;
    }
  }

  Future<LocationDebugStatus> debugStatus() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      final permission = await Geolocator.checkPermission();

      String? liveLocationError;
      var canResolveLiveLocation = false;

      if (permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse) {
        try {
          await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              timeLimit: Duration(seconds: 8),
            ),
          );
          canResolveLiveLocation = true;
        } catch (e) {
          liveLocationError = e.toString();
        }
      }

      return LocationDebugStatus(
        serviceEnabled: serviceEnabled,
        permission: permission,
        canResolveLiveLocation: canResolveLiveLocation,
        liveLocationError: liveLocationError,
      );
    } catch (e) {
      return LocationDebugStatus(
        serviceEnabled: false,
        permission: LocationPermission.denied,
        canResolveLiveLocation: false,
        liveLocationError: e.toString(),
      );
    }
  }

  Future<bool> canResolveLiveLocation() async {
    try {
      final hasAccess = await requestAccess();
      if (!hasAccess) return false;

      await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isServiceEnabled() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } catch (_) {
      return false;
    }
  }

  Future<LocationPermission> permissionStatus() async {
    try {
      return await Geolocator.checkPermission();
    } catch (_) {
      return LocationPermission.denied;
    }
  }

  Future<bool> openLocationSettings() async {
    try {
      return await Geolocator.openLocationSettings();
    } catch (_) {
      return false;
    }
  }

  Future<bool> openAppSettings() async {
    try {
      return await Geolocator.openAppSettings();
    } catch (_) {
      return false;
    }
  }

  Future<UserLocationContext?> currentContext() async {
    try {
      final hasAccess = await requestAccess();
      if (!hasAccess) return null;

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );
      return UserLocationContext.fromPosition(position);
    } catch (_) {
      return null;
    }
  }
}

class LocationDebugStatus {
  const LocationDebugStatus({
    required this.serviceEnabled,
    required this.permission,
    required this.canResolveLiveLocation,
    this.liveLocationError,
  });

  final bool serviceEnabled;
  final LocationPermission permission;
  final bool canResolveLiveLocation;
  final String? liveLocationError;
}
