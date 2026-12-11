import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const SubTrackApp());
}

const navy = Color(0xFF253B65);
const navyDark = Color(0xFF1A2B4C);
const surfaceBg = Color(0xFFF1F4F9);
const categoryPalette = [
  navy,
  Color(0xFF3E6CB9),
  Color(0xFF2E9E8F),
  Color(0xFFE08E36),
  Color(0xFF7B61FF),
  Color(0xFF5C7080),
];

String formatMoney(int amount) {
  return '${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => ',')}원';
}

String formatDate(DateTime date) {
  return '${date.year}년 ${date.month}월 ${date.day}일';
}

/// Returns calendar-day difference from [now] to [paymentDate].
int daysUntilPayment(DateTime paymentDate, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(paymentDate.year, paymentDate.month, paymentDate.day);
  return target.difference(today).inDays;
}

/// Formats a D-Day badge label from [daysLeft].
String formatDDay(int daysLeft) {
  if (daysLeft == 0) return 'D-Day';
  if (daysLeft > 0) return 'D-$daysLeft';
  return '결제일 지남';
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

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'serviceName': serviceName,
      'category': category,
      'amount': amount,
      'billingCycle': billingCycle,
      'nextPaymentDate': nextPaymentDate.toIso8601String(),
    };
  }

  factory Subscription.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final serviceName = json['serviceName'];
    final category = json['category'];
    final amount = json['amount'];
    final billingCycle = json['billingCycle'];
    final nextPaymentDate = json['nextPaymentDate'];

    if (id is! int ||
        id <= 0 ||
        serviceName is! String ||
        serviceName.trim().isEmpty ||
        category is! String ||
        amount is! int ||
        amount <= 0 ||
        billingCycle is! String ||
        nextPaymentDate is! String) {
      throw const FormatException('Invalid subscription fields');
    }

    return Subscription(
      id: id,
      serviceName: serviceName,
      category: category,
      amount: amount,
      billingCycle: billingCycle,
      nextPaymentDate: DateTime.parse(nextPaymentDate),
    );
  }
}

class SubscriptionStorage {
  static const subscriptionsKey = 'subtrack_subscriptions';
  static const nextIdKey = 'subtrack_next_id';
  static const monthlyBudgetKey = 'subtrack_monthly_budget';

  const SubscriptionStorage();

  Future<({List<Subscription> subscriptions, int nextId})> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(subscriptionsKey);
    final savedNextId = prefs.getInt(nextIdKey);

    if (raw == null) {
      return (
        subscriptions: <Subscription>[],
        nextId: (savedNextId != null && savedNextId > 0) ? savedNextId : 1,
      );
    }

    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw const FormatException('Stored subscriptions must be a JSON list');
    }

    final loaded = decoded.map((entry) {
      if (entry is! Map) {
        throw const FormatException('Stored subscription entry must be a map');
      }
      return Subscription.fromJson(Map<String, dynamic>.from(entry));
    }).toList();

    final maxExistingId = loaded.fold<int>(
      0,
      (maxId, item) => item.id > maxId ? item.id : maxId,
    );
    final baselineNextId = (savedNextId != null && savedNextId > 0)
        ? savedNextId
        : 1;
    final restoredNextId = baselineNextId > maxExistingId
        ? baselineNextId
        : maxExistingId + 1;

    return (subscriptions: loaded, nextId: restoredNextId);
  }

  Future<void> save(List<Subscription> subscriptions, int nextId) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(subscriptions.map((e) => e.toJson()).toList());
    final savedList = await prefs.setString(subscriptionsKey, encoded);
    final savedNextId = await prefs.setInt(nextIdKey, nextId);
    if (!savedList || !savedNextId) {
      throw Exception('Failed to persist subscriptions');
    }
  }

  Future<int?> loadBudget() async {
    final prefs = await SharedPreferences.getInstance();
    final budget = prefs.getInt(monthlyBudgetKey);
    if (budget == null) return null;
    if (budget <= 0) {
      throw const FormatException('Stored monthly budget must be positive');
    }
    return budget;
  }

  Future<void> saveBudget(int? budget) async {
    final prefs = await SharedPreferences.getInstance();
    if (budget == null) {
      final removed = await prefs.remove(monthlyBudgetKey);
      if (!removed) {
        throw Exception('Failed to clear monthly budget');
      }
      return;
    }
    final saved = await prefs.setInt(monthlyBudgetKey, budget);
    if (!saved) {
      throw Exception('Failed to persist monthly budget');
    }
  }
}

class SubTrackApp extends StatelessWidget {
  final SubscriptionStorage storage;
  final DateTime Function() nowProvider;

  const SubTrackApp({
    super.key,
    this.storage = const SubscriptionStorage(),
    this.nowProvider = DateTime.now,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SubTrack',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: navy),
        scaffoldBackgroundColor: surfaceBg,
        useMaterial3: true,
      ),
      home: DashboardPage(storage: storage, nowProvider: nowProvider),
    );
  }
}

class DashboardPage extends StatefulWidget {
  final SubscriptionStorage storage;
  final DateTime Function() nowProvider;

  const DashboardPage({
    super.key,
    this.storage = const SubscriptionStorage(),
    this.nowProvider = DateTime.now,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final List<Subscription> subscriptions = [];
  int nextId = 1;
  int? monthlyBudget;
  bool isLoading = true;
  String? loadErrorMessage;

  bool get isBusyOrBlocked => isLoading || loadErrorMessage != null;

  int get totalAmount {
    return subscriptions.fold(0, (sum, item) => sum + item.amount);
  }

  int get yearlyAmount => totalAmount * 12;

  List<({String category, int amount, double ratio})> get categoryStats {
    if (subscriptions.isEmpty) return const [];
    final totals = <String, int>{};
    for (final item in subscriptions) {
      totals[item.category] = (totals[item.category] ?? 0) + item.amount;
    }
    final sorted = totals.entries.toList()
      ..sort((a, b) {
        final amountCmp = b.value.compareTo(a.value);
        return amountCmp != 0 ? amountCmp : a.key.compareTo(b.key);
      });
    final total = totalAmount;
    return sorted
        .map(
          (entry) => (
            category: entry.key,
            amount: entry.value,
            ratio: total > 0 ? entry.value / total : 0.0,
          ),
        )
        .toList();
  }

  List<({Subscription item, int daysLeft})> get upcomingPayments {
    final now = widget.nowProvider();
    final upcoming =
        subscriptions
            .map(
              (item) => (
                item: item,
                daysLeft: daysUntilPayment(item.nextPaymentDate, now),
              ),
            )
            .where((entry) => entry.daysLeft >= 0 && entry.daysLeft <= 7)
            .toList()
          ..sort((a, b) {
            final dayCmp = a.daysLeft.compareTo(b.daysLeft);
            return dayCmp != 0 ? dayCmp : a.item.id.compareTo(b.item.id);
          });
    return upcoming;
  }

  @override
  void initState() {
    super.initState();
    loadSubscriptions();
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> loadSubscriptions() async {
    try {
      final loaded = await widget.storage.load();
      final loadedBudget = await widget.storage.loadBudget();
      if (!mounted) return;
      setState(() {
        subscriptions
          ..clear()
          ..addAll(loaded.subscriptions);
        nextId = loaded.nextId;
        monthlyBudget = loadedBudget;
        isLoading = false;
        loadErrorMessage = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        loadErrorMessage = '저장된 구독 정보를 불러오지 못했습니다. 기존 데이터 보호를 위해 덮어쓰지 않았습니다.';
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _showSnackBar('저장된 구독 정보를 불러오지 못했습니다.');
      });
    }
  }

  Future<void> configureBudget() async {
    if (isBusyOrBlocked) return;

    final actionResult = await showDialog<int?>(
      context: context,
      builder: (context) => _BudgetDialog(initialBudget: monthlyBudget),
    );

    if (!mounted || actionResult == null) return;
    final int? newBudget = actionResult == -1 ? null : actionResult;

    try {
      await widget.storage.saveBudget(newBudget);
    } catch (_) {
      if (!mounted) return;
      _showSnackBar('월 예산을 저장하지 못했습니다.');
      return;
    }

    if (!mounted) return;
    setState(() {
      monthlyBudget = newBudget;
    });
    _showSnackBar(newBudget == null ? '월 예산이 해제되었습니다.' : '월 예산이 저장되었습니다.');
  }

  Future<void> addSubscription() async {
    if (isBusyOrBlocked) return;

    final result = await Navigator.push<Subscription>(
      context,
      MaterialPageRoute(builder: (context) => AddSubscriptionPage(id: nextId)),
    );

    if (!mounted || result == null) return;

    final updated = [...subscriptions, result];
    final updatedNextId = nextId + 1;

    try {
      await widget.storage.save(updated, updatedNextId);
    } catch (_) {
      if (!mounted) return;
      _showSnackBar('구독 정보를 저장하지 못했습니다.');
      return;
    }

    if (!mounted) return;
    setState(() {
      subscriptions
        ..clear()
        ..addAll(updated);
      nextId = updatedNextId;
    });

    _showSnackBar('구독이 등록되었습니다.');
  }

  Future<void> editSubscription(Subscription item) async {
    if (isBusyOrBlocked) return;

    final result = await Navigator.push<Subscription>(
      context,
      MaterialPageRoute(
        builder: (context) => AddSubscriptionPage(id: item.id, initial: item),
      ),
    );
    if (!mounted || result == null) return;
    final index = subscriptions.indexWhere((entry) => entry.id == item.id);
    if (index == -1 || result.id != item.id) return;

    final updated = [...subscriptions];
    updated[index] = result;

    try {
      await widget.storage.save(updated, nextId);
    } catch (_) {
      if (!mounted) return;
      _showSnackBar('구독 정보를 저장하지 못했습니다.');
      return;
    }

    if (!mounted) return;
    setState(() {
      subscriptions[index] = result;
    });
    _showSnackBar('구독 정보가 수정되었습니다.');
  }

  Future<void> deleteSubscription(Subscription item) async {
    if (isBusyOrBlocked) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('구독 삭제'),
        content: Text(
          '${item.serviceName} (${formatMoney(item.amount)}) 구독을 삭제하시겠습니까?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('삭제'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    final updated = subscriptions
        .where((entry) => entry.id != item.id)
        .toList();

    try {
      await widget.storage.save(updated, nextId);
    } catch (_) {
      if (!mounted) return;
      _showSnackBar('구독 정보를 저장하지 못했습니다.');
      return;
    }

    if (!mounted) return;
    setState(() {
      subscriptions.removeWhere((entry) => entry.id == item.id);
    });

    _showSnackBar('구독이 삭제되었습니다.');
  }

  Widget _buildHeroSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [navy, navyDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x241A2B4C),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  '예상 월 구독료',
                  style: TextStyle(color: Colors.white70, fontSize: 15),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0x26FFFFFF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '구독 ${subscriptions.length}개',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            formatMoney(totalAmount),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0x1FFFFFFF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 16,
                  color: Colors.white70,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '연간 예상 구독료: ${formatMoney(yearlyAmount)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBudgetCard() {
    final budget = monthlyBudget;
    final hasBudget = budget != null && budget > 0;
    final usagePercent = hasBudget ? (totalAmount / budget) * 100 : 0.0;
    final remaining = hasBudget ? budget - totalAmount : 0;
    final isOverBudget = hasBudget && remaining < 0;
    final isWarning = hasBudget && !isOverBudget && usagePercent >= 80;
    final accentColor = isOverBudget
        ? Colors.red.shade700
        : isWarning
        ? Colors.orange.shade700
        : navy;

    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isOverBudget ? Colors.red.shade200 : const Color(0xFFE3E8F2),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: navy,
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    '월 예산 관리',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: isBusyOrBlocked ? null : configureBudget,
                  child: Text(hasBudget ? '예산 변경' : '예산 설정'),
                ),
              ],
            ),
            if (!hasBudget)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  '월 예산을 설정하면 사용률과 초과 경고를 확인할 수 있습니다.',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              )
            else ...[
              const SizedBox(height: 6),
              Text(
                '목표 예산 ${formatMoney(budget)} · 현재 지출 ${formatMoney(totalAmount)}',
                style: const TextStyle(fontSize: 13, color: Colors.black87),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: (totalAmount / budget).clamp(0.0, 1.0),
                  minHeight: 10,
                  backgroundColor: const Color(0xFFE8EEF7),
                  color: accentColor,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '사용률 ${usagePercent.toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: accentColor,
                      fontSize: 14,
                    ),
                  ),
                  if (isOverBudget)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 16,
                            color: Colors.red.shade700,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '예산 ${formatMoney(remaining.abs())} 초과',
                            style: TextStyle(
                              color: Colors.red.shade700,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Text(
                      '남은 예산 ${formatMoney(remaining)}',
                      style: const TextStyle(
                        color: Colors.black87,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildUpcomingPaymentsCard() {
    final upcoming = upcomingPayments;
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE3E8F2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.event_available_outlined,
                  color: navy,
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    '다가오는 결제 (7일 이내)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                ),
                if (upcoming.isNotEmpty)
                  Text(
                    '${upcoming.length}건',
                    style: const TextStyle(
                      color: navy,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (upcoming.isEmpty)
              const Text(
                '7일 이내 결제 예정 구독이 없습니다.',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              )
            else
              ...upcoming
                  .take(3)
                  .map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${entry.item.serviceName} · ${formatDate(entry.item.nextPaymentDate)}',
                              style: const TextStyle(fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _buildDDayBadge(entry.daysLeft),
                        ],
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryChartCard() {
    final stats = categoryStats;
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE3E8F2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.pie_chart_outline, color: navy, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '카테고리별 지출 비율',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (stats.isEmpty || totalAmount <= 0)
              const Text(
                '구독을 등록하면 카테고리별 지출 비율을 확인할 수 있습니다.',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              )
            else ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: 14,
                  child: Row(
                    children: [
                      for (var i = 0; i < stats.length; i++)
                        if (stats[i].amount > 0)
                          Expanded(
                            flex: stats[i].amount,
                            child: Container(
                              color:
                                  categoryPalette[i % categoryPalette.length],
                            ),
                          ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              for (var i = 0; i < stats.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color:
                                  categoryPalette[i % categoryPalette.length],
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              stats[i].category,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '${formatMoney(stats[i].amount)} (${(stats[i].ratio * 100).toStringAsFixed(1)}%)',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: stats[i].ratio,
                          minHeight: 6,
                          backgroundColor: const Color(0xFFE8EEF7),
                          color: categoryPalette[i % categoryPalette.length],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDDayBadge(int daysLeft) {
    final isToday = daysLeft == 0;
    final isSoon = daysLeft > 0 && daysLeft <= 7;
    final isPast = daysLeft < 0;

    final Color bgColor = isToday
        ? Colors.red.shade50
        : isSoon
        ? Colors.orange.shade50
        : isPast
        ? Colors.grey.shade200
        : const Color(0xFFE8EEF7);
    final Color fgColor = isToday
        ? Colors.red.shade700
        : isSoon
        ? Colors.orange.shade800
        : isPast
        ? Colors.grey.shade700
        : navy;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        formatDDay(daysLeft),
        style: TextStyle(
          color: fgColor,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildSubscriptionCard(Subscription item) {
    final daysLeft = daysUntilPayment(
      item.nextPaymentDate,
      widget.nowProvider(),
    );

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE3E8F2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const CircleAvatar(
              backgroundColor: navy,
              foregroundColor: Colors.white,
              child: Icon(Icons.subscriptions),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        item.serviceName,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      _buildDDayBadge(daysLeft),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.category} · ${item.billingCycle}',
                    style: const TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '다음 결제일: ${formatDate(item.nextPaymentDate)}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  formatMoney(item.amount),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: navy,
                    fontSize: 15,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: '구독 수정',
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.all(6),
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      onPressed: isBusyOrBlocked
                          ? null
                          : () => editSubscription(item),
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: navy,
                        size: 20,
                      ),
                    ),
                    IconButton(
                      tooltip: '구독 삭제',
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.all(6),
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      onPressed: isBusyOrBlocked
                          ? null
                          : () => deleteSubscription(item),
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.red,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubscriptionsStateView({required bool shrinkWrap}) {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 36),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('저장된 구독 정보를 불러오는 중입니다.'),
            ],
          ),
        ),
      );
    }

    if (loadErrorMessage != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 36),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                loadErrorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    if (subscriptions.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 36),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.subscriptions_outlined, size: 64, color: Colors.grey),
              SizedBox(height: 16),
              Text('등록된 구독이 없습니다.', style: TextStyle(fontSize: 18)),
              SizedBox(height: 8),
              Text('구독 추가 버튼을 눌러 시작하세요.', style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
      itemCount: subscriptions.length,
      itemBuilder: (context, index) =>
          _buildSubscriptionCard(subscriptions[index]),
    );
  }

  Widget _buildInsightsColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeroSummaryCard(),
        const SizedBox(height: 14),
        _buildBudgetCard(),
        const SizedBox(height: 14),
        _buildUpcomingPaymentsCard(),
        const SizedBox(height: 14),
        _buildCategoryChartCard(),
      ],
    );
  }

  Widget _buildListHeader() {
    return const Text(
      '내 구독 목록',
      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: navy),
    );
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
      body: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 720;

                if (isWide) {
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1080),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 5,
                              child: SingleChildScrollView(
                                child: _buildInsightsColumn(),
                              ),
                            ),
                            const SizedBox(width: 24),
                            Expanded(
                              flex: 6,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildListHeader(),
                                  const SizedBox(height: 12),
                                  Expanded(
                                    child: _buildSubscriptionsStateView(
                                      shrinkWrap: false,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildInsightsColumn(),
                          const SizedBox(height: 20),
                          _buildListHeader(),
                          const SizedBox(height: 12),
                          _buildSubscriptionsStateView(shrinkWrap: true),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE3E8F2))),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1080),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        '구독 정보는 이 기기에 저장됩니다.',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: isBusyOrBlocked ? null : addSubscription,
                          icon: const Icon(Icons.add),
                          label: const Text(
                            '구독 추가',
                            style: TextStyle(fontSize: 17),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: navy,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetDialog extends StatefulWidget {
  final int? initialBudget;

  const _BudgetDialog({this.initialBudget});

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController controller;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController(
      text: widget.initialBudget?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('월 예산 설정'),
      content: Form(
        key: formKey,
        child: TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: '월 예산 금액',
            hintText: '예: 30000',
            suffixText: '원',
            border: OutlineInputBorder(),
          ),
          validator: (value) {
            final parsed = int.tryParse(value?.trim() ?? '');
            if (parsed == null || parsed <= 0) {
              return '0보다 큰 정수를 입력하세요.';
            }
            return null;
          },
        ),
      ),
      actions: [
        if (widget.initialBudget != null)
          TextButton(
            onPressed: () => Navigator.pop(context, -1),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('예산 해제'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        ElevatedButton(
          onPressed: () {
            if (!formKey.currentState!.validate()) return;
            Navigator.pop(context, int.parse(controller.text.trim()));
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: navy,
            foregroundColor: Colors.white,
          ),
          child: const Text('저장'),
        ),
      ],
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
