import 'package:flutter/material.dart';
import 'user_settings_screen.dart';
import 'language_settings_screen.dart';
import 'notification_settings_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("설정", style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: ListView(
        children: [
          const SizedBox(height: 10),
          _buildSettingItem(context, Icons.person, "사용자 설정", "정보 수정", const UserSettingsScreen()),
          _buildSettingItem(context, Icons.language, "언어 설정", "한국어/English", const LanguageSettingsScreen()),
          _buildSettingItem(context, Icons.notifications, "알림 설정", "음성 안내", const NotificationSettingsScreen()),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline, color: Colors.blueGrey),
            title: const Text("앱 버전"),
            trailing: const Text("1.4.2", style: TextStyle(color: Colors.grey)),
          ),
          const Padding(
            padding: EdgeInsets.all(20.0),
            child: Text(
              "K-Path와 함께 안전한 활동 되세요!",
              style: TextStyle(color: Colors.grey, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingItem(BuildContext context, IconData icon, String title, String value, Widget nextScreen) {
    return ListTile(
      leading: Icon(icon, color: Colors.blueGrey),
      title: Text(title),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: const TextStyle(color: Colors.grey)),
          const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
        ],
      ),
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => nextScreen));
      },
    );
  }
}