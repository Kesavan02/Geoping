import 'dart:convert';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class PlacePrediction {
  final String placeId;
  final String description;
  final String mainText;
  final String secondaryText;

  PlacePrediction({
    required this.placeId,
    required this.description,
    required this.mainText,
    required this.secondaryText,
  });

  factory PlacePrediction.fromJson(Map<String, dynamic> json) {
    final structuredFormatting = json['structured_formatting'] ?? {};
    return PlacePrediction(
      placeId: json['place_id'] ?? '',
      description: json['description'] ?? '',
      mainText: structuredFormatting['main_text'] ?? '',
      secondaryText: structuredFormatting['secondary_text'] ?? '',
    );
  }
}

class PlacesService {
  final http.Client _client;

  PlacesService({http.Client? client}) : _client = client ?? http.Client();

  String? get _apiKey {
    final key = dotenv.env['GOOGLE_MAPS_API'];
    if (key == null) return null;
    // Strip surrounding quotes if present
    if (key.startsWith('"') && key.endsWith('"')) {
      return key.substring(1, key.length - 1);
    }
    if (key.startsWith("'") && key.endsWith("'")) {
      return key.substring(1, key.length - 1);
    }
    return key;
  }

  String? get _androidPackage {
    final pkg = dotenv.env['ANDROID_PACKAGE_NAME'];
    if (pkg == null) return null;
    final cleaned = pkg.trim();
    if (cleaned.startsWith('"') && cleaned.endsWith('"')) {
      return cleaned.substring(1, cleaned.length - 1);
    }
    if (cleaned.startsWith("'") && cleaned.endsWith("'")) {
      return cleaned.substring(1, cleaned.length - 1);
    }
    return cleaned;
  }

  String? get _androidCert {
    final cert = dotenv.env['ANDROID_CERT_SHA1'];
    if (cert == null) return null;
    final cleaned = cert.replaceAll(':', '').trim();
    if (cleaned.startsWith('"') && cleaned.endsWith('"')) {
      return cleaned.substring(1, cleaned.length - 1);
    }
    if (cleaned.startsWith("'") && cleaned.endsWith("'")) {
      return cleaned.substring(1, cleaned.length - 1);
    }
    return cleaned;
  }

  /// Search for places matching the query, optionally biased toward the user's current location.
  Future<List<PlacePrediction>> getAutocompletePredictions(
    String query, {
    LatLng? userLocation,
  }) async {
    if (query.isEmpty) return [];

    final key = _apiKey;
    if (key == null || key.isEmpty) {
      throw Exception('Google Maps API key is not configured in .env file.');
    }

    final url = 'https://places.googleapis.com/v1/places:autocomplete';
    final headers = {
      'Content-Type': 'application/json',
      'X-Goog-Api-Key': key,
      'X-Goog-FieldMask': 'suggestions.placePrediction.placeId,suggestions.placePrediction.text,suggestions.placePrediction.structuredFormat',
    };
    final pkg = _androidPackage;
    final cert = _androidCert;
    if (pkg != null && pkg.isNotEmpty) {
      headers['X-Android-Package'] = pkg;
    }
    if (cert != null && cert.isNotEmpty) {
      headers['X-Android-Cert'] = cert;
    }
    final Map<String, dynamic> body = {
      'input': query,
    };
    if (userLocation != null) {
      body['locationBias'] = {
        'circle': {
          'center': {
            'latitude': userLocation.latitude,
            'longitude': userLocation.longitude,
          },
          'radius': 50000.0,
        }
      };
    }

    try {
      final response = await _client.post(
        Uri.parse(url),
        headers: headers,
        body: json.encode(body),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final suggestions = data['suggestions'] as List? ?? [];
        final list = <PlacePrediction>[];
        for (final suggestion in suggestions) {
          final pred = suggestion['placePrediction'];
          if (pred != null) {
            final placeId = pred['placeId'] as String? ?? '';
            final textObj = pred['text'] as Map<String, dynamic>?;
            final description = textObj?['text'] as String? ?? '';
            final structuredFormat = pred['structuredFormat'] as Map<String, dynamic>?;
            final mainTextObj = structuredFormat?['mainText'] as Map<String, dynamic>?;
            final mainText = mainTextObj?['text'] as String? ?? '';
            final secondaryTextObj = structuredFormat?['secondaryText'] as Map<String, dynamic>?;
            final secondaryText = secondaryTextObj?['text'] as String? ?? '';

            list.add(PlacePrediction(
              placeId: placeId,
              description: description,
              mainText: mainText,
              secondaryText: secondaryText,
            ));
          }
        }
        return list;
      } else {
        String errorDetail = 'HTTP ${response.statusCode}';
        try {
          final errBody = json.decode(response.body);
          if (errBody is Map && errBody['error'] is Map) {
            errorDetail = errBody['error']['message'] ?? errorDetail;
          }
        } catch (_) {}
        throw Exception('Failed to load predictions: $errorDetail');
      }
    } catch (e) {
      throw Exception('Error searching places: $e');
    }
  }

  /// Retrieve coordinates (latitude/longitude) for a specific place using its place ID.
  Future<LatLng?> getPlaceCoordinates(String placeId) async {
    if (placeId.isEmpty) return null;

    final key = _apiKey;
    if (key == null || key.isEmpty) {
      throw Exception('Google Maps API key is not configured in .env file.');
    }

    final url = 'https://places.googleapis.com/v1/places/$placeId';
    final headers = {
      'Content-Type': 'application/json',
      'X-Goog-Api-Key': key,
      'X-Goog-FieldMask': 'location',
    };
    final pkg = _androidPackage;
    final cert = _androidCert;
    if (pkg != null && pkg.isNotEmpty) {
      headers['X-Android-Package'] = pkg;
    }
    if (cert != null && cert.isNotEmpty) {
      headers['X-Android-Cert'] = cert;
    }

    try {
      final response = await _client.get(
        Uri.parse(url),
        headers: headers,
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final location = data['location'] as Map<String, dynamic>?;
        if (location != null) {
          final lat = location['latitude'] as double?;
          final lng = location['longitude'] as double?;
          if (lat != null && lng != null) {
            return LatLng(lat, lng);
          }
        }
        return null;
      } else {
        String errorDetail = 'HTTP ${response.statusCode}';
        try {
          final errBody = json.decode(response.body);
          if (errBody is Map && errBody['error'] is Map) {
            errorDetail = errBody['error']['message'] ?? errorDetail;
          }
        } catch (_) {}
        throw Exception('Failed to load place details: $errorDetail');
      }
    } catch (e) {
      throw Exception('Error fetching place details: $e');
    }
  }
}
