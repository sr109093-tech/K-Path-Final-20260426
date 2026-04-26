import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart'; 
import 'package:latlong2/latlong.dart'; 
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:gal/gal.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'gps_manager.dart'; 
import 'models/workout_model.dart';
import 'translations.dart';

class TrackingScreen extends StatefulWidget {
  final String mode;
  final bool isEnglish;
  const TrackingScreen({super.key, required this.mode, required this.isEnglish});

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  final MapController _mapController = MapController(); 
  final GpsManager _gps = GpsManager(); 
  LatLng _currentLatLng = const LatLng(37.56, 126.97);
  bool _isSatellite = false;

  @override
  void initState() {
    super.initState();
    _gps.initTts(widget.isEnglish);
    _findMe();
  }

  Future<void> _findMe() async {
    Position pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
    if (mounted) {
      setState(() { _currentLatLng = LatLng(pos.latitude, pos.longitude); });
      _mapController.move(_currentLatLng, 17);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(initialCenter: _currentLatLng, initialZoom: 16),
          children: [
            TileLayer(
              urlTemplate: _isSatellite 
                ? "https://mt1.google.com/vt/lyrs=y&x={x}&y={y}&z={z}"
                : "https://mt1.google.com/vt/lyrs=m&x={x}&y={y}&z={z}",
              userAgentPackageName: 'com.example.my_gps_app',
            ),
            PolylineLayer(polylines: [
              Polyline(points: _gps.routePoints, color: Colors.redAccent, strokeWidth: 6)
            ]),
            MarkerLayer(markers: [
              Marker(point: _gps.routePoints.isNotEmpty ? _gps.routePoints.last : _currentLatLng, 
                     width: 45, height: 45, child: const Icon(Icons.location_on, color: Colors.blue, size: 45)),
            ]),
          ],
        ),
        
        // 상태바
        Positioned(
          top: 50, left: 10, right: 10, 
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 15), 
            decoration: BoxDecoration(color: Colors.purple.withOpacity(0.6), borderRadius: BorderRadius.circular(20)), 
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround, 
              children: [
                _info(AppText.get('time'), _formatTime(_gps.seconds)),
                _info(AppText.get('dist'), "${_gps.dist.toStringAsFixed(2)}km"),
                _info(AppText.get('avg'), "${_gps.avgSpeed.toStringAsFixed(1)}k/h"),
                _info(AppText.get('kcal'), "${_gps.calories.toInt()}"),
              ]
            )
          )
        ),
        
        // 버튼 레이어
        Positioned(
          right: 20, bottom: 120,
          child: Column(children: [
            FloatingActionButton(heroTag: 'cam', mini: true, backgroundColor: Colors.green, onPressed: _takePhoto, child: const Icon(Icons.camera_alt, color: Colors.white)),
            const SizedBox(height: 10),
            FloatingActionButton(heroTag: 'map_toggle', mini: true, backgroundColor: _isSatellite ? Colors.orange : Colors.blueGrey, 
              onPressed: () { setState(() { _isSatellite = !_isSatellite; }); }, 
              child: Icon(_isSatellite ? Icons.map : Icons.satellite_alt, color: Colors.white)),
            const SizedBox(height: 10),
            FloatingActionButton(heroTag: 'gps', backgroundColor: Colors.blue, onPressed: _findMe, child: const Icon(Icons.gps_fixed, color: Colors.white)),
          ]),
        ),

        // 하단 버튼
        Positioned(
          bottom: 40, left: 0, right: 0, 
          child: Center(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _gps.isTracking ? Colors.redAccent : Colors.blueAccent, 
                padding: const EdgeInsets.symmetric(horizontal: 80, vertical: 20), 
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40))
              ), 
              onPressed: () {
                if (_gps.isTracking) {
                  _gps.stop();
                  _showSaveDialog();
                } else {
                  _gps.start(widget.isEnglish, () => setState(() {}));
                }
              }, 
              child: Text(_gps.isTracking ? AppText.get('exercise_finish') : AppText.get('exercise_start'), 
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white))
            )
          )
        ),
      ]),
    );
  }

  Future<void> _takePhoto() async {
    final picker = ImagePicker();
    final photo = await picker.pickImage(source: ImageSource.camera);
    if (photo != null) {
      await Gal.putImage(photo.path);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppText.get('photo_done'))));
    }
  }

  void _showSaveDialog() {
    showDialog(context: context, barrierDismissible: false, builder: (ctx) => AlertDialog(
      title: Text(AppText.get('save_ask')),
      actions: [
        TextButton(onPressed: () { Navigator.pop(ctx); _gps.start(widget.isEnglish, () => setState(() {})); }, child: Text(AppText.get('cancel'))),
        ElevatedButton(onPressed: () async { Navigator.pop(ctx); await _saveData(); Navigator.pop(context); }, child: Text(AppText.get('save_btn'))),
      ],
    ));
  }

  // 🆔 핵심 수정: 사용자 아이디별로 저장 경로 분리
  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    
    // 현재 사용자 아이디 확인 (없으면 guest)
    String userId = prefs.getString('user_id') ?? 'guest';
    
    String title = "${DateFormat('yyyy-MM-dd').format(DateTime.now())} ${widget.mode}";
    final record = WorkoutRecord(
      date: title, 
      distance: _gps.dist.toStringAsFixed(2), 
      time: _formatTime(_gps.seconds), 
      points: _gps.routePoints
    );

    // 저장 키 이름에 아이디를 포함시킴 (예: workouts_인구)
    String storageKey = 'workouts_$userId';
    List<String> r = prefs.getStringList(storageKey) ?? [];
    r.add(record.toJson());
    await prefs.setStringList(storageKey, r);
  }

  Widget _info(String l, String v) => Column(children: [Text(l, style: const TextStyle(color: Colors.white70, fontSize: 12)), Text(v, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]);
  String _formatTime(int s) => '${(s ~/ 3600).toString().padLeft(2, '0')}:${((s % 3600) ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
}