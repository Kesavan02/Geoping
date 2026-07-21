import 'package:geolocator/geolocator.dart';

abstract class LocationState {
  const LocationState();
}

class LocationInitial extends LocationState {}

class LocationChecking extends LocationState {}

class LocationServiceDisabled extends LocationState {}

class LocationPermissionRequired extends LocationState {
  final String message;
  const LocationPermissionRequired(this.message);
}

class LocationTrackingLoading extends LocationState {}

class LocationTrackingSuccess extends LocationState {
  final Position position;
  const LocationTrackingSuccess(this.position);
}

class LocationTrackingError extends LocationState {
  final String errorMessage;
  const LocationTrackingError(this.errorMessage);
}
