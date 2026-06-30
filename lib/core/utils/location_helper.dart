import 'package:geolocator/geolocator.dart';

import '../network/api_exception.dart';

/// Koordinat GPS sederhana.
class LatLng {
  final double latitude;
  final double longitude;
  const LatLng(this.latitude, this.longitude);

  String get latStr => latitude.toStringAsFixed(6);
  String get lngStr => longitude.toStringAsFixed(6);
}

/// Helper akuisisi lokasi: cek service, minta izin, ambil posisi.
class LocationHelper {
  LocationHelper._();

  /// Ambil posisi sekarang; melempar [ApiException] dengan pesan ramah bila
  /// layanan/izin tidak tersedia.
  static Future<LatLng> getCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const ApiException(
        'Layanan lokasi (GPS) tidak aktif. Aktifkan lalu coba lagi.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const ApiException('Izin lokasi ditolak.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const ApiException(
        'Izin lokasi ditolak permanen. Aktifkan dari pengaturan aplikasi.',
      );
    }

    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    return LatLng(pos.latitude, pos.longitude);
  }
}
