import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

/// Entry point for the overlay window — called by flutter_overlay_window
/// in its own isolated Flutter engine. Must be a top-level function.
void overlayMainEntryPoint() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _OverlayApp());
}

class _OverlayApp extends StatelessWidget {
  const _OverlayApp();

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: LocationOverlayBubble(),
    );
  }
}

/// Data model sent from main app to overlay via FlutterOverlayWindow.shareData
class OverlayData {
  final double? distanceMeters;
  final double? destLatitude;
  final double? destLongitude;
  final double? currentLatitude;
  final double? currentLongitude;
  final double alarmRadius;
  final String destinationName;
  final double? speedMps;
  final String? etaText;
  final double? screenWidth;

  const OverlayData({
    this.distanceMeters,
    this.destLatitude,
    this.destLongitude,
    this.currentLatitude,
    this.currentLongitude,
    this.alarmRadius = 500.0,
    this.destinationName = 'Destination',
    this.speedMps,
    this.etaText,
    this.screenWidth,
  });

  factory OverlayData.fromMap(Map<dynamic, dynamic> map) {
    return OverlayData(
      distanceMeters: (map['distance'] as num?)?.toDouble(),
      destLatitude: (map['dest_lat'] as num?)?.toDouble(),
      destLongitude: (map['dest_lng'] as num?)?.toDouble(),
      currentLatitude: (map['curr_lat'] as num?)?.toDouble(),
      currentLongitude: (map['curr_lng'] as num?)?.toDouble(),
      alarmRadius: (map['radius'] as num?)?.toDouble() ?? 500.0,
      destinationName: map['dest'] as String? ?? 'Destination',
      speedMps: (map['speed'] as num?)?.toDouble(),
      etaText: map['eta'] as String?,
      screenWidth: (map['screen_width'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toMap() => {
    'distance': distanceMeters,
    'dest_lat': destLatitude,
    'dest_lng': destLongitude,
    'curr_lat': currentLatitude,
    'curr_lng': currentLongitude,
    'radius': alarmRadius,
    'dest': destinationName,
    'speed': speedMps,
    'eta': etaText,
    'screen_width': screenWidth,
  };
}

class LocationOverlayBubble extends StatefulWidget {
  const LocationOverlayBubble({super.key});

  @override
  State<LocationOverlayBubble> createState() => _LocationOverlayBubbleState();
}

class _LocationOverlayBubbleState extends State<LocationOverlayBubble> {
  OverlayData _data = const OverlayData();
  StreamSubscription? _dataSub;

  bool _isDragging = false;

  @override
  void initState() {
    super.initState();

    // Listen for data pushed from the main app
    _dataSub = FlutterOverlayWindow.overlayListener.listen((event) {
      if (event is Map) {
        final newData = OverlayData.fromMap(event);
        setState(() {
          _data = newData;
        });
      }
    });
  }

  @override
  void dispose() {
    _dataSub?.cancel();
    super.dispose();
  }

  double _calculateBearing(double lat1, double lon1, double lat2, double lon2) {
    final lat1Rad = lat1 * math.pi / 180;
    final lat2Rad = lat2 * math.pi / 180;
    final dLonRad = (lon2 - lon1) * math.pi / 180;

    final y = math.sin(dLonRad) * math.cos(lat2Rad);
    final x =
        math.cos(lat1Rad) * math.sin(lat2Rad) -
        math.sin(lat1Rad) * math.cos(lat2Rad) * math.cos(dLonRad);

    return math.atan2(y, x);
  }

  String _formatDistance(double? meters) {
    if (meters == null) return '---';
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(1)} km';
    }
    return '${meters.toInt()} m';
  }

  String _formatDistanceAndSpeed(double? meters, double? speedMps) {
    final dist = _formatDistance(meters);
    if (speedMps == null || speedMps < 0.5) {
      return dist;
    }
    final speedKmH = (speedMps * 3.6).round();
    return '$dist • $speedKmH km/h';
  }

  @override
  Widget build(BuildContext context) {
    final hasCurrentPos =
        _data.currentLatitude != null && _data.currentLongitude != null;
    final hasDestPos =
        _data.destLatitude != null && _data.destLongitude != null;

    final bearing = (hasCurrentPos && hasDestPos)
        ? _calculateBearing(
            _data.currentLatitude!,
            _data.currentLongitude!,
            _data.destLatitude!,
            _data.destLongitude!,
          )
        : 0.0;

    final borderGlowColor = _isDragging
        ? Colors.amberAccent
        : Colors.amberAccent.withValues(alpha: 0.6);

    final scale = _isDragging ? 0.94 : 1.0;

    return Listener(
      onPointerDown: (_) async {
        setState(() {
          _isDragging = true;
        });
        await HapticFeedback.mediumImpact();
      },
      onPointerUp: (_) {
        setState(() {
          _isDragging = false;
        });
      },
      onPointerCancel: (_) {
        setState(() {
          _isDragging = false;
        });
      },
      child: GestureDetector(
        // Tap bubble → bring app to foreground
        onTap: () async {
          await FlutterOverlayWindow.shareData({'action': 'reopen'});
          await FlutterOverlayWindow.closeOverlay();
        },
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOutBack,
          child: SizedBox(
            width: 160,
            height: 160,
            child: ClipOval(
              child: Container(
                color: const Color(0xFF0A0F1D),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(160, 160),
                      painter: RadarMapPainter(
                        distanceMeters: _data.distanceMeters,
                        alarmRadius: _data.alarmRadius,
                        bearing: bearing,
                      ),
                    ),

                    // ── Distance & Speed badge at bottom ──────────────────────────────
                    Positioned(
                      bottom: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amberAccent,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.3),
                              blurRadius: 4,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: Text(
                          _formatDistanceAndSpeed(
                            _data.distanceMeters,
                            _data.speedMps,
                          ),
                          style: const TextStyle(
                            color: Colors.black,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ),

                    // ── "ETA / Alarm Active" label at top ────────────────────────────
                    Positioned(
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.amberAccent.withValues(alpha: 0.4),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          _data.etaText != null && _data.etaText!.isNotEmpty
                              ? 'ETA: ${_data.etaText}'
                              : 'Alarm Active',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),

                    // ── Circular border ───────────────────────────────────────
                    Container(
                      width: 160,
                      height: 160,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: borderGlowColor, width: 2.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RadarMapPainter extends CustomPainter {
  final double? distanceMeters;
  final double alarmRadius;
  final double bearing; // in radians

  RadarMapPainter({
    required this.distanceMeters,
    required this.alarmRadius,
    required this.bearing,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = math.min(size.width, size.height) / 2;

    // Draw background grid lines (circles)
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawCircle(center, maxRadius * 0.3, gridPaint);
    canvas.drawCircle(center, maxRadius * 0.6, gridPaint);
    canvas.drawCircle(center, maxRadius * 0.9, gridPaint);

    // Draw crosshairs
    canvas.drawLine(
      Offset(center.dx - maxRadius * 0.9, center.dy),
      Offset(center.dx + maxRadius * 0.9, center.dy),
      gridPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - maxRadius * 0.9),
      Offset(center.dx, center.dy + maxRadius * 0.9),
      gridPaint,
    );

    // Draw cardinal direction texts: N, S, E, W
    const textStyle = TextStyle(
      color: Colors.white24,
      fontSize: 8,
      fontWeight: FontWeight.bold,
    );

    void drawText(String text, Offset position) {
      final textPainter = TextPainter(
        text: TextSpan(text: text, style: textStyle),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(
          position.dx - textPainter.width / 2,
          position.dy - textPainter.height / 2,
        ),
      );
    }

    drawText('N', Offset(center.dx, center.dy - maxRadius * 0.8));
    drawText('S', Offset(center.dx, center.dy + maxRadius * 0.8));
    drawText('E', Offset(center.dx + maxRadius * 0.8, center.dy));
    drawText('W', Offset(center.dx - maxRadius * 0.8, center.dy));

    if (distanceMeters == null) return;

    // Calculate scale
    final double displayRadius = maxRadius * 0.75;
    double scale;

    if (distanceMeters! > alarmRadius * 1.5) {
      scale = displayRadius / distanceMeters!;
    } else {
      scale = (displayRadius * 0.6) / alarmRadius;
    }

    // Draw alarm boundary circle
    final alarmPaint = Paint()
      ..color = Colors.amber.withValues(alpha: 0.1)
      ..style = PaintingStyle.fill;
    final alarmBorderPaint = Paint()
      ..color = Colors.amberAccent.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final alarmDrawRadius = alarmRadius * scale;
    canvas.drawCircle(center, alarmDrawRadius, alarmPaint);
    canvas.drawCircle(center, alarmDrawRadius, alarmBorderPaint);

    // Draw destination point
    final destDistance = distanceMeters! * scale;
    final destX = center.dx + destDistance * math.sin(bearing);
    final destY = center.dy - destDistance * math.cos(bearing);
    final destOffset = Offset(destX, destY);

    // Draw line to destination
    final linePaint = Paint()
      ..color = Colors.redAccent.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawLine(center, destOffset, linePaint);

    // Draw destination marker
    final destPaint = Paint()
      ..color = Colors.redAccent
      ..style = PaintingStyle.fill;
    canvas.drawCircle(destOffset, 6.0, destPaint);

    // Draw destination inner pulse
    final destInnerPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(destOffset, 2.0, destInnerPaint);

    // Draw user (center) point
    final userPaint = Paint()
      ..color = Colors.blueAccent
      ..style = PaintingStyle.fill;
    final userOutlinePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, 5.0, userPaint);
    canvas.drawCircle(center, 5.0, userOutlinePaint);
  }

  @override
  bool shouldRepaint(covariant RadarMapPainter oldDelegate) {
    return oldDelegate.distanceMeters != distanceMeters ||
        oldDelegate.alarmRadius != alarmRadius ||
        oldDelegate.bearing != bearing;
  }
}
