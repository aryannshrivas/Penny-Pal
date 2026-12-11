// ================= PENNY PAL - EXPENSE TRACKER =================
// Features: expense tracking, highest-expense-first sorting,
// category-wise totals, live currency conversion, and light/dark themes.

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MyApp());
}

// ---------- Original light-theme colours ----------
const Color ink = Color(0xFF22223B);
const Color paper = Color(0xFFFDF6EC);
const Color accent = Color(0xFFFFD6A5);
const Color pop = Color(0xFFFF7A90);

// ---------- Dark-theme colours ----------
const Color darkBackground = Color(0xFF171923);
const Color darkSurface = Color(0xFF282C3A);
const Color darkText = Color(0xFFF4F1EA);
const Color darkBorder = Color(0xFFE8E1D5);
const Color darkAccent = Color(0xFFF4B860);
const Color darkPop = Color(0xFFFF8295);

BoxDecoration brutalBox(
  Color fill, {
  required Color borderColor,
  required Color shadowColor,
}) {
  return BoxDecoration(
    color: fill,
    border: Border.all(color: borderColor, width: 2.5),
    boxShadow: [
      BoxShadow(color: shadowColor, offset: const Offset(5, 5)),
    ],
  );
}

InputDecoration inputStyle(
  String label, {
  required Color textColor,
  required Color borderColor,
  required Color fieldColor,
}) {
  final side = BorderSide(color: borderColor, width: 2);
  return InputDecoration(
    labelText: label,
    labelStyle: TextStyle(
      fontWeight: FontWeight.w700,
      letterSpacing: 1,
      color: textColor,
    ),
    filled: true,
    fillColor: fieldColor,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: side,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: side,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(color: borderColor, width: 3.5),
    ),
  );
}

// ---------- STAGE 1: App shell + data model ----------
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: paper,
        colorScheme: const ColorScheme.light(
          primary: ink,
          surface: paper,
          onSurface: ink,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: darkBackground,
        colorScheme: const ColorScheme.dark(
          primary: darkText,
          surface: darkSurface,
          onSurface: darkText,
        ),
      ),
      // The app controls its theme internally with the switch in the AppBar.
      themeMode: ThemeMode.light,
      home: const ExpensePage(),
    );
  }
}

class Expense {
  final String name;
  final double amount;
  final String category;

  Expense(this.name, this.amount, this.category);
}

class ExpensePage extends StatefulWidget {
  const ExpensePage({super.key});

  @override
  State<ExpensePage> createState() => _ExpensePageState();
}

class _ExpensePageState extends State<ExpensePage> {
  // ---------- Theme state and colour choices ----------
  bool isDarkMode = false;

  Color get pageColor => isDarkMode ? darkBackground : paper;
  Color get textColor => isDarkMode ? darkText : ink;
  Color get borderColor => isDarkMode ? darkBorder : ink;
  Color get surfaceColor => isDarkMode ? darkSurface : Colors.white;
  Color get totalCardColor => isDarkMode ? darkAccent : accent;
  Color get shadowColor => isDarkMode ? darkPop : pop;
  Color get mutedTextColor => isDarkMode
      ? const Color(0xFFB8BBC8)
      : Colors.black54;

  // ---------- Expense data ----------
  final List<Expense> expenses = [];
  final TextEditingController nameController = TextEditingController();
  final TextEditingController amountController = TextEditingController();

  final Map<String, Color> categories = {
    'Food': const Color(0xFFFFADAD),
    'Travel': const Color(0xFF9BF6FF),
    'Stationery': const Color(0xFFCAFFBF),
    'Fun': const Color(0xFFBDB2FF),
  };
  String selectedCategory = 'Food';

  // ---------- Currency API state ----------
  final List<String> currencies = ['USD', 'EUR', 'AED', 'AUD'];
  String selectedCurrency = 'USD';
  Map<String, double> rates = {};
  bool loadingRate = false;
  String rateError = '';

  @override
  void initState() {
    super.initState();
    fetchRate();
  }

  @override
  void dispose() {
    nameController.dispose();
    amountController.dispose();
    super.dispose();
  }

  // ---------- STAGE 2: Talking to the internet ----------
  Future<void> fetchRate() async {
    setState(() {
      loadingRate = true;
      rateError = '';
    });

    try {
      final url = Uri.parse('https://open.er-api.com/v6/latest/INR');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final all = data['rates'];

        if (!mounted) return;
        setState(() {
          for (var code in currencies) {
            rates[code] = (all[code] as num).toDouble();
          }
        });
      } else {
        if (!mounted) return;
        setState(() {
          rateError = 'Server error';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        rateError = 'No internet';
      });
    } finally {
      if (mounted) {
        setState(() {
          loadingRate = false;
        });
      }
    }
  }

  // ---------- STAGE 3: Expense calculations ----------
  double getTotal() {
    double sum = 0;
    for (var e in expenses) {
      sum += e.amount;
    }
    return sum;
  }

  double getCategoryTotal(String category) {
    double sum = 0;
    for (var e in expenses) {
      if (e.category == category) {
        sum += e.amount;
      }
    }
    return sum;
  }

  void addExpense() {
    final name = nameController.text.trim();
    final amount = double.tryParse(amountController.text.trim());
    if (name.isEmpty || amount == null || amount <= 0) return;

    setState(() {
      expenses.add(Expense(name, amount, selectedCategory));
      // Highest expense appears first.
      expenses.sort((a, b) => b.amount.compareTo(a.amount));
    });

    nameController.clear();
    amountController.clear();
  }

  void deleteExpense(int index) {
    setState(() {
      expenses.removeAt(index);
    });
  }

  void toggleTheme() {
    setState(() {
      isDarkMode = !isDarkMode;
    });
  }

  // ---------- STAGE 4: UI ----------
  @override
  Widget build(BuildContext context) {
    return Theme(
      data: isDarkMode
          ? ThemeData(
              useMaterial3: true,
              brightness: Brightness.dark,
              scaffoldBackgroundColor: darkBackground,
              colorScheme: const ColorScheme.dark(
                primary: darkText,
                surface: darkSurface,
                onSurface: darkText,
              ),
            )
          : ThemeData(
              useMaterial3: true,
              brightness: Brightness.light,
              scaffoldBackgroundColor: paper,
              colorScheme: const ColorScheme.light(
                primary: ink,
                surface: paper,
                onSurface: ink,
              ),
            ),
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: pageColor,
          foregroundColor: textColor,
          surfaceTintColor: Colors.transparent,
          shape: Border(
            bottom: BorderSide(color: borderColor, width: 2.5),
          ),
          title: Text(
            'Penny Pal',
            style: TextStyle(
              color: textColor,
              fontSize: 26,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          actions: [
            IconButton(
              tooltip: isDarkMode ? 'Switch to light mode' : 'Switch to dark mode',
              onPressed: toggleTheme,
              icon: Icon(
                isDarkMode ? Icons.light_mode : Icons.dark_mode,
                color: textColor,
              ),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ---------- TOTAL SPENT CARD ----------
              Container(
                padding: const EdgeInsets.all(20),
                decoration: brutalBox(
                  totalCardColor,
                  borderColor: borderColor,
                  shadowColor: shadowColor,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOTAL SPENT',
                      style: TextStyle(
                        color: ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₹${getTotal().toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: ink,
                        fontSize: 44,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: loadingRate
                              ? const Text(
                                  'Fetching rate...',
                                  style: TextStyle(
                                    color: ink,
                                    fontWeight: FontWeight.w700,
                                  ),
                                )
                              : Text(
                                  rateError.isNotEmpty
                                      ? rateError
                                      : '≈ ${(getTotal() * (rates[selectedCurrency] ?? 0)).toStringAsFixed(2)} $selectedCurrency',
                                  style: const TextStyle(
                                    color: ink,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                        GestureDetector(
                          onTap: fetchRate,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              border: Border.all(color: ink, width: 2),
                            ),
                            child: const Icon(Icons.refresh, color: ink),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ---------- CURRENCY SELECTOR ----------
              Text(
                'SHOW TOTAL IN',
                style: TextStyle(
                  color: textColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: currencies.map((code) {
                  final selected = selectedCurrency == code;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        selectedCurrency = code;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? textColor : surfaceColor,
                        border: Border.all(color: borderColor, width: 2),
                      ),
                      child: Text(
                        code,
                        style: TextStyle(
                          color: selected ? pageColor : textColor,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 4),
              Text(
                'Rates by exchangerate-api.com',
                style: TextStyle(fontSize: 11, color: mutedTextColor),
              ),
              const SizedBox(height: 20),

              // ---------- CATEGORY-WISE EXPENSE SUMMARY ----------
              Text(
                'CATEGORY TOTALS',
                style: TextStyle(
                  color: textColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: categories.keys.map((category) {
                  return Container(
                    width: 145,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: categories[category],
                      border: Border.all(color: borderColor, width: 2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category.toUpperCase(),
                          style: const TextStyle(
                            color: ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '₹${getCategoryTotal(category).toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: ink,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // ---------- CATEGORY SELECTOR ----------
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: categories.keys.map((category) {
                  final selected = selectedCategory == category;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        selectedCategory = category;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? categories[category]
                            : surfaceColor,
                        border: Border.all(color: borderColor, width: 2),
                      ),
                      child: Text(
                        category.toUpperCase(),
                        style: const TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // ---------- EXPENSE INPUT FIELDS ----------
              TextField(
                controller: nameController,
                style: TextStyle(color: textColor),
                decoration: inputStyle(
                  'WHAT DID YOU BUY?',
                  textColor: textColor,
                  borderColor: borderColor,
                  fieldColor: surfaceColor,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: TextStyle(color: textColor),
                decoration: inputStyle(
                  'AMOUNT (₹)',
                  textColor: textColor,
                  borderColor: borderColor,
                  fieldColor: surfaceColor,
                ),
              ),
              const SizedBox(height: 16),

              // ---------- ADD EXPENSE BUTTON ----------
              GestureDetector(
                onTap: addExpense,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: brutalBox(
                    textColor,
                    borderColor: borderColor,
                    shadowColor: shadowColor,
                  ),
                  child: Center(
                    child: Text(
                      'ADD EXPENSE  →',
                      style: TextStyle(
                        color: pageColor,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // ---------- EXPENSE LIST ----------
              expenses.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Text(
                          'NOTHING SPENT YET.',
                          style: TextStyle(
                            color: mutedTextColor,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: expenses.length,
                      itemBuilder: (context, index) {
                        final expense = expenses[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: surfaceColor,
                            border: Border.all(color: borderColor, width: 2),
                          ),
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Container(
                                  width: 10,
                                  color: categories[expense.category],
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          expense.name,
                                          style: TextStyle(
                                            color: textColor,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        Text(
                                          expense.category.toUpperCase(),
                                          style: TextStyle(
                                            color: mutedTextColor,
                                            fontSize: 11,
                                            letterSpacing: 1.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Center(
                                  child: Text(
                                    '₹${expense.amount.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      color: textColor,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => deleteExpense(index),
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Center(
                                      child: Icon(
                                        Icons.close,
                                        color: textColor,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
