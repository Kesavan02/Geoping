import 'dart:async';
import 'dart:ui' show ImageFilter;
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:native_geofence/native_geofence.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/widgets/location_overlay_bubble.dart';
import '../../../../features/location/presentation/bloc/location_bloc.dart';
import '../../../../features/location/presentation/bloc/location_state.dart';
import '../../../../features/location/presentation/bloc/location_event.dart';
import '../../../location/data/datasources/places_service.dart';
import '../widgets/alarm_dashboard.dart';
import '../widgets/map_type_selector.dart';
import '../utils/map_styles.dart';
import '../utils/eta_calculator.dart';
import '../../../../features/profile/presentation/bloc/profile_bloc.dart';
import '../../../../features/profile/presentation/bloc/profile_event.dart';
import '../../../../features/profile/presentation/bloc/profile_state.dart';
import '../../../../features/profile/domain/entities/saved_place.dart';
import '../widgets/saved_places_bottom_sheet.dart';
import '../widgets/save_place_dialog.dart';
import '../widgets/saved_places_chips.dart';
import '../widgets/predictions_list.dart';

part '../../controller/live_map_controller.dart';

class LiveMapScreen extends StatefulWidget {
  final VoidCallback? onMenuPressed;
  const LiveMapScreen({super.key, this.onMenuPressed});

  @override
  State<LiveMapScreen> createState() => _LiveMapScreenState();
}

class _LiveMapScreenState extends State<LiveMapScreen> with WidgetsBindingObserver, LiveMapController {

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    final profileState = context.watch<ProfileBloc>().state;
    List<SavedPlace> savedPlaces = [];
    if (profileState is ProfileLoaded) {
      savedPlaces = profileState.profile.savedPlaces;
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 15.0, sigmaY: 15.0),
            child: Container(
              decoration: BoxDecoration(
                color:
                    theme.appBarTheme.backgroundColor?.withValues(
                      alpha: 0.75,
                    ) ??
                    (theme.brightness == Brightness.dark
                        ? Colors.black.withValues(alpha: 0.4)
                        : Colors.white.withValues(alpha: 0.65)),
                border: Border(
                  bottom: BorderSide(
                    color: theme.brightness == Brightness.dark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.black.withValues(alpha: 0.06),
                    width: 1.0,
                  ),
                ),
              ),
            ),
          ),
        ),
        leading: _isSearchExpanded
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  setState(() {
                    _isSearchExpanded = false;
                    _searchController.clear();
                    _predictions = [];
                  });
                  _searchFocusNode.unfocus();
                },
              )
            : (widget.onMenuPressed != null
                  ? IconButton(
                      icon: const Icon(Icons.menu),
                      onPressed: widget.onMenuPressed,
                    )
                  : null),
        title: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (Widget child, Animation<double> animation) {
            return FadeTransition(
              opacity: animation,
              child: SizeTransition(
                sizeFactor: animation,
                axis: Axis.horizontal,
                alignment: Alignment.centerLeft,
                child: child,
              ),
            );
          },
          child: _isSearchExpanded
              ? TextField(
                  key: const ValueKey('searchTextField'),
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  onChanged: _onSearchChanged,
                  onTap: () {
                    if (_searchController.text.isNotEmpty) {
                      _onSearchChanged(_searchController.text);
                    }
                  },
                  enabled: !_isAlarmActive,
                  autofocus: true,
                  style: TextStyle(color: theme.textTheme.bodyLarge?.color),
                  decoration: InputDecoration(
                    hintText: _isAlarmActive
                        ? 'Alarm active - Deactivate to search'
                        : 'Search destination...',
                    hintStyle: TextStyle(color: theme.hintColor),
                    border: InputBorder.none,
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              setState(() {
                                _searchController.clear();
                                _predictions = [];
                              });
                            },
                          )
                        : (_isSearching
                              ? const Padding(
                                  padding: EdgeInsets.all(12.0),
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.amberAccent,
                                      ),
                                    ),
                                  ),
                                )
                              : null),
                  ),
                )
              : const Text(
                  'Alert Alarmer',
                  key: ValueKey('appTitle'),
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
        ),
        actions: [
          if (!_isSearchExpanded) ...[
            IconButton(
              icon: const Icon(Icons.star_rounded, color: Colors.amber),
              tooltip: 'Saved Places',
              onPressed: () => _showSavedPlacesBottomSheet(savedPlaces),
            ),
            IconButton(
              icon: const Icon(Icons.search),
              onPressed: () {
                setState(() {
                  _isSearchExpanded = true;
                });
                _searchFocusNode.requestFocus();
              },
            ),
          ],
        ],
      ),
      body: BlocConsumer<LocationBloc, LocationState>(
        listener: (context, state) {
          _checkAndShowLocationDialog(context, state);
          if (state is LocationTrackingSuccess) {
            _currentPosition = state.position;
            _updateDistance(state.position);
            if (_followUser && _mapController != null) {
              _mapController!.animateCamera(
                CameraUpdate.newLatLng(
                  LatLng(state.position.latitude, state.position.longitude),
                ),
              );
            }
          }
        },
        builder: (context, state) {
          LatLng center = const LatLng(13.0827, 80.2707);
          if (state is LocationTrackingSuccess) {
            center = LatLng(state.position.latitude, state.position.longitude);
          }

          return Stack(
            children: [
              GoogleMap(
                initialCameraPosition: CameraPosition(target: center, zoom: 15),
                padding: EdgeInsets.only(
                  top: topPadding + kToolbarHeight,
                  bottom: bottomPadding + 140,
                ),
                onMapCreated: _onMapCreated,
                onTap: _onTapMap,
                onCameraMoveStarted: () {
                  if (_followUser) setState(() => _followUser = false);
                },
                mapType: _currentMapType,
                myLocationEnabled:
                    state is LocationTrackingSuccess ||
                    state is LocationTrackingLoading,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                markers: _destination != null
                    ? {
                        Marker(
                          markerId: const MarkerId('destination'),
                          position: _destination!,
                          infoWindow: const InfoWindow(
                            title: 'Your Destination',
                          ),
                          icon: BitmapDescriptor.defaultMarkerWithHue(
                            BitmapDescriptor.hueRed,
                          ),
                        ),
                      }
                    : {},
                circles: _destination != null
                    ? {
                        Circle(
                          circleId: const CircleId('alarm_boundary'),
                          center: _destination!,
                          radius: _alarmRadius,
                          fillColor: Colors.amber.withValues(alpha: 0.15),
                          strokeColor: Colors.amberAccent,
                          strokeWidth: 2,
                        ),
                      }
                    : {},
                style: _currentMapType == MapType.normal
                    ? (theme.brightness == Brightness.dark
                          ? MapStyles.darkMapStyle
                          : null)
                    : null,
              ),
              Positioned(
                top: topPadding + kToolbarHeight + 8,
                left: 16,
                right: 16,
                child: _buildPredictionsList(theme),
              ),
              if (_predictions.isEmpty)
                Positioned(
                  top: topPadding + kToolbarHeight + 12,
                  left: 0,
                  right: 0,
                  child: _buildSavedPlacesChips(theme, savedPlaces),
                ),
              if (state is LocationServiceDisabled ||
                  state is LocationPermissionRequired)
                Positioned(
                  top: topPadding + kToolbarHeight + 12,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey[900]?.withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.amberAccent.withValues(alpha: 0.4),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.5),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.location_off_rounded,
                          color: Colors.amberAccent,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            state is LocationServiceDisabled
                                ? 'Location (GPS) is turned off'
                                : 'Location permission required',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.amberAccent,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: () {
                            if (state is LocationServiceDisabled) {
                              context
                                  .read<LocationBloc>()
                                  .add(OpenLocationSettings());
                            } else {
                              context
                                  .read<LocationBloc>()
                                  .add(RequestPermission());
                            }
                          },
                          child: const Text(
                            'Enable',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (state is LocationChecking ||
                  state is LocationTrackingLoading)
                const Positioned.fill(
                  child: Center(
                    child: CircularProgressIndicator(color: Colors.amberAccent),
                  ),
                ),

              Positioned(
                bottom: bottomPadding + 160,
                right: 8,
                child: FloatingActionButton(
                  heroTag: 'map_type_fab',
                  mini: true,
                  backgroundColor: theme.cardColor,
                  onPressed: _showMapTypeSelector,
                  child: Icon(_getMapTypeIcon(), color: theme.iconTheme.color),
                ),
              ),

              Positioned(
                bottom: bottomPadding + 110,
                right: 8,
                child: FloatingActionButton(
                  heroTag: 'my_location_fab',
                  mini: true,
                  backgroundColor: theme.cardColor,
                  onPressed: () async {
                    final locationState = context.read<LocationBloc>().state;
                    if (locationState is LocationTrackingSuccess) {
                      _moveToCurrentLocation();
                    } else if (locationState is LocationServiceDisabled) {
                      final opened = await Geolocator.openLocationSettings();
                      if (!context.mounted) return;
                      if (!opened) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Could not open location settings. Please enable GPS.',
                            ),
                          ),
                        );
                      }
                    } else if (locationState is LocationTrackingLoading) {
                      // If state is already loading, just grab the current position immediately and pan to it
                      try {
                        final position = await Geolocator.getCurrentPosition();
                        if (!context.mounted) return;
                        _mapController?.animateCamera(
                          CameraUpdate.newLatLng(
                            LatLng(position.latitude, position.longitude),
                          ),
                        );
                        setState(() => _followUser = true);
                      } catch (e) {
                        debugPrint('Error getting current position: $e');
                      }
                    } else {
                      final permission = await Geolocator.checkPermission();
                      if (!context.mounted) return;

                      if (permission == LocationPermission.whileInUse ||
                          permission == LocationPermission.always) {
                        context.read<LocationBloc>().add(
                          StartLocationTracking(),
                        );
                        try {
                          final position =
                              await Geolocator.getCurrentPosition();
                          if (!context.mounted) return;
                          _mapController?.animateCamera(
                            CameraUpdate.newLatLng(
                              LatLng(position.latitude, position.longitude),
                            ),
                          );
                          setState(() => _followUser = true);
                        } catch (e) {
                          debugPrint('Error getting current position: $e');
                        }
                      } else if (permission ==
                          LocationPermission.deniedForever) {
                        final opened = await Geolocator.openAppSettings();
                        if (!context.mounted) return;
                        if (!opened) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Please enable location permission in app settings.',
                              ),
                            ),
                          );
                        }
                      } else {
                        context.read<LocationBloc>().add(RequestPermission());
                      }
                    }
                  },
                  child: Icon(
                    state is LocationTrackingSuccess
                        ? (_followUser
                              ? Icons.location_searching
                              : Icons.my_location)
                        : Icons.my_location,
                    color: state is LocationTrackingSuccess && _followUser
                        ? theme.primaryColor
                        : theme.iconTheme.color,
                  ),
                ),
              ),

              Positioned(
                bottom: bottomPadding + 60,
                right: 8,
                child: FloatingActionButton(
                  heroTag: 'zoom_in_fab',
                  mini: true,
                  backgroundColor: theme.cardColor,
                  onPressed: () {
                    _mapController?.animateCamera(CameraUpdate.zoomIn());
                  },
                  child: Icon(Icons.add, color: theme.iconTheme.color),
                ),
              ),

              Positioned(
                bottom: bottomPadding + 10,
                right: 8,
                child: FloatingActionButton(
                  heroTag: 'zoom_out_fab',
                  mini: true,
                  backgroundColor: theme.cardColor,
                  onPressed: () {
                    _mapController?.animateCamera(CameraUpdate.zoomOut());
                  },
                  child: Icon(Icons.remove, color: theme.iconTheme.color),
                ),
              ),

              if (state is LocationTrackingSuccess || state is LocationInitial)
                Positioned(
                  bottom: bottomPadding + 10,
                  left: 16,
                  right: 16,
                  child: AlarmDashboard(
                    hasDestination: _destination != null,
                    isAlarmActive: _isAlarmActive,
                    distanceToDestination: _distanceToDestination,
                    currentSpeed: _currentPosition?.speed,
                    alarmRadius: _alarmRadius,
                    onRadiusChanged: (val) {
                      setState(() => _alarmRadius = val);
                      _saveAlarmState();
                    },
                    onToggleAlarm: () => _toggleAlarm(
                      state is LocationTrackingSuccess ? state.position : null,
                    ),
                    onClearDestination: _clearDestination,
                    isDestinationSaved: _destination != null && savedPlaces.any((place) =>
                        (place.latitude - _destination!.latitude).abs() < 0.0001 &&
                        (place.longitude - _destination!.longitude).abs() < 0.0001),
                    onSavePlace: () {
                      final matched = savedPlaces.firstWhere(
                        (place) =>
                            (place.latitude - _destination!.latitude).abs() < 0.0001 &&
                            (place.longitude - _destination!.longitude).abs() < 0.0001,
                        orElse: () => const SavedPlace(id: '', name: '', address: '', latitude: 0, longitude: 0),
                      );
                      if (matched.id.isNotEmpty) {
                        _removeSavedPlace(matched);
                      } else {
                        _showSavePlaceDialog();
                      }
                    },
                  ),
                ),
              // ── DEBUG ONLY: Test Alarm Button ──────────────────────────
              if (kDebugMode)
                Positioned(
                  bottom: bottomPadding + 160,
                  left: 16,
                  child: FloatingActionButton.extended(
                    heroTag: 'test_alarm_fab',
                    backgroundColor: Colors.redAccent,
                    onPressed: () {
                      // Simulate entering geofence zone for testing
                      _alarmTriggered = false;
                      _isAlarmActive = true;
                      _triggerArrivalAlert();
                    },
                    icon: const Icon(Icons.bug_report, color: Colors.white),
                    label: const Text(
                      'Test Alarm',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              // ───────────────────────────────────────────────────────────
            ],
          );
        },
      ),
    );
  }
}
