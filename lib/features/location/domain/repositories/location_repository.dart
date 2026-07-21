import 'package:geolocator/geolocator.dart';

abstract class LocationRepository {
  Future<bool> isServiceEnabled();
  Future<LocationPermission> checkPermission();
  Future<LocationPermission> requestPermission();
  Future<Position> getCurrentLocation();
  Stream<Position> get locationStream;
}
