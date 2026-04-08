import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/transaction_model.dart';
import '../providers/expense_provider.dart';
import 'package:intl/intl.dart';
import 'shake_widget.dart';
import '../utils/translations.dart';

class AddTransactionBottomSheet extends StatefulWidget {
  const AddTransactionBottomSheet({super.key});

  @override
  State<AddTransactionBottomSheet> createState() => _AddTransactionBottomSheetState();
}

class _AddTransactionBottomSheetState extends State<AddTransactionBottomSheet> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  TransactionType _selectedType = TransactionType.expense;
  String? _selectedCategoryId;
  String? _selectedCurrency;
  DateTime _selectedDate = DateTime.now();

  bool _titleError = false;
  bool _amountError = false;
  bool _categoryError = false;

  final _titleShakeKey = GlobalKey<ShakeWidgetState>();
  final _amountShakeKey = GlobalKey<ShakeWidgetState>();
  final _categoryShakeKey = GlobalKey<ShakeWidgetState>();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_selectedCurrency == null) {
      _selectedCurrency = context.read<ExpenseProvider>().globalCurrency;
    }
  }

  IconData _getCurrencyIcon(String? currencyCode) {
    switch (currencyCode) {
      case 'TRY': return Icons.currency_lira;
      case 'EUR': return Icons.euro;
      case 'GBP': return Icons.currency_pound;
      case 'USD':
      default:
        return Icons.attach_money;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _submitData() {
    final title = _titleController.text.trim();
    final amountText = _amountController.text.replaceAll(',', '.');
    final amount = double.tryParse(amountText);

    setState(() {
      _titleError = title.isEmpty;
      _amountError = amount == null || amount <= 0;
      _categoryError = _selectedCategoryId == null;
    });

    if (_titleError) _titleShakeKey.currentState?.shake();
    if (_amountError) _amountShakeKey.currentState?.shake();
    if (_categoryError) _categoryShakeKey.currentState?.shake();

    if (_titleError || _amountError || _categoryError) {
      Future.delayed(const Duration(milliseconds: 700), () {
        if (mounted) {
          setState(() {
            _titleError = false;
            _amountError = false;
            _categoryError = false;
          });
        }
      });
      return; // Hata var, işlemi durdur
    }

    final newTx = TransactionModel(
      title: title,
      amount: amount!,
      categoryId: _selectedCategoryId!,
      currency: _selectedCurrency ?? 'TRY',
      date: _selectedDate,
      type: _selectedType,
    );

    context.read<ExpenseProvider>().addTransaction(newTx);
    Navigator.of(context).pop();
  }

  void _presentDatePicker() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (pickedDate != null) {
      setState(() {
        _selectedDate = pickedDate;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final provider = context.watch<ExpenseProvider>();
    final categories = provider.categories;
    final lang = provider.language;

    return Container(
      padding: EdgeInsets.only(
        bottom: bottomInset > 0 ? bottomInset + 24 : MediaQuery.of(context).padding.bottom + 24,
        left: 24,
        right: 24,
        top: 24,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, -5),
          )
        ],
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          // Drag Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                Translations.t(lang, 'add_transaction'),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildTypeButton(
                  title: Translations.t(lang, 'expense'),
                  type: TransactionType.expense,
                  color: Colors.red,
                  icon: Icons.unfold_less,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTypeButton(
                  title: Translations.t(lang, 'income'),
                  type: TransactionType.income,
                  color: Colors.green,
                  icon: Icons.unfold_more,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          ShakeWidget(
            key: _titleShakeKey,
            child: TweenAnimationBuilder<Color?>(
              duration: _titleError ? Duration.zero : const Duration(milliseconds: 1000),
              tween: ColorTween(end: _titleError ? Colors.red : Colors.grey.shade600),
              builder: (context, color, child) {
                return TextField(
                  controller: _titleController,
                  onChanged: (_) {
                    if (_titleError) setState(() => _titleError = false);
                  },
                  decoration: InputDecoration(
                    labelText: Translations.t(lang, 'title_hint'),
                    labelStyle: TextStyle(color: color),
                    prefixIcon: Icon(Icons.edit, color: color),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: color ?? Colors.grey.shade400, width: _titleError ? 2 : 1),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: _titleError ? Colors.red : Theme.of(context).primaryColor, width: 2),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: ShakeWidget(
                  key: _amountShakeKey,
                  child: TweenAnimationBuilder<Color?>(
                    duration: _amountError ? Duration.zero : const Duration(milliseconds: 1000),
                    tween: ColorTween(end: _amountError ? Colors.red : Colors.grey.shade600),
                    builder: (context, color, child) {
                      return TextField(
                        controller: _amountController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (_) {
                          if (_amountError) setState(() => _amountError = false);
                        },
                        decoration: InputDecoration(
                          labelText: Translations.t(lang, 'amount_hint'),
                          labelStyle: TextStyle(color: color),
                          prefixIcon: Icon(_getCurrencyIcon(_selectedCurrency), color: color),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: color ?? Colors.grey.shade400, width: _amountError ? 2 : 1),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: _amountError ? Colors.red : Theme.of(context).primaryColor, width: 2),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 1,
                child: DropdownButtonFormField<String>(
                  value: _selectedCurrency,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  items: ['TRY', 'USD', 'EUR', 'GBP'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedCurrency = val);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ShakeWidget(
            key: _categoryShakeKey,
            child: TweenAnimationBuilder<Color?>(
              duration: _categoryError ? Duration.zero : const Duration(milliseconds: 1000),
              tween: ColorTween(end: _categoryError ? Colors.red : Colors.grey.shade600),
              builder: (context, color, child) {
                return DropdownButtonFormField<String>(
                  decoration: InputDecoration(
                    labelText: Translations.t(lang, 'category_hint'),
                    labelStyle: TextStyle(color: color),
                    prefixIcon: Icon(Icons.category, color: color),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: color ?? Colors.grey.shade400, width: _categoryError ? 2 : 1),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: _categoryError ? Colors.red : Theme.of(context).primaryColor, width: 2),
                    ),
                  ),
                  value: _selectedCategoryId,
                  items: categories.map((cat) {
                    return DropdownMenuItem(
                      value: cat.id,
                      child: Row(
                        children: [
                          Icon(cat.icon, color: cat.color, size: 20),
                          const SizedBox(width: 12),
                          Text(Translations.t(lang, cat.name)),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() {
                      _selectedCategoryId = val;
                      if (_categoryError) _categoryError = false;
                    });
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: _presentDatePicker,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade400),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today, color: Colors.grey),
                  const SizedBox(width: 12),
                  Text(
                    DateFormat('dd MMM yyyy', lang).format(_selectedDate),
                    style: const TextStyle(fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: _submitData,
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
            child: Text(
              Translations.t(lang, 'save_btn'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildTypeButton({required String title, required TransactionType type, required Color color, required IconData icon}) {
    final isSelected = _selectedType == type;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedType = type;
        });
        // Gelir seçilince otomatik Maaş/Gelir kategorisini seç, gider seçilince ilk kategoriyi
        if (type == TransactionType.income) {
           _selectedCategoryId = '6'; // default categories id for Income
        } else {
           _selectedCategoryId = '1';
        }
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : Theme.of(context).dividerColor,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: isSelected ? color : Colors.grey, size: 20),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? color : Colors.grey,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
