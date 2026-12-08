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
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      home: const TaskPage(),
    );
  }
}

class TaskPage extends StatefulWidget {
  const TaskPage({super.key});

  @override
  State<TaskPage> createState() => _TaskPageState();
}

class _TaskPageState extends State<TaskPage> {
  final List<String> _tasks = [
    'Flutter 공부하기',
    'Dart 문법 복습하기',
  ];

  // 원본 상태
  final List<bool> _done = [false, false];

  // 남은 할 일 계산
  int get _remaining =>
      _done.where((done) => !done).length;

  // 완료 및 취소
  void _toggleDone(int index) {
    setState(() {
      _done[index] = !_done[index];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Week 05 · Task App'),
        backgroundColor: Colors.teal.shade100,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            '남은 할 일: $_remaining개',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          for (int i = 0; i < _tasks.length; i++)
            Card(
              child: ListTile(
                leading: Icon(
                  _done[i]
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: _done[i]
                      ? Colors.green
                      : Colors.grey,
                ),
                title: Text(_tasks[i]),
                subtitle: Text(
                  _done[i] ? '완료' : '미완료',
                ),
                trailing: ElevatedButton(
                  onPressed: () => _toggleDone(i),
                  child: Text(
                    _done[i] ? '취소' : '완료',
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}