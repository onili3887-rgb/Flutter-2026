import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.blue),
      home: const ProfilePage(),
    );
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Week 04 · Profile'),
        backgroundColor: Colors.blue.shade100,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // AC1: 프로필 머리말
          const Row(
            children: [
              CircleAvatar(
                radius: 35,
                child: Icon(Icons.person, size: 40),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Flutter 학생',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text('컴퓨터공학 전공'),
                    Text('앱 개발을 공부하고 있습니다.'),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // AC2: 정보 카드 세 개
          const Card(
            child: ListTile(
              leading: Icon(Icons.code),
              title: Text('관심 분야'),
              subtitle: Text('Flutter 및 모바일 앱 개발'),
            ),
          ),

          const Card(
            child: ListTile(
              leading: Icon(Icons.flag),
              title: Text('이번 주 목표'),
              subtitle: Text('Flutter 위젯 활용하기'),
            ),
          ),

          const Card(
            child: ListTile(
              leading: Icon(Icons.email),
              title: Text('연락 방법'),
              subtitle: Text('학교 학습 커뮤니티'),
            ),
          ),

          const SizedBox(height: 24),

          // AC3: 버튼과 완료 알림
          ElevatedButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('프로필을 확인했습니다'),
                ),
              );
            },
            child: const Text('프로필 확인'),
          ),
        ],
      ),
    );
  }
}