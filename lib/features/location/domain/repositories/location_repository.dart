import 'package:geolocator/geolocator.dart';

abstract class LocationRepository {
  Future<bool> isServiceEnabled();
  Future<LocationPermission> checkPermission();
  Future<LocationPermission> requestPermission();
  Future<bool> openLocationSettings();
  Future<bool> openAppSettings();
  Future<Position> getCurrentLocation();
  Stream<Position> get locationStream;
}
