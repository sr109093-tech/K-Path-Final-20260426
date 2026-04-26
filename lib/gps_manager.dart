import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'translations.dart'; // 🔗 이 연결 고리가 추가되었습니다!

class GpsManager {
  bool isTracking = false;
  List<LatLng> routePoints = [];
  double dist = 0.0;
  double speed = 0.0;
  double avgSpeed = 0.0;
  double calories = 0.0;
  int seconds = 0;
  double _lastNotifiedDist = 0.0;
  
  Timer? _timer;
  StreamSubscription<Position>? _posSub;
  final FlutterTts _tts = FlutterTts();

  // 🗣️ 초기화 시 언어 설정 반영
  void initTts(bool isEnglish) {
    _tts.setLanguage(isEnglish ? "en-US" : "ko-KR");
  }

  void start(bool isEnglish, Function onUpdate) {
    isTracking = true;
    routePoints.clear();
    dist = 0.0;
    seconds = 0;
    _lastNotifiedDist = 0.0;
    
    // 시작 멘트
    _tts.speak(isEnglish ? "Start workout." : "운동을 시작합니다.");

    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      seconds++;
      if (seconds > 0) avgSpeed = (dist / (seconds / 3600));
      calories = dist * 60;
      onUpdate();
    });

    _posSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 5),
    ).listen((pos) async {
      LatLng newPoint = LatLng(pos.latitude, pos.longitude);
      if (routePoints.isNotEmpty) {
        dist += Geolocator.distanceBetween(
          routePoints.last.latitude, routePoints.last.longitude,
          pos.latitude, pos.longitude) / 1000;
      }
      routePoints.add(newPoint);
      speed = pos.speed * 3.6;

      // 🔊 500미터마다 음성 안내
      if (dist - _lastNotifiedDist >= 0.5) {
        final prefs = await SharedPreferences.getInstance();
        bool useVoice = prefs.getBool('voice_notify') ?? true;
        if (useVoice) {
          String msg = isEnglish 
            ? "Current distance is ${dist.toStringAsFixed(1)} kilometers. Speed is ${avgSpeed.toStringAsFixed(1)} kilometers per hour." 
            : "현재 주행 거리는 ${dist.toStringAsFixed(1)} 킬로미터이며, 평균 속도는 시속 ${avgSpeed.toStringAsFixed(1)} 킬로미터입니다.";
          _tts.speak(msg);
        }
        _lastNotifiedDist = dist;
      }

      onUpdate();
    });
  }

  void stop() {
    isTracking = false;
    _timer?.cancel();
    _posSub?.cancel();
    // 🛑 종료 멘트 (AppText 에러 해결 지점)
    _tts.speak(AppText.lang == 'en' ? "Workout finished." : "운동을 종료합니다.");
  }
}