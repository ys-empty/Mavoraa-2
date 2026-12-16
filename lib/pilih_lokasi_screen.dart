import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

const Color mapBlue = Color(0xFF0875E8);

class PilihLokasiScreen extends StatefulWidget {
  const PilihLokasiScreen({super.key});

  @override
  State<PilihLokasiScreen> createState() => _PilihLokasiScreenState();
}

class _PilihLokasiScreenState extends State<PilihLokasiScreen> {
  final MapController mapController = MapController();
  final Geocoding geocoding = Geocoding();

  LatLng selectedLocation = LatLng(0.9145, 104.4625);

  bool loadingLocation = false;
  bool loadingAddress = false;

  Future<void> ambilLokasiSaya() async {
    setState(() => loadingLocation = true);

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        throw Exception('Aktifkan GPS HP terlebih dahulu.');
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Izin lokasi belum diberikan.');
      }

      Position position = await Geolocator.getCurrentPosition();

      final newLocation = LatLng(position.latitude, position.longitude);

      if (!mounted) return;

      setState(() => selectedLocation = newLocation);

      mapController.move(newLocation, 17);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) {
        setState(() => loadingLocation = false);
      }
    }
  }

  Future<void> konfirmasiLokasi() async {
    try {
      final placemarks = await geocoding.placemarkFromCoordinates(
        selectedLocation.latitude,
        selectedLocation.longitude,
      );

      if (placemarks.isEmpty) {
        throw Exception('Alamat lokasi tidak dapat diperiksa.');
      }

      final place = placemarks.first;

      final wilayah = [
        place.locality,
        place.subAdministrativeArea,
        place.name,
      ].where((item) => item != null).join(' ').toLowerCase();

      final diTanjungpinang =
          wilayah.contains('tanjungpinang') ||
          wilayah.contains('tanjung pinang');

      if (!diTanjungpinang) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Maaf, lokasi COD hanya tersedia di Kota Tanjungpinang.',
            ),
          ),
        );
        return;
      }

      if (!mounted) return;

      Navigator.pop(context, selectedLocation);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lokasi gagal diverifikasi. Silakan coba lagi.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Pilih Alamat Toko',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tentukan alamat tokomu',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 7),
                Text(
                  'Geser peta atau ketuk titik lokasi yang kamu inginkan.',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
          Expanded(
            child: FlutterMap(
              mapController: mapController,
              options: MapOptions(
                initialCenter: selectedLocation,
                initialZoom: 15,
                onTap: (tapPosition, point) {
                  setState(() {
                    selectedLocation = point;
                  });
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.mavora.app',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: selectedLocation,
                      width: 55,
                      height: 55,
                      child: const Icon(
                        Icons.location_pin,
                        color: Colors.red,
                        size: 48,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  onPressed: loadingLocation ? null : ambilLokasiSaya,
                  icon: const Icon(Icons.my_location),
                  label: Text(
                    loadingLocation
                        ? 'Mengambil lokasi...'
                        : 'Gunakan Lokasi Saya',
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: loadingAddress ? null : konfirmasiLokasi,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: mapBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  child: Text(
                    loadingAddress
                        ? 'Mengambil alamat...'
                        : 'Konfirmasi Lokasi',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
