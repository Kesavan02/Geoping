import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import '../../domain/repositories/location_repository.dart';
import 'location_event.dart';
import 'location_state.dart';

class LocationBloc extends Bloc<LocationEvent, LocationState> {
  final LocationRepository _locationRepository;
  StreamSubscription<Position>? _locationSubscription;

  LocationBloc(this._locationRepository) : super(LocationInitial()) {
    on<CheckLocationSettings>(_onCheckLocationSettings);
    on<RequestPermission>(_onRequestPermission);
    on<OpenLocationSettings>(_onOpenLocationSettings);
    on<OpenAppSettings>(_onOpenAppSettings);
    on<StartLocationTracking>(_onStartLocationTracking);
    on<StopLocationTracking>(_onStopLocationTracking);
    on<LocationUpdated>(_onLocationUpdated);
  }

  Future<void> _onCheckLocationSettings(
    CheckLocationSettings event,
    Emitter<LocationState> emit,
  ) async {
    emit(LocationChecking());
    try {
      final isEnabled = await _locationRepository.isServiceEnabled();
      if (!isEnabled) {
        emit(LocationServiceDisabled());
        return;
      }

      final permission = await _locationRepository.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        emit(const LocationPermissionRequired('Location permission is required to track your journey.'));
        return;
      }

      add(StartLocationTracking());
    } catch (e) {
      emit(LocationTrackingError(e.toString()));
    }
  }

  Future<void> _onRequestPermission(
    RequestPermission event,
    Emitter<LocationState> emit,
  ) async {
    try {
      final permission = await _locationRepository.requestPermission();
      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        add(StartLocationTracking());
      } else if (permission == LocationPermission.deniedForever) {
        await _locationRepository.openAppSettings();
        emit(const LocationPermissionRequired('Location permission is permanently denied. Please enable it in app settings.'));
      } else {
        emit(const LocationPermissionRequired('Location permission was denied. Please enable it in settings.'));
      }
    } catch (e) {
      emit(LocationTrackingError(e.toString()));
    }
  }

  Future<void> _onOpenLocationSettings(
    OpenLocationSettings event,
    Emitter<LocationState> emit,
  ) async {
    await _locationRepository.openLocationSettings();
  }

  Future<void> _onOpenAppSettings(
    OpenAppSettings event,
    Emitter<LocationState> emit,
  ) async {
    await _locationRepository.openAppSettings();
  }

  void _onStartLocationTracking(
    StartLocationTracking event,
    Emitter<LocationState> emit,
  ) {
    emit(LocationTrackingLoading());
    _locationSubscription?.cancel();
    _locationSubscription = _locationRepository.locationStream.listen(
      (position) {
        add(LocationUpdated(position));
      },
      onError: (error) {
        add(StopLocationTracking());
      },
    );
  }

  void _onStopLocationTracking(
    StopLocationTracking event,
    Emitter<LocationState> emit,
  ) {
    _locationSubscription?.cancel();
    _locationSubscription = null;
    emit(LocationInitial());
  }

  void _onLocationUpdated(
    LocationUpdated event,
    Emitter<LocationState> emit,
  ) {
    emit(LocationTrackingSuccess(event.position));
  }

  @override
  Future<void> close() {
    _locationSubscription?.cancel();
    return super.close();
  }
}
