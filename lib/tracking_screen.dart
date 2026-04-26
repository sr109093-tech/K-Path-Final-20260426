import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'gps_manager.dart';

class TrackingScreen extends StatefulWidget {
  final String mode;
  final bool isEnglish;

  const TrackingScreen({
    super.key,
    required this.mode,
    required this.isEnglish,
  });

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  final MapController _mapController = MapController();
  final ImagePicker _picker = ImagePicker();
  final GpsManager _gpsManager = GpsManager();
  
  bool _isTracking = false;
  Position? _currentPosition;
  bool _isSatelliteMode = false;

  String _duration = "00:00:00";
  double _dist = 0.0;
  double _calories = 0.0;

  @override
  void initState() {
    super.initState();
    _initCurrentLocation();
    _gpsManager.initTts(widget.isEnglish);
  }

  Future<void> _initCurrentLocation() async {
    try {
      Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      if (mounted) {
        setState(() => _currentPosition = position);
        _mapController.move(LatLng(position.latitude, position.longitude), 16.0);
      }
    } catch (e) {
      debugPrint("초기 위치 에러: $e");
    }
  }

  void _updateStats() {
    if (mounted) {
      setState(() {
        _dist = _gpsManager.dist;
        _calories = _gpsManager.calories;
        int h = _gpsManager.seconds ~/ 3600;
        int m = (_gpsManager.seconds % 3600) ~/ 60;
        int s = _gpsManager.seconds % 60;
        _duration = "${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}";
      });
    }
  }

  // 카메라 기능 복구
  Future<void> _openCamera() async {
    final XFile? photo = await _picker.pickImage(source: ImageSource.camera);
    if (photo != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.isEnglish ? 'Photo saved' : '사진이 촬영되었습니다.'))
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.mode} ${widget.isEnglish ? 'Tracking' : '기록'}'),
        backgroundColor: const Color(0xFF1A1A2E),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentPosition != null 
                  ? LatLng(_currentPosition!.latitude, _currentPosition!.longitude)
                  : const LatLng(37.5665, 126.9780),
              initialZoom: 16.0,
            ),
            children: [
              TileLayer(
                urlTemplate: _isSatelliteMode
                    ? 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'
                    : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.k_path.app.k_path_final',
              ),
              PolylineLayer(
                polylines: [
                  Polyline(points: _gpsManager.routePoints, strokeWidth: 5, color: Colors.cyanAccent),
                ],
              ),
              if (_currentPosition != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _gpsManager.routePoints.isNotEmpty 
                          ? _gpsManager.routePoints.last 
                          : LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
                      child: const Icon(Icons.location_on, color: Colors.red, size: 40),
                    ),
                  ],
                ),
            ],
          ),

          // 상단 상태바 (보라색 반투명)
          Positioned(
            top: 10, left: 10, right: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.purple.withOpacity(0.6),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatColumn(widget.isEnglish ? 'Dist' : '거리', '${_dist.toStringAsFixed(2)} km'),
                  _buildStatColumn(widget.isEnglish ? 'Time' : '시간', _duration),
                  _buildStatColumn(widget.isEnglish ? 'Calories' : '칼로리', '${_calories.toInt()} kcal'),
                ],
              ),
            ),
          ),

          // 우측 도구 버튼들 (카메라 버튼 복구됨)
          Positioned(
            right: 20,
            top: 100,
            child: Column(
              children: [
                FloatingActionButton.small(
                  heroTag: 'map_type',
                  onPressed: () => setState(() => _isSatelliteMode = !_isSatelliteMode),
                  backgroundColor: _isSatelliteMode ? Colors.cyanAccent : Colors.white.withOpacity(0.8),
                  child: const Icon(Icons.layers, color: Colors.black),
                ),
                const SizedBox(height: 10),
                FloatingActionButton.small(
                  heroTag: 'camera',
                  onPressed: _openCamera, // 복구된 카메라 기능 연결
                  backgroundColor: Colors.white.withOpacity(0.8),
                  child: const Icon(Icons.camera_alt, color: Colors.black),
                ),
                const SizedBox(height: 10),
                FloatingActionButton.small(
                  heroTag: 'my_location',
                  onPressed: () async {
                    Position position = await Geolocator.getCurrentPosition();
                    _mapController.move(LatLng(position.latitude, position.longitude), 16.0);
                  },
                  backgroundColor: Colors.white.withOpacity(0.8),
                  child: const Icon(Icons.my_location, color: Colors.blue),
                ),
              ],
            ),
          ),

          // 하단 시작/종료 버튼
          Positioned(
            bottom: 40, left: 0, right: 0,
            child: Center(
              child: FloatingActionButton.extended(
                onPressed: _toggleTracking,
                backgroundColor: _isTracking ? Colors.orange : Colors.cyanAccent,
                label: Text(
                  _isTracking ? (widget.isEnglish ? 'Pause' : '일시정지') : (widget.isEnglish ? 'Start' : '시작하기'),
                  style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                ),
                icon: Icon(_isTracking ? Icons.pause : Icons.play_arrow, color: Colors.black),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _toggleTracking() async {
    if (_isTracking) {
      _showExitConfirmation();
    } else {
      Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      setState(() {
        _isTracking = true;
        _currentPosition = position;
      });
      _mapController.move(LatLng(position.latitude, position.longitude), 16.0);
      _gpsManager.start(widget.isEnglish, _updateStats);
    }
  }

  void _showExitConfirmation() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1A2E),
          title: Text(widget.isEnglish ? 'Workout Paused' : '운동 일시정지', style: const TextStyle(color: Colors.white)),
          actions: [
            TextButton(
              child: Text(widget.isEnglish ? 'Resume' : '이어쓰기'),
              onPressed: () => Navigator.pop(context),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              child: Text(widget.isEnglish ? 'Save' : '저장 및 종료'),
              onPressed: () {
                Navigator.pop(context);
                _stopAndSave();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _stopAndSave() async {
    await _gpsManager.saveGpx(widget.mode);
    _gpsManager.stop();
    if (mounted) Navigator.pop(context);
  }

  Widget _buildStatColumn(String label, String value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
      ],
    );
  }
}