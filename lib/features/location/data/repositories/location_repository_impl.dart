import 'package:geolocator/geolocator.dart';
import '../../domain/repositories/location_repository.dart';
import '../datasources/location_service.dart';

class LocationRepositoryImpl implements LocationRepository {
  final LocationService _locationService;

  LocationRepositoryImpl(this._locationService);

  @override
  Future<bool> isServiceEnabled() => _locationService.isLocationServiceEnabled();

  @override
  Future<LocationPermission> checkPermission() => _locationService.checkPermission();

  @override
  Future<LocationPermission> requestPermission() => _locationService.requestPermission();

  @override
  Future<bool> openLocationSettings() => _locationService.openLocationSettings();

  @override
  Future<bool> openAppSettings() => _locationService.openAppSettings();

  @override
  Future<Position> getCurrentLocation() => _locationService.getCurrentLocation();

  @override
  Stream<Position> get locationStream => _locationService.locationStream;
}
