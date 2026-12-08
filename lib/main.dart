import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const FlipCashApp());
}

class FlipCashApp extends StatelessWidget {
  const FlipCashApp({super.key});

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF174B36);
    const cream = Color(0xFFFFF8F0);

    return MaterialApp(
      title: 'FlipCash',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: GoogleFonts.poppins().fontFamily,
        colorScheme: ColorScheme.fromSeed(
          seedColor: green,
          primary: green,
          surface: cream,
        ),
        scaffoldBackgroundColor: cream,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFFFFDFC),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE9DED0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE9DED0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: green, width: 1.5),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: cream,
          foregroundColor: green,
          centerTitle: false,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: TextStyle(
            fontFamily: 'Poppins',
            color: green,
            fontSize: 24,
            fontWeight: FontWeight.w800,
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: green,
          contentTextStyle: GoogleFonts.poppins(color: Colors.white),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      home: const ExpenseHomePage(),
    );
  }
}

class Expense {
  const Expense({
    required this.title,
    required this.amount,
    required this.category,
  });

  final String title;
  final double amount;
  final ExpenseCategory category;

  Map<String, Object> toJson() => {
    'title': title,
    'amount': amount,
    'category': category.name,
  };

  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      title: json['title'] as String,
      amount: (json['amount'] as num).toDouble(),
      category: ExpenseCategory.values.byName(json['category'] as String),
    );
  }
}

enum ExpenseCategory {
  food('Food', Icons.restaurant_outlined, Color(0xFFFFEBD6), Color(0xFFE58A22)),
  transport(
    'Transport',
    Icons.directions_bus_outlined,
    Color(0xFFE1F0FF),
    Color(0xFF4285C5),
  ),
  airtime(
    'Airtime',
    Icons.smartphone_outlined,
    Color(0xFFECE5FF),
    Color(0xFF805ACB),
  ),
  shopping(
    'Shopping',
    Icons.shopping_bag_outlined,
    Color(0xFFFFE5ED),
    Color(0xFFD9577B),
  ),
  other(
    'Other',
    Icons.receipt_long_outlined,
    Color(0xFFE3F3E9),
    Color(0xFF40885A),
  );

  const ExpenseCategory(
    this.label,
    this.icon,
    this.backgroundColor,
    this.color,
  );

  final String label;
  final IconData icon;
  final Color backgroundColor;
  final Color color;
}

class ExpenseHomePage extends StatefulWidget {
  const ExpenseHomePage({super.key});

  @override
  State<ExpenseHomePage> createState() => _ExpenseHomePageState();
}

class _ExpenseHomePageState extends State<ExpenseHomePage> {
  static const _storageKey = 'flipcash_expenses';

  final List<Expense> _expenses = [];
  Future<void> _saveQueue = Future<void>.value();
  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadExpenses();
  }

  double get _totalSpent =>
      _expenses.fold(0, (total, expense) => total + expense.amount);

  Future<void> _loadExpenses() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final preferences = await SharedPreferences.getInstance();
      final storedExpenses = preferences.getString(_storageKey);
      final expenses = storedExpenses == null
          ? <Expense>[]
          : (jsonDecode(storedExpenses) as List<dynamic>)
                .map((entry) => Expense.fromJson(entry as Map<String, dynamic>))
                .toList();

      if (!mounted) return;
      setState(() {
        _expenses
          ..clear()
          ..addAll(expenses);
        _isLoading = false;
      });
    } catch (error) {
      debugPrint('Failed to load FlipCash expenses: $error');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = 'Could not load saved expenses. Tap to try again.';
      });
    }
  }

  void _saveExpenses() {
    final snapshot = jsonEncode(
      _expenses.map((expense) => expense.toJson()).toList(),
    );
    _saveQueue = _saveQueue
        .then((_) async {
          final preferences = await SharedPreferences.getInstance();
          final saved = await preferences.setString(_storageKey, snapshot);
          if (!saved) {
            throw StateError('SharedPreferences did not save the expenses.');
          }
        })
        .catchError((Object error) {
          debugPrint('Failed to save FlipCash expenses: $error');
          if (!mounted) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(
                content: Text(
                  'Could not save your expenses. Please try again.',
                ),
                behavior: SnackBarBehavior.floating,
              ),
            );
        });
  }

  void _addExpense(Expense expense) {
    setState(() => _expenses.insert(0, expense));
    _saveExpenses();
  }

  void _deleteExpense(int index) {
    final deletedExpense = _expenses[index];
    setState(() => _expenses.removeAt(index));
    _saveExpenses();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${deletedExpense.title} deleted'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _showAddExpenseSheet() async {
    final expense = await showModalBottomSheet<Expense>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AddExpenseSheet(),
    );

    if (expense != null && mounted) {
      _addExpense(expense);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('FlipCash')),
      resizeToAvoidBottomInset: true,
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF168A5B)),
            )
          : _loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Color(0xFF168A5B),
                      size: 36,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _loadError!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFF526159)),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _loadExpenses,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _TotalCard(total: _totalSpent),
                    const SizedBox(height: 30),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Recent activity',
                            style: TextStyle(
                              color: Color(0xFF173F30),
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0E8DC),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${_expenses.length} ${_expenses.length == 1 ? 'item' : 'items'}',
                            style: const TextStyle(
                              color: Color(0xFF786D5E),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Expanded(
                      child: _expenses.isEmpty
                          ? const _EmptyExpenses()
                          : AnimatedSwitcher(
                              duration: const Duration(milliseconds: 260),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              transitionBuilder: (child, animation) {
                                return FadeTransition(
                                  opacity: animation,
                                  child: SlideTransition(
                                    position: Tween<Offset>(
                                      begin: const Offset(0, 0.025),
                                      end: Offset.zero,
                                    ).animate(animation),
                                    child: child,
                                  ),
                                );
                              },
                              child: ListView.separated(
                                key: ValueKey(_expenses.length),
                                padding: const EdgeInsets.only(bottom: 100),
                                itemCount: _expenses.length,
                                separatorBuilder: (context, index) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final expense = _expenses[index];
                                  return _ExpenseTile(
                                    key: ValueKey(
                                      '${expense.title}-${expense.amount}-${expense.category.name}',
                                    ),
                                    expense: expense,
                                    onLongPress: () => _deleteExpense(index),
                                  );
                                },
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
      floatingActionButton: _isLoading || _loadError != null
          ? null
          : FloatingActionButton(
              onPressed: _showAddExpenseSheet,
              tooltip: 'Add expense',
              backgroundColor: const Color(0xFFE8B950),
              foregroundColor: Colors.white,
              elevation: 8,
              focusElevation: 10,
              hoverElevation: 10,
              child: Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Color(0xFFF3CF73), Color(0xFFD79E2D)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: const Icon(Icons.add, size: 29, color: Colors.white),
              ),
            ),
    );
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({required this.total});

  final double total;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 23, 24, 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Color(0xFF123D2D), Color(0xFF205D40), Color(0xFFAD8137)],
          stops: [0, 0.58, 1],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF174B36).withValues(alpha: 0.2),
            blurRadius: 26,
            offset: const Offset(0, 13),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            const Positioned.fill(child: CustomPaint(painter: _CardPattern())),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet_outlined,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 11),
                    const Text(
                      'TOTAL SPENT',
                      style: TextStyle(
                        color: Color(0xFFE1EADF),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.35,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 25),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: total),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  builder: (context, amount, _) {
                    return FittedBox(
                      alignment: Alignment.centerLeft,
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'GH₵ ${_formatAmount(amount)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.2,
                          height: 1.1,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 7),
                const Text(
                  'Ghana cedis',
                  style: TextStyle(
                    color: Color(0xFFE1EADF),
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CardPattern extends CustomPainter {
  const _CardPattern();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final center = Offset(size.width * 0.98, size.height * 0.46);
    for (var index = 0; index < 5; index++) {
      canvas.drawCircle(center, 30 + index * 19, paint);
    }

    final accent = Paint()
      ..color = const Color(0xFFFFD98A).withValues(alpha: 0.11)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(size.width * 0.77, size.height * 0.08), 3, accent);
    canvas.drawCircle(Offset(size.width * 0.86, size.height * 0.16), 2, accent);
  }

  @override
  bool shouldRepaint(covariant _CardPattern oldDelegate) => false;
}

class _ExpenseTile extends StatelessWidget {
  const _ExpenseTile({
    super.key,
    required this.expense,
    required this.onLongPress,
  });

  final Expense expense;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.96, end: 1),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          alignment: Alignment.center,
          child: child,
        );
      },
      child: GestureDetector(
        onLongPress: onLongPress,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(21),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF644B2D).withValues(alpha: 0.07),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: expense.category.backgroundColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  expense.category.icon,
                  color: expense.category.color,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      expense.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF203C2E),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      expense.category.label,
                      style: const TextStyle(
                        color: Color(0xFF9A8D7D),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'GH₵ ${_formatAmount(expense.amount)}',
                style: const TextStyle(
                  color: Color(0xFF173F30),
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyExpenses extends StatelessWidget {
  const _EmptyExpenses();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: const BoxDecoration(
                color: Color(0xFFF0E8DC),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.receipt_long_outlined,
                color: Color(0xFFB88A3D),
                size: 30,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No expenses yet',
              style: TextStyle(
                color: Color(0xFF203C2E),
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Tap + to add your first expense',
              style: TextStyle(color: Color(0xFF9A8D7D), fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class AddExpenseSheet extends StatefulWidget {
  const AddExpenseSheet({super.key});

  @override
  State<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<AddExpenseSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  ExpenseCategory _selectedCategory = ExpenseCategory.food;

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.parse(_amountController.text.trim());
    Navigator.of(context).pop(
      Expense(
        title: _titleController.text.trim(),
        amount: amount,
        category: _selectedCategory,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          decoration: const BoxDecoration(
            color: Color(0xFFFDFEFD),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD8DED9),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Add an expense',
                  style: TextStyle(
                    color: Color(0xFF17251E),
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _titleController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Expense title',
                    hintText: 'e.g. Lunch',
                    prefixIcon: Icon(Icons.edit_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(14)),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter an expense title';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<ExpenseCategory>(
                  value: _selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    prefixIcon: Icon(Icons.category_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(14)),
                    ),
                  ),
                  items: ExpenseCategory.values
                      .map(
                        (category) => DropdownMenuItem(
                          value: category,
                          child: Row(
                            children: [
                              Icon(category.icon, size: 20),
                              const SizedBox(width: 10),
                              Text(category.label),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (category) {
                    if (category != null) {
                      setState(() => _selectedCategory = category);
                    }
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Amount',
                    hintText: '0.00',
                    prefixText: 'GH₵ ',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(14)),
                    ),
                  ),
                  validator: (value) {
                    final amount = double.tryParse(value?.trim() ?? '');
                    if (amount == null || !amount.isFinite || amount <= 0) {
                      return 'Enter an amount greater than zero';
                    }
                    return null;
                  },
                  onFieldSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF168A5B),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    child: const Text(
                      'Add expense',
                      style: TextStyle(fontWeight: FontWeight.w700),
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

String _formatAmount(double amount) {
  final parts = amount.toStringAsFixed(2).split('.');
  final wholePart = parts.first;
  final formattedWhole = wholePart.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (match) => ',',
  );
  return '$formattedWhole.${parts.last}';
}
