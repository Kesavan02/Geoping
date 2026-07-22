import 'package:geolocator/geolocator.dart';

abstract class LocationEvent {
  const LocationEvent();
}

class CheckLocationSettings extends LocationEvent {}

class RequestPermission extends LocationEvent {}

class OpenLocationSettings extends LocationEvent {}

class OpenAppSettings extends LocationEvent {}

class StartLocationTracking extends LocationEvent {}

class StopLocationTracking extends LocationEvent {}

class LocationUpdated extends LocationEvent {
  final Position position;

  const LocationUpdated(this.position);
}
