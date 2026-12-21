import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class LocationSuggestion {
  final String title;
  final String subtitle;
  final String fullLabel;
  final LatLng location;

  const LocationSuggestion({
    required this.title,
    required this.subtitle,
    required this.fullLabel,
    required this.location,
  });
}

/// Free OpenStreetMap-based location autocomplete service for Indonesia
/// using Photon (prefix-friendly as-you-type search) with Nominatim fallback.
class LocationSearchService {
  static String _normalizeQuery(String raw) {
    final trimmed = raw.trim();
    // Expand common Indonesian street abbreviations so prefix matching works better
    return trimmed.replaceFirst(
      RegExp(r'^jl\.?\s+', caseSensitive: false),
      'Jalan ',
    );
  }

  static Future<List<LocationSuggestion>> search(String rawQuery) async {
    final q = _normalizeQuery(rawQuery);
    if (q.length < 2) return const [];

    final photonResults = await _searchPhoton(q);
    if (photonResults.isNotEmpty) return photonResults;
    return _searchNominatim(q);
  }

  static Future<List<LocationSuggestion>> _searchPhoton(String q) async {
    try {
      final uri = Uri.parse(
        'https://photon.komoot.io/api/'
        '?q=${Uri.encodeQueryComponent(q)}'
        '&limit=10&lat=-6.25&lon=106.85',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return const [];

      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final features = (decoded['features'] as List?) ?? const [];
      final seen = <String>{};
      final results = <LocationSuggestion>[];

      for (final f in features) {
        final feature = f as Map<String, dynamic>;
        final props = (feature['properties'] as Map<String, dynamic>?) ?? {};
        final cc = (props['countrycode'] ?? '').toString().toUpperCase();
        if (cc.isNotEmpty && cc != 'ID') continue;

        final geom = feature['geometry'] as Map<String, dynamic>?;
        final coords = geom?['coordinates'] as List?;
        if (coords == null || coords.length < 2) continue;
        final lon = (coords[0] as num).toDouble();
        final lat = (coords[1] as num).toDouble();

        final name = (props['name'] ?? '').toString().trim();
        final street = (props['street'] ?? '').toString().trim();
        final district = (props['district'] ?? '').toString().trim();
        final city = (props['city'] ?? props['county'] ?? '').toString().trim();
        final state = (props['state'] ?? '').toString().trim();

        final primary = name.isNotEmpty
            ? name
            : (street.isNotEmpty ? street : city);
        if (primary.isEmpty) continue;

        final subParts = <String>[
          if (street.isNotEmpty &&
              street.toLowerCase() != primary.toLowerCase())
            street,
          if (district.isNotEmpty &&
              district.toLowerCase() != primary.toLowerCase())
            district,
          if (city.isNotEmpty && city.toLowerCase() != primary.toLowerCase())
            city,
          if (state.isNotEmpty && state.toLowerCase() != city.toLowerCase())
            state,
        ];
        final subtitle = subParts.join(', ');
        final fullLabel = subtitle.isNotEmpty ? '$primary, $subtitle' : primary;
        final dedupeKey = fullLabel.toLowerCase();
        if (!seen.add(dedupeKey)) continue;

        results.add(
          LocationSuggestion(
            title: primary,
            subtitle: subtitle,
            fullLabel: fullLabel,
            location: LatLng(lat, lon),
          ),
        );
        if (results.length >= 6) break;
      }
      return results;
    } catch (_) {
      return const [];
    }
  }

  static Future<List<LocationSuggestion>> _searchNominatim(String q) async {
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/search'
        '?format=json&limit=6&countrycodes=id&q=${Uri.encodeQueryComponent(q)}',
      );
      final res = await http
          .get(uri, headers: {'User-Agent': 'kontrakankita_app/1.0'})
          .timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return const [];

      final list = jsonDecode(res.body) as List;
      final results = <LocationSuggestion>[];
      for (final item in list) {
        final m = item as Map<String, dynamic>;
        final lat = double.tryParse(m['lat']?.toString() ?? '');
        final lon = double.tryParse(m['lon']?.toString() ?? '');
        final display = (m['display_name'] ?? '').toString().trim();
        if (lat == null || lon == null || display.isEmpty) continue;
        final parts = display.split(',').map((e) => e.trim()).toList();
        final title = parts.first;
        final subtitle = parts.skip(1).take(3).join(', ');
        results.add(
          LocationSuggestion(
            title: title,
            subtitle: subtitle,
            fullLabel: subtitle.isNotEmpty ? '$title, $subtitle' : title,
            location: LatLng(lat, lon),
          ),
        );
      }
      return results;
    } catch (_) {
      return const [];
    }
  }
}
