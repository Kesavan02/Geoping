part of '../presentation/screens/live_map_screen.dart';

mixin LiveMapController on State<LiveMapScreen>, WidgetsBindingObserver {
  GoogleMapController? _mapController;
  LatLng? _destination;
  double _alarmRadius = 500; // in meters
  bool _isAlarmActive = false;
  bool _alarmTriggered = false; // Guard against multiple firings
  double? _distanceToDestination;
  bool _followUser = true;
  MapType _currentMapType = MapType.normal;
  final NotificationService _notificationService = NotificationService();
  StreamSubscription? _overlaySub;
  Position? _currentPosition;

  final PlacesService _placesService = PlacesService();
  final TextEditingController _searchController = TextEditingController();
  List<PlacePrediction> _predictions = [];
  bool _isSearching = false;
  Timer? _debounce;
  bool _isSearchExpanded = false;
  final FocusNode _searchFocusNode = FocusNode();

  bool _isLocationDialogOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _notificationService.init();
    _loadMapType();
    _loadSavedAlarmState();

    // Listen to messages from the overlay
    _overlaySub = FlutterOverlayWindow.overlayListener.listen((event) {
      if (event is Map && event['action'] == 'reopen') {
        _bringAppToForeground();
      }
    });

    final locState = context.read<LocationBloc>().state;
    if (locState is LocationTrackingSuccess) {
      _currentPosition = locState.position;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final state = context.read<LocationBloc>().state;
        _checkAndShowLocationDialog(context, state);
      }
    });
  }

  void _checkAndShowLocationDialog(BuildContext context, LocationState state) {
    if (!mounted) return;
    if (state is LocationServiceDisabled || state is LocationPermissionRequired) {
      if (!_isLocationDialogOpen) {
        _isLocationDialogOpen = true;
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) {
            final isServiceDisabled = state is LocationServiceDisabled;
            final title = isServiceDisabled
                ? 'Location Services Disabled'
                : 'Location Permission Required';
            final message = isServiceDisabled
                ? 'Location (GPS) is currently disabled on your device. Bus Alarmer requires Location Services to track your journey and trigger arrival alarms.'
                : (state is LocationPermissionRequired
                    ? state.message
                    : 'Location permission is required to track your journey.');

            return PopScope(
              canPop: false,
              child: AlertDialog(
                backgroundColor: Colors.grey[900],
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                icon: CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.amberAccent.withValues(alpha: 0.15),
                  child: const Icon(
                    Icons.location_off_rounded,
                    color: Colors.amberAccent,
                    size: 32,
                  ),
                ),
                title: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
                content: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                actionsAlignment: MainAxisAlignment.center,
                actions: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.amberAccent,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 4,
                        ),
                        icon: Icon(
                          isServiceDisabled
                              ? Icons.location_off
                              : Icons.verified_user,
                          size: 20,
                        ),
                        label: Text(
                          isServiceDisabled
                              ? 'Turn On Location (GPS)'
                              : 'Grant Permission',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        onPressed: () {
                          if (isServiceDisabled) {
                            context
                                .read<LocationBloc>()
                                .add(OpenLocationSettings());
                          } else {
                            context
                                .read<LocationBloc>()
                                .add(RequestPermission());
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white70,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text(
                          "I've Enabled It / Check Again",
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        onPressed: () {
                          context
                              .read<LocationBloc>()
                              .add(CheckLocationSettings());
                        },
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ).then((_) {
          _isLocationDialogOpen = false;
        });
      }
    } else {
      if (_isLocationDialogOpen) {
        _isLocationDialogOpen = false;
        Navigator.of(context, rootNavigator: true).pop();
      }
    }
  }

  Future<void> _bringAppToForeground() async {
    final channel = MethodChannel('com.example.geoping/reopen');
    try {
      await channel.invokeMethod('bringToForeground');
    } catch (e) {
      debugPrint('Error bringing app to foreground: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && _isAlarmActive) {
      _showOverlay();
    } else if (state == AppLifecycleState.resumed) {
      _hideOverlay();
      // Re-evaluate location permission settings automatically when resuming
      context.read<LocationBloc>().add(CheckLocationSettings());
    }
  }

  Future<void> _showOverlay() async {
    final hasPermission = await FlutterOverlayWindow.isPermissionGranted();
    if (!hasPermission) {
      await FlutterOverlayWindow.requestPermission();
    }
    final isActive = await FlutterOverlayWindow.isActive();
    if (!isActive) {
      await FlutterOverlayWindow.showOverlay(
        height: 160,
        width: 160,
        alignment: OverlayAlignment.centerRight,
        flag: OverlayFlag.defaultFlag,
        startPosition: const OverlayPosition(0, -100),
        positionGravity: PositionGravity.auto,
        enableDrag: true,
      );
    }
    _pushOverlayData();
  }

  Future<void> _hideOverlay() async {
    final isActive = await FlutterOverlayWindow.isActive();
    if (isActive) {
      await FlutterOverlayWindow.closeOverlay();
    }
  }

  void _pushOverlayData() {
    final destName = _searchController.text.isNotEmpty
        ? _searchController.text
        : 'Destination';
    final stats = ETACalculator.calculateStats(
      distanceMeters: _distanceToDestination,
      speedMps: _currentPosition?.speed,
    );
    final screenWidth = MediaQuery.of(context).size.width;
    final data = OverlayData(
      distanceMeters: _distanceToDestination,
      destLatitude: _destination?.latitude,
      destLongitude: _destination?.longitude,
      currentLatitude: _currentPosition?.latitude,
      currentLongitude: _currentPosition?.longitude,
      alarmRadius: _alarmRadius,
      destinationName: destName,
      speedMps: _currentPosition?.speed,
      etaText: stats.etaText,
      screenWidth: screenWidth,
    );
    FlutterOverlayWindow.shareData(data.toMap());
  }

  Future<void> _loadMapType() async {
    final prefs = await SharedPreferences.getInstance();
    final mapTypeName = prefs.getString('map_type');
    if (mapTypeName != null) {
      final savedType = MapType.values.firstWhere(
        (e) => e.name == mapTypeName,
        orElse: () => MapType.normal,
      );
      setState(() {
        _currentMapType = savedType;
      });
    }
  }

  Future<void> _saveMapType(MapType type) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('map_type', type.name);
  }

  Future<void> _loadSavedAlarmState() async {
    final prefs = await SharedPreferences.getInstance();
    final isActive = prefs.getBool('alarm_active') ?? false;
    if (isActive) {
      final lat = prefs.getDouble('alarm_destination_lat');
      final lng = prefs.getDouble('alarm_destination_lng');
      final name = prefs.getString('alarm_destination_name') ?? '';
      final radius = prefs.getDouble('alarm_radius') ?? 500.0;

      if (lat != null && lng != null) {
        double? initialDistance;
        if (_currentPosition != null) {
          initialDistance = Geolocator.distanceBetween(
            _currentPosition!.latitude,
            _currentPosition!.longitude,
            lat,
            lng,
          );
        }

        setState(() {
          _destination = LatLng(lat, lng);
          _alarmRadius = radius;
          _isAlarmActive = true;
          _alarmTriggered = false;
          _searchController.text = name;
          _isSearchExpanded = true;
          _distanceToDestination = initialDistance;
        });

        // Re-register native geofence (in case it got cleared or needs refresh)
        _registerGeofence();

        // Pan map camera to destination
        _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(_destination!, 15),
        );
      }
    } else {
      final lat = prefs.getDouble('alarm_destination_lat');
      final lng = prefs.getDouble('alarm_destination_lng');
      final name = prefs.getString('alarm_destination_name') ?? '';
      final radius = prefs.getDouble('alarm_radius') ?? 500.0;
      if (lat != null && lng != null) {
        setState(() {
          _destination = LatLng(lat, lng);
          _alarmRadius = radius;
          _searchController.text = name;
          _isSearchExpanded = true;
        });
      }
    }
  }

  Future<void> _saveAlarmState() async {
    final prefs = await SharedPreferences.getInstance();
    if (_destination != null) {
      await prefs.setDouble('alarm_destination_lat', _destination!.latitude);
      await prefs.setDouble('alarm_destination_lng', _destination!.longitude);
      await prefs.setString('alarm_destination_name', _searchController.text);
      await prefs.setDouble('alarm_radius', _alarmRadius);
      await prefs.setBool('alarm_active', _isAlarmActive);
    }
  }

  Future<void> _clearSavedAlarmState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('alarm_active', false);
  }

  void _showSavePlaceDialog() {
    if (_destination == null) return;
    showDialog(
      context: context,
      builder: (context) => SavePlaceDialog(
        address: _searchController.text,
        onSave: _saveNewPlace,
      ),
    );
  }

  void _saveNewPlace(String name) {
    if (_destination == null) return;
    final profileState = context.read<ProfileBloc>().state;
    if (profileState is ProfileLoaded) {
      final newPlace = SavedPlace(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        address: _searchController.text,
        latitude: _destination!.latitude,
        longitude: _destination!.longitude,
      );

      final updatedList = List<SavedPlace>.from(profileState.profile.savedPlaces)
        ..add(newPlace);

      final updatedProfile = profileState.profile.copyWith(savedPlaces: updatedList);
      context.read<ProfileBloc>().add(UpdateProfile(updatedProfile));

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved "$name" successfully!')),
      );
    }
  }

  void _removeSavedPlace(SavedPlace place) {
    final profileState = context.read<ProfileBloc>().state;
    if (profileState is ProfileLoaded) {
      final updatedList = List<SavedPlace>.from(profileState.profile.savedPlaces)
        ..removeWhere((p) => p.id == place.id);

      final updatedProfile = profileState.profile.copyWith(savedPlaces: updatedList);
      context.read<ProfileBloc>().add(UpdateProfile(updatedProfile));

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Removed "${place.name}" from saved places.')),
      );
    }
  }

  Widget _buildSavedPlacesChips(ThemeData theme, List<SavedPlace> savedPlaces) {
    return SavedPlacesChips(
      savedPlaces: savedPlaces,
      isAlarmActive: _isAlarmActive,
      onPlaceSelected: (place) {
        setState(() {
          _destination = LatLng(place.latitude, place.longitude);
          _searchController.text = place.address;
          _followUser = false;
          _predictions = [];
        });
        _saveAlarmState();
        _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(_destination!, 15),
        );
      },
    );
  }

  void _showSavedPlacesBottomSheet(List<SavedPlace> savedPlaces) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return SavedPlacesBottomSheet(
          savedPlaces: savedPlaces,
          isAlarmActive: _isAlarmActive,
          onPlaceSelected: (place) {
            setState(() {
              _destination = LatLng(place.latitude, place.longitude);
              _searchController.text = place.address;
              _followUser = false;
              _predictions = [];
            });
            _saveAlarmState();
            _mapController?.animateCamera(
              CameraUpdate.newLatLngZoom(_destination!, 15),
            );
          },
          onPlaceDeleted: _removeSavedPlace,
        );
      },
    );
  }

  @override
  void dispose() {
    _overlaySub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _mapController?.dispose();
    _notificationService.stopAlarm();
    _searchController.dispose();
    _debounce?.cancel();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    if (_destination != null) {
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(_destination!, 15),
      );
    }
  }

  void _moveToCurrentLocation() {
    final state = context.read<LocationBloc>().state;
    if (state is LocationTrackingSuccess) {
      _mapController?.animateCamera(
        CameraUpdate.newLatLng(
          LatLng(state.position.latitude, state.position.longitude),
        ),
      );
      setState(() => _followUser = true);
    }
  }

  void _onTapMap(LatLng position) {
    if (_isAlarmActive) return;
    setState(() {
      _destination = position;
      _distanceToDestination = null;
      _searchController.text =
          'Selected on Map (${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)})';
      _predictions = [];
      _followUser = false;
    });
    _saveAlarmState();
  }

  void _clearDestination() {
    final wasActive = _isAlarmActive;
    setState(() {
      _destination = null;
      _isAlarmActive = false;
      _distanceToDestination = null;
      _searchController.clear();
      _predictions = [];
      _isSearchExpanded = false;
    });
    _clearSavedAlarmState();
    if (wasActive) {
      _unregisterGeofence();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Alarm deactivated.')));
    }
  }

  Future<bool> _checkAndRequestAlwaysPermission() async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.always) {
      return true;
    }
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.always) {
        return true;
      }
    }
    // Note: Request permission directly for background location if possible.
    // Geofencing plugin requires always permission.
    return false;
  }

  Future<void> _registerGeofence() async {
    if (_destination == null) return;
    try {
      final geofence = Geofence(
        id: 'bus_alarm_destination',
        location: Location(
          latitude: _destination!.latitude,
          longitude: _destination!.longitude,
        ),
        radiusMeters: _alarmRadius,
        triggers: {GeofenceEvent.enter},
        iosSettings: const IosGeofenceSettings(),
        androidSettings: const AndroidGeofenceSettings(
          initialTriggers: {GeofenceEvent.enter},
        ),
      );
      await NativeGeofenceManager.instance.createGeofence(
        geofence,
        geofenceCallback,
      );
      debugPrint('Native geofence registered successfully.');
    } catch (e) {
      debugPrint('Error registering native geofence: $e');
    }
  }

  Future<void> _unregisterGeofence() async {
    try {
      await NativeGeofenceManager.instance.removeGeofenceById(
        'bus_alarm_destination',
      );
      debugPrint('Native geofence removed successfully.');
    } catch (e) {
      debugPrint('Error removing native geofence: $e');
    }
  }

  Future<void> _toggleAlarm(Position? currentPosition) async {
    if (_isAlarmActive) {
      setState(() {
        _isAlarmActive = false;
        _alarmTriggered = false;
        _distanceToDestination = null;
      });
      _unregisterGeofence();
      _clearSavedAlarmState();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Alarm deactivated.')));
    } else {
      if (_destination == null) return;

      final hasAlways = await _checkAndRequestAlwaysPermission();
      if (!mounted) return;

      if (!hasAlways) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Warning: "Always Allow" location permission is required for the alarm to trigger when the app is closed.',
            ),
            duration: Duration(seconds: 5),
          ),
        );
      }

      // Request overlay permission proactively when activating alarm
      final hasOverlayPermission = await FlutterOverlayWindow.isPermissionGranted();
      if (!mounted) return;

      if (!hasOverlayPermission) {
        final granted = await FlutterOverlayWindow.requestPermission();
        if (!mounted) return;

        if (granted != true) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Overlay permission is required to display the floating bubble.'),
            ),
          );
          return;
        }
      }

      setState(() {
        _isAlarmActive = true;
        _alarmTriggered = false;
      });
      _registerGeofence();
      _saveAlarmState();
      if (currentPosition != null) {
        _updateDistance(currentPosition);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Alarm active! You will be alerted when close.'),
        ),
      );
    }
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      if (query.isEmpty) {
        if (!mounted) return;
        setState(() {
          _predictions = [];
          _isSearching = false;
        });
        return;
      }
      if (!mounted) return;
      setState(() => _isSearching = true);
      try {
        LatLng? userLoc;
        final locState = context.read<LocationBloc>().state;
        if (locState is LocationTrackingSuccess) {
          userLoc = LatLng(
            locState.position.latitude,
            locState.position.longitude,
          );
        }
        final results = await _placesService.getAutocompletePredictions(
          query,
          userLocation: userLoc,
        );
        if (!mounted) return;
        setState(() {
          _predictions = results;
          _isSearching = false;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() => _isSearching = false);
        debugPrint('Search error: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Search error: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    });
  }

  Future<void> _selectPrediction(PlacePrediction prediction) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _predictions = [];
      _searchController.text = prediction.description;
      _isSearchExpanded = false;
    });

    try {
      final coordinates = await _placesService.getPlaceCoordinates(
        prediction.placeId,
      );
      if (!mounted) return;
      if (coordinates != null) {
        setState(() {
          _destination = coordinates;
          _distanceToDestination = null;
          _followUser = false;
        });
        _saveAlarmState();
        _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(coordinates, 15),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not fetch coordinates for the selected place.',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Widget _buildPredictionsList(ThemeData theme) {
    return PredictionsList(
      predictions: _predictions,
      onPredictionSelected: _selectPrediction,
    );
  }

  void _updateDistance(Position currentPos) {
    if (_destination == null || !_isAlarmActive || _alarmTriggered) return;

    final distance = Geolocator.distanceBetween(
      currentPos.latitude,
      currentPos.longitude,
      _destination!.latitude,
      _destination!.longitude,
    );

    setState(() => _distanceToDestination = distance);

    // Push updated distance to overlay if it is visible
    _pushOverlayData();

    if (distance <= _alarmRadius) {
      _triggerArrivalAlert();
    }
  }

  void _triggerArrivalAlert() {
    // Synchronously guard against multiple firings (race condition fix)
    _alarmTriggered = true;
    setState(() => _isAlarmActive = false);
    _unregisterGeofence();
    _hideOverlay(); // Close floating bubble when alarm fires
    _clearSavedAlarmState();

    _notificationService.showNotification(
      id: 1,
      title: 'Wake Up!',
      body: 'You are close to your destination! Time to get off the bus.',
      isForeground: true,
    );

    // Only show in-app dialog if the widget is still mounted and active
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: Colors.grey[900],
          title: const Row(
            children: [
              Icon(Icons.add_alert, color: Colors.amberAccent),
              SizedBox(width: 10),
              Text('Wake Up!', style: TextStyle(color: Colors.white)),
            ],
          ),
          content: const Text(
            'You are close to your destination! Time to get off the bus.',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () {
                _notificationService.stopAlarm();
                Navigator.of(context).pop();
              },
              child: const Text(
                'Dismiss',
                style: TextStyle(color: Colors.amberAccent),
              ),
            ),
          ],
        ),
      );
    });
  }

  void _showMapTypeSelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => MapTypeSelector(
        currentMapType: _currentMapType,
        onTypeSelected: (type) {
          setState(() => _currentMapType = type);
          _saveMapType(type);
        },
      ),
    );
  }

  IconData _getMapTypeIcon() {
    switch (_currentMapType) {
      case MapType.normal:
        return Icons.map_outlined;
      case MapType.satellite:
        return Icons.satellite_alt_outlined;
      case MapType.terrain:
        return Icons.terrain_outlined;
      case MapType.hybrid:
        return Icons.layers_outlined;
      default:
        return Icons.map_outlined;
    }
  }
}
