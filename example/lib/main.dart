import 'package:flutter/material.dart';

void main() => runApp(const PocketApp());

enum Category {
  food('Food', Icons.restaurant_rounded, Color(0xFFE76F3C)),
  transport('Transport', Icons.directions_bus_rounded, Color(0xFF2F7DE1)),
  home('Home', Icons.home_rounded, Color(0xFF8A63D2)),
  fun('Fun', Icons.movie_rounded, Color(0xFFD9487D));

  const Category(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;
}

typedef Expense = ({String name, double amount, Category category});

class PocketApp extends StatelessWidget {
  const PocketApp({super.key});

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness brightness) => ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3A5A9B), brightness: brightness).copyWith(
        surface: brightness == Brightness.light ? const Color(0xFFFFFFFF) : null,
        surfaceContainer: brightness == Brightness.light ? const Color(0xFFF2F4F8) : null,
      ),
    );
    return MaterialApp(
      title: 'Pocket',
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const budget = 60.0;
  static const pastDays = [38.0, 52.0, 24.0, 47.0, 31.0, 58.0];

  final expenses = <Expense>[
    (name: 'Coffee and croissant', amount: 6.5, category: Category.food),
    (name: 'Metro card', amount: 10, category: Category.transport),
  ];

  static const earlier = <Expense>[
    (name: 'Cinema tickets', amount: 24, category: Category.fun),
    (name: 'Groceries', amount: 31.2, category: Category.food),
    (name: 'Light bulbs', amount: 8.9, category: Category.home),
    (name: 'Bus to the airport', amount: 4.5, category: Category.transport),
    (name: 'Lunch with Aziza', amount: 17.4, category: Category.food),
    (name: 'Board game', amount: 29, category: Category.fun),
  ];

  double get spent => expenses.fold(0, (sum, expense) => sum + expense.amount);

  Future<void> add() async {
    final expense = await showModalBottomSheet<Expense>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const AddSheet(),
    );
    if (expense != null) setState(() => expenses.insert(0, expense));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    Widget heading(String label) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 6),
      child: Text(label, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
    );
    return Scaffold(
      backgroundColor: colors.surface,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: add,
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add expense'),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(top: 12, bottom: 120),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text('Left today', style: text.titleMedium?.copyWith(color: colors.onSurfaceVariant)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: TweenAnimationBuilder(
                tween: Tween(end: budget - spent),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (_, value, _) => Text(
                  '\$${value.toStringAsFixed(2)}',
                  style: text.displayLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -2),
                ),
              ),
            ),
            WeekChart(days: [...pastDays, spent], budget: budget),
            heading('Today'),
            AnimatedSize(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: Column(children: [for (final expense in expenses) ExpenseTile(expense)]),
            ),
            heading('Earlier this week'),
            for (final expense in earlier) ExpenseTile(expense),
          ],
        ),
      ),
    );
  }
}

class WeekChart extends StatelessWidget {
  const WeekChart({super.key, required this.days, required this.budget});

  final List<double> days;
  final double budget;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    const labels = ['Wed', 'Thu', 'Fri', 'Sat', 'Sun', 'Mon', 'Today'];
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 14),
      height: 190,
      decoration: BoxDecoration(color: colors.surfaceContainer, borderRadius: BorderRadius.circular(24)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (index, day) in days.indexed)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    width: 26,
                    height: 122 * day / budget,
                    decoration: BoxDecoration(
                      color: index == days.length - 1
                          ? colors.primary
                          : colors.primary.withValues(alpha: 0.24),
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    labels[index],
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.onSurfaceVariant,
                      fontWeight: index == days.length - 1 ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class ExpenseTile extends StatelessWidget {
  const ExpenseTile(this.expense, {super.key});

  final Expense expense;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 2),
    leading: CircleAvatar(
      radius: 22,
      backgroundColor: expense.category.color.withValues(alpha: 0.15),
      child: Icon(expense.category.icon, color: expense.category.color, size: 22),
    ),
    title: Text(expense.name, style: const TextStyle(fontWeight: FontWeight.w500)),
    subtitle: Text(expense.category.label),
    trailing: Text(
      '\$${expense.amount.toStringAsFixed(2)}',
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    ),
  );
}

class AddSheet extends StatefulWidget {
  const AddSheet({super.key});

  @override
  State<AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<AddSheet> {
  final name = TextEditingController();
  final amount = TextEditingController();
  Category category = Category.food;

  @override
  void dispose() {
    name.dispose();
    amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      24,
      0,
      24,
      24 + MediaQuery.viewInsetsOf(context).bottom + MediaQuery.paddingOf(context).bottom,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: name,
          decoration: const InputDecoration(labelText: 'What was it?', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Amount',
            prefixText: '\$ ',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          children: [
            for (final value in Category.values)
              ChoiceChip(
                label: Text(value.label),
                selected: value == category,
                showCheckmark: false,
                onSelected: (_) => setState(() => category = value),
              ),
          ],
        ),
        const SizedBox(height: 18),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
          onPressed: () {
            final value = double.tryParse(amount.text);
            if (value == null || name.text.isEmpty) return;
            Navigator.pop(context, (name: name.text, amount: value, category: category));
          },
          child: const Text('Save', style: TextStyle(fontSize: 17)),
        ),
      ],
    ),
  );
}
