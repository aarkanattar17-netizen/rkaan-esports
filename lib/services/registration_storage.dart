
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class RegistrationStorage {
  static const String _storageKey = 'rkaan_registrations';

  static Future<List<Map<String, dynamic>>> getRegistrations() async {
    final prefs = await SharedPreferences.getInstance();
    final savedData = prefs.getString(_storageKey);

    if (savedData == null || savedData.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> decodedData = jsonDecode(savedData);

      return decodedData
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<bool> saveRegistration(
    Map<String, dynamic> registration,
  ) async {
    final registrations = await getRegistrations();

    final tournamentName = registration['tournamentName']?.toString();

    final alreadyRegistered = registrations.any(
      (item) =>
          item['tournamentName']?.toString() == tournamentName,
    );

    if (alreadyRegistered) {
      return false;
    }

    registrations.add(registration);

    final prefs = await SharedPreferences.getInstance();

    return prefs.setString(
      _storageKey,
      jsonEncode(registrations),
    );
  }

  static Future<bool> removeRegistration(String tournamentName) async {
    final registrations = await getRegistrations();

    registrations.removeWhere(
      (item) => item['tournamentName']?.toString() == tournamentName,
    );

    final prefs = await SharedPreferences.getInstance();

    return prefs.setString(
      _storageKey,
      jsonEncode(registrations),
    );
  }
}
