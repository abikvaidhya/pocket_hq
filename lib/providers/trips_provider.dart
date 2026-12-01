import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../core/constants/hive_boxes.dart';
import '../data/models/trip.dart';
import '../core/widget_sync_bus.dart';
import '../services/notification_service.dart';

class TripsState {
  final List<Trip> trips;
  final Trip? activeTrip;
  final bool tracking;
  final bool loading;
  final String? error;
  final Position? lastPosition;

  const TripsState({
    this.trips = const [],
    this.activeTrip,
    this.tracking = false,
    this.loading = false,
    this.error,
    this.lastPosition,
  });

  TripsState copyWith({
    List<Trip>? trips,
    Trip? activeTrip,
    bool clearActive = false,
    bool? tracking,
    bool? loading,
    String? error,
    Position? lastPosition,
  }) {
    return TripsState(
      trips: trips ?? this.trips,
      activeTrip: clearActive ? null : (activeTrip ?? this.activeTrip),
      tracking: tracking ?? this.tracking,
      loading: loading ?? this.loading,
      error: error,
      lastPosition: lastPosition ?? this.lastPosition,
    );
  }
}

final tripsProvider = StateNotifierProvider<TripsNotifier, TripsState>((ref) {
  return TripsNotifier()..load();
});

class TripsNotifier extends StateNotifier<TripsState> {
  TripsNotifier() : super(const TripsState()) {
    NotificationService.onTripPauseResume = () {
      if (state.activeTrip?.isPaused == true) {
        resumeTrip();
      } else {
        pauseTrip();
      }
    };
    NotificationService.onTripStop = () {
      stopTrip();
    };
  }

  final Geocoding _geocoding = Geocoding();
  StreamSubscription<Position>? _sub;
  Timer? _persistTimer;
  Timer? _tickTimer;
  String? _lastStreetName;
  Trip? _pendingPersistTrip;
  Box<Trip> get _box => Hive.box<Trip>(HiveBoxes.trips);

  void load() {
    final list = _box.values.toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    final activeList = list.where((t) => t.isActive).toList();
    final active = activeList.isEmpty ? null : activeList.first;
    state = state.copyWith(
      trips: list,
      activeTrip: active,
      tracking: active != null,
    );
    if (active != null) {
      _startTickTimer();
      _updateNotification();
    } else {
      _stopTickTimer();
    }
  }

  void _startTickTimer() {
    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final trip = state.activeTrip;
      if (trip != null && trip.isActive && !trip.isPaused) {
        state = state.copyWith(activeTrip: trip);
        _updateNotification();
      }
    });
  }

  void _stopTickTimer() {
    _tickTimer?.cancel();
    _tickTimer = null;
  }

  Future<bool> _ensurePermission() async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      state = state.copyWith(error: 'Location permission denied');
      return false;
    }
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      state = state.copyWith(error: 'Location services are disabled');
      return false;
    }
    return true;
  }

  Future<String?> _reverseGeocode(double lat, double lng) async {
    try {
      List<Placemark> places =
          await _geocoding.placemarkFromCoordinates(lat, lng);
      if (places.isEmpty) return null;
      final p = places.first;
      final parts = [
        p.street,
        p.locality,
        p.administrativeArea,
      ].where((e) => e != null && e.trim().isNotEmpty).map((e) => e!.trim());
      final s = parts.join(', ');
      return s.isEmpty ? null : s;
    } catch (_) {
      return null;
    }
  }

  Future<void> _checkLocationNameChange(
      double lat, double lng, Trip trip) async {
    try {
      List<Placemark> places =
          await _geocoding.placemarkFromCoordinates(lat, lng);
      if (places.isEmpty) return;
      final p = places.first;
      final street = p.street ?? p.locality ?? p.subLocality;
      if (street != null && street.trim().isNotEmpty) {
        final name = street.trim();
        if (_lastStreetName != name) {
          _lastStreetName = name;
          trip.endAddress = name;
          await trip.save();
        }
      }
    } catch (_) {}
  }

  Future<void> startTrip({String? title}) async {
    state = state.copyWith(loading: true, error: null);
    try {
      if (!await _ensurePermission()) {
        state = state.copyWith(loading: false);
        return;
      }

      if (state.activeTrip != null) {
        await stopTrip();
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final address = await _reverseGeocode(pos.latitude, pos.longitude);
      _lastStreetName = address;

      final trip = Trip(
        title: title ??
            'Trip ${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}',
        startedAt: DateTime.now(),
        startAddress: address,
        isActive: true,
        isPaused: false,
        route: [
          TripPoint(
            lat: pos.latitude,
            lng: pos.longitude,
            timestamp: DateTime.now(),
          ),
        ],
      );

      await _box.put(trip.id, trip);
      _pendingPersistTrip = trip;
      load();
      _startTickTimer();
      WidgetSyncBus.notify(WidgetSyncSection.trips);
      state = state.copyWith(
        activeTrip: trip,
        tracking: true,
        loading: false,
        lastPosition: pos,
      );
      _updateNotification();
      _listen();
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error: 'Could not start trip: $e',
      );
    }
  }

  Future<void> pauseTrip() async {
    final trip = state.activeTrip;
    if (trip == null || trip.isPaused) return;

    trip.isPaused = true;
    trip.pauseTimestamps.add(DateTime.now());
    await trip.save();
    _sub?.pause();
    state = state.copyWith(activeTrip: trip);
    _updateNotification();
  }

  Future<void> resumeTrip() async {
    final trip = state.activeTrip;
    if (trip == null || !trip.isPaused) return;

    trip.isPaused = false;
    trip.pauseTimestamps.add(DateTime.now());
    await trip.save();
    if (_sub?.isPaused == true) {
      _sub?.resume();
    } else {
      _listen();
    }
    state = state.copyWith(activeTrip: trip);
    _updateNotification();
  }

  Future<void> _updateNotification() async {
    final trip = state.activeTrip;
    if (trip == null) {
      await NotificationService.instance.cancel(999999);
      return;
    }

    final loc = trip.endAddress ?? trip.startAddress ?? 'Tracking route';
    final shortLoc = loc.length > 35 ? '${loc.substring(0, 32)}…' : loc;
    final status = trip.isPaused ? 'Paused' : 'Moving / Active';
    final body =
        '$status · ${trip.formattedDistance} · ${trip.formattedDuration}\nLocation: $shortLoc';

    await NotificationService.instance.showPersistentTrip(
      id: 999999,
      title: trip.title,
      body: body,
      isPaused: trip.isPaused,
    );
  }

  void _listen() {
    _sub?.cancel();
    _persistTimer?.cancel();
    _persistTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      final trip = _pendingPersistTrip;
      if (trip != null) {
        unawaited(trip.save());
        _updateNotification();
      }
    });
    _sub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5, // meters
      ),
    ).listen((pos) async {
      final trip = state.activeTrip;
      if (trip == null || !trip.isActive) return;

      final last = trip.route.isNotEmpty ? trip.route.last : null;
      if (last != null && !trip.isPaused) {
        final d = _haversineMeters(
          last.lat,
          last.lng,
          pos.latitude,
          pos.longitude,
        );
        if (d >= 3) {
          trip.distanceMeters += d;
        }
      }

      // Add point whether active or paused (counts paused locations in route points)
      trip.route = [
        ...trip.route,
        TripPoint(
          lat: pos.latitude,
          lng: pos.longitude,
          timestamp: DateTime.now(),
        ),
      ];

      if (!trip.isPaused) {
        await _checkLocationNameChange(pos.latitude, pos.longitude, trip);
      }

      _pendingPersistTrip = trip;
      state = state.copyWith(
        activeTrip: trip,
        lastPosition: pos,
      );
      _updateNotification();
    }, onError: (e) {
      state = state.copyWith(error: e.toString());
    });
  }

  Future<void> stopTrip() async {
    _sub?.cancel();
    _sub = null;
    _persistTimer?.cancel();
    _persistTimer = null;
    _stopTickTimer();
    await NotificationService.instance.cancel(999999);

    final trip = state.activeTrip;
    if (trip == null) {
      state = state.copyWith(tracking: false, clearActive: true);
      return;
    }

    trip.isActive = false;
    trip.isPaused = false;
    trip.endedAt = DateTime.now();

    if (trip.route.isNotEmpty) {
      final last = trip.route.last;
      trip.endAddress = await _reverseGeocode(last.lat, last.lng);
    }

    await trip.save();
    _pendingPersistTrip = null;
    load();
    WidgetSyncBus.notify(WidgetSyncSection.trips);
    state = state.copyWith(tracking: false, clearActive: true);
  }

  Future<void> deleteTrip(String id) async {
    if (state.activeTrip?.id == id) {
      await stopTrip();
    }
    await _box.delete(id);
    load();
    WidgetSyncBus.notify(WidgetSyncSection.trips);
  }

  Future<void> renameTrip(String id, String title) async {
    final trip = _box.get(id);
    if (trip == null) return;
    trip.title = title.trim().isEmpty ? trip.title : title.trim();
    await trip.save();
    load();
  }

  static double _haversineMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const r = 6371000.0;
    final dLat = _rad(lat2 - lat1);
    final dLon = _rad(lon2 - lon1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_rad(lat1)) *
            math.cos(_rad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return r * c;
  }

  static double _rad(double deg) => deg * math.pi / 180.0;

  @override
  void dispose() {
    _sub?.cancel();
    _persistTimer?.cancel();
    _stopTickTimer();
    NotificationService.onTripPauseResume = null;
    NotificationService.onTripStop = null;
    final pending = _pendingPersistTrip;
    if (pending != null) unawaited(pending.save());
    super.dispose();
  }
}
