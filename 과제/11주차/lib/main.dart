import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const SubTrackApp());
}

const navy = Color(0xFF253B65);

String formatMoney(int amount) {
  return '${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => ',')}원';
}

String formatDate(DateTime date) {
  return '${date.year}년 ${date.month}월 ${date.day}일';
}

class Subscription {
  final int id;
  final String serviceName;
  final String category;
  final int amount;
  final String billingCycle;
  final DateTime nextPaymentDate;

  const Subscription({
    required this.id,
    required this.serviceName,
    required this.category,
    required this.amount,
    required this.billingCycle,
    required this.nextPaymentDate,
  });
}

class SubTrackApp extends StatelessWidget {
  const SubTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SubTrack',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: navy),
        scaffoldBackgroundColor: const Color(0xFFF1F4F9),
        useMaterial3: true,
      ),
      home: const DashboardPage(),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final List<Subscription> subscriptions = [];
  int nextId = 1;

  int get totalAmount {
    return subscriptions.fold(0, (sum, item) => sum + item.amount);
  }

  Future<void> addSubscription() async {
    final result = await Navigator.push<Subscription>(
      context,
      MaterialPageRoute(builder: (context) => AddSubscriptionPage(id: nextId)),
    );

    if (!mounted || result == null) return;

    setState(() {
      subscriptions.add(result);
      nextId++;
    });

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('구독이 등록되었습니다.')));
  }

  Future<void> editSubscription(Subscription item) async {
    final result = await Navigator.push<Subscription>(
      context,
      MaterialPageRoute(
        builder: (context) => AddSubscriptionPage(id: item.id, initial: item),
      ),
    );
    if (!mounted || result == null) return;
    final index = subscriptions.indexWhere((entry) => entry.id == item.id);
    if (index == -1 || result.id != item.id) return;
    setState(() {
      subscriptions[index] = result;
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('구독 정보가 수정되었습니다.')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        title: const Text(
          'SubTrack',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: navy,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '예상 월 구독료',
                        style: TextStyle(color: Colors.white70, fontSize: 16),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        formatMoney(totalAmount),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '구독 ${subscriptions.length}개',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  '내 구독 목록',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: subscriptions.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.subscriptions_outlined,
                                size: 64,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 16),
                              Text(
                                '등록된 구독이 없습니다.',
                                style: TextStyle(fontSize: 18),
                              ),
                              SizedBox(height: 8),
                              Text(
                                '구독 추가 버튼을 눌러 시작하세요.',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount: subscriptions.length,
                          itemBuilder: (context, index) {
                            final item = subscriptions[index];

                            return Card(
                              color: Colors.white,
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    const CircleAvatar(
                                      backgroundColor: navy,
                                      foregroundColor: Colors.white,
                                      child: Icon(Icons.subscriptions),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.serviceName,
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Text(
                                            '${item.category} · ${item.billingCycle}',
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            '다음 결제일: ${formatDate(item.nextPaymentDate)}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      formatMoney(item.amount),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: navy,
                                        fontSize: 16,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: '구독 수정',
                                      onPressed: () => editSubscription(item),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        color: navy,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 12),
                const Center(
                  child: Text(
                    '학습용 · 메모리 임시 저장',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: addSubscription,
                    icon: const Icon(Icons.add),
                    label: const Text('구독 추가', style: TextStyle(fontSize: 17)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: navy,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AddSubscriptionPage extends StatefulWidget {
  final int id;

  final Subscription? initial;

  const AddSubscriptionPage({super.key, required this.id, this.initial});

  @override
  State<AddSubscriptionPage> createState() => _AddSubscriptionPageState();
}

class _AddSubscriptionPageState extends State<AddSubscriptionPage> {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final categoryController = TextEditingController();
  final amountController = TextEditingController();

  DateTime? selectedDate;
  bool get isEditing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final item = widget.initial;
    if (item != null) {
      nameController.text = item.serviceName;
      categoryController.text = item.category;
      amountController.text = item.amount.toString();
      selectedDate = item.nextPaymentDate;
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    categoryController.dispose();
    amountController.dispose();
    super.dispose();
  }

  Future<void> selectDate() async {
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );

    if (!mounted || picked == null) return;

    setState(() {
      selectedDate = picked;
    });
  }

  void saveSubscription() {
    if (!formKey.currentState!.validate()) return;

    if (selectedDate == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('다음 결제일을 선택하세요.')));
      return;
    }

    final subscription = Subscription(
      id: widget.id,
      serviceName: nameController.text.trim(),
      category: categoryController.text.trim().isEmpty
          ? '기타'
          : categoryController.text.trim(),
      amount: int.parse(amountController.text.trim()),
      billingCycle: '매월',
      nextPaymentDate: selectedDate!,
    );

    Navigator.pop(context, subscription);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? '구독 수정' : '구독 추가'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isEditing ? '기존 구독 수정' : '새로운 구독 등록',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: '서비스명',
                      hintText: '예: Netflix',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return '서비스명을 입력하세요.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    controller: categoryController,
                    decoration: const InputDecoration(
                      labelText: '카테고리',
                      hintText: '예: 영상, 음악',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    controller: amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      signed: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: '월 결제 금액',
                      hintText: '예: 13500',
                      suffixText: '원',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final amount = int.tryParse(value?.trim() ?? '');

                      if (amount == null || amount <= 0) {
                        return '0보다 큰 정수를 입력하세요.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 18),
                  const InputDecorator(
                    decoration: InputDecoration(
                      labelText: '결제 주기',
                      border: OutlineInputBorder(),
                    ),
                    child: Text('매월'),
                  ),
                  const SizedBox(height: 18),
                  OutlinedButton.icon(
                    onPressed: selectDate,
                    icon: const Icon(Icons.calendar_month),
                    label: Text(
                      selectedDate == null
                          ? '다음 결제일 선택'
                          : formatDate(selectedDate!),
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 54),
                    ),
                  ),
                  const SizedBox(height: 28),
                  ElevatedButton(
                    onPressed: saveSubscription,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: navy,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 54),
                    ),
                    child: Text(
                      isEditing ? '수정 저장' : '등록하기',
                      style: const TextStyle(fontSize: 17),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
