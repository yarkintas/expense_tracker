import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/account_model.dart';
import '../models/category_model.dart';
import '../models/recurring_rule_model.dart';
import '../models/transaction_model.dart';
import '../providers/expense_provider.dart';
import '../theme/app_theme.dart';
import '../utils/amount_input_formatter.dart';
import '../utils/formatters.dart';

class RecurringRuleBottomSheet extends StatefulWidget {
  final RecurringRuleModel? existingRule;

  const RecurringRuleBottomSheet({super.key, this.existingRule});

  @override
  State<RecurringRuleBottomSheet> createState() =>
      _RecurringRuleBottomSheetState();
}

class _RecurringRuleBottomSheetState extends State<RecurringRuleBottomSheet> {
  static const List<String> _weekdayLabels = [
    'Pazartesi',
    'Salı',
    'Çarşamba',
    'Perşembe',
    'Cuma',
    'Cumartesi',
    'Pazar',
  ];

  static const List<String> _monthLabels = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];

  final _formKey = GlobalKey<FormState>();
  final _categoryFieldKey = GlobalKey<FormFieldState<String>>();
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late TransactionType _selectedType;
  late String _selectedCategoryId;
  late String _selectedAccountId;
  late RecurringFrequency _selectedFrequency;
  late int _dayOfMonth;
  late int _weekday;
  late int _monthOfYear;
  late RecurringMode _selectedMode;

  bool get _isEditing => widget.existingRule != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingRule;
    final provider = context.read<ExpenseProvider>();

    _titleController = TextEditingController(text: existing?.title ?? '');
    _amountController = TextEditingController(
      text: existing != null
          ? Formatters.formatEditableAmount(existing.amount)
          : '',
    );
    _noteController = TextEditingController(text: existing?.note ?? '');
    _selectedType = existing?.type ?? TransactionType.expense;
    _selectedFrequency = existing?.frequency ?? RecurringFrequency.monthly;
    _dayOfMonth = existing?.dayOfMonth ?? 1;
    _weekday = existing?.weekday ?? 1;
    _monthOfYear = existing?.monthOfYear ?? 1;
    _selectedMode = existing?.mode ?? RecurringMode.manual;

    final available = provider.categoriesForType(_selectedType);
    if (existing != null && available.any((c) => c.id == existing.categoryId)) {
      _selectedCategoryId = existing.categoryId;
    } else if (available.isNotEmpty) {
      _selectedCategoryId = available.first.id;
    } else {
      _selectedCategoryId = _selectedType == TransactionType.income
          ? fallbackIncomeCategory.id
          : fallbackExpenseCategory.id;
    }

    final accounts = provider.accounts;
    if (existing != null && accounts.any((a) => a.id == existing.accountId)) {
      _selectedAccountId = existing.accountId;
    } else if (accounts.any((a) => a.id == defaultBankAccount.id)) {
      _selectedAccountId = defaultBankAccount.id;
    } else {
      _selectedAccountId = accounts.isNotEmpty
          ? accounts.first.id
          : defaultCashAccount.id;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _selectType(TransactionType type) {
    if (_selectedType == type) return;
    final available = context.read<ExpenseProvider>().categoriesForType(type);
    final nextCat = available.isNotEmpty
        ? available.first.id
        : (type == TransactionType.income
              ? fallbackIncomeCategory.id
              : fallbackExpenseCategory.id);
    setState(() {
      _selectedType = type;
      _selectedCategoryId = nextCat;
    });
    _categoryFieldKey.currentState?.didChange(nextCat);
  }

  void _submit() {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) return;

    final title = _titleController.text.trim();
    final amount = Formatters.parseAmount(_amountController.text)!;
    final rawNote = _noteController.text.trim();
    final note = rawNote.isEmpty ? null : rawNote;

    final provider = context.read<ExpenseProvider>();
    final existing = widget.existingRule;
    if (existing != null) {
      provider.updateRecurringRule(
        existing.copyWith(
          title: title,
          amount: amount,
          categoryId: _selectedCategoryId,
          accountId: _selectedAccountId,
          type: _selectedType,
          frequency: _selectedFrequency,
          dayOfMonth: _dayOfMonth,
          weekday: _weekday,
          monthOfYear: _monthOfYear,
          mode: _selectedMode,
          note: note,
          clearNote: note == null,
        ),
      );
    } else {
      provider.addRecurringRule(
        RecurringRuleModel(
          title: title,
          amount: amount,
          categoryId: _selectedCategoryId,
          accountId: _selectedAccountId,
          type: _selectedType,
          frequency: _selectedFrequency,
          dayOfMonth: _dayOfMonth,
          weekday: _weekday,
          monthOfYear: _monthOfYear,
          mode: _selectedMode,
          note: note,
        ),
      );
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final safeBottom = MediaQuery.of(context).padding.bottom;
    final provider = context.watch<ExpenseProvider>();
    final categories = provider.categoriesForType(_selectedType);
    final accounts = provider.accounts;
    final effectiveCategoryId =
        categories.any((c) => c.id == _selectedCategoryId)
        ? _selectedCategoryId
        : (categories.isNotEmpty ? categories.first.id : null);
    final effectiveAccountId = accounts.any((a) => a.id == _selectedAccountId)
        ? _selectedAccountId
        : (accounts.isNotEmpty ? accounts.first.id : null);

    final maxHeight = MediaQuery.sizeOf(context).height * 0.92;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Container(
        padding: EdgeInsets.only(
          bottom: bottomInset > 0 ? bottomInset : safeBottom,
        ),
        decoration: BoxDecoration(
          color: palette.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _isEditing ? 'Sabit İşlemi Düzenle' : 'Tekrarlayan İşlem',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: palette.textPrimary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    color: palette.textSecondary,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SegmentedButton<TransactionType>(
                        segments: const [
                          ButtonSegment(
                            value: TransactionType.expense,
                            label: Text('Gider'),
                          ),
                          ButtonSegment(
                            value: TransactionType.income,
                            label: Text('Gelir'),
                          ),
                        ],
                        selected: {_selectedType},
                        onSelectionChanged: (selection) =>
                            _selectType(selection.first),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _titleController,
                        decoration: InputDecoration(
                          labelText: 'Başlık (Örn: Kira, Maaş)',
                          prefixIcon: const Icon(Icons.repeat),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: palette.border),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Lütfen bir başlık girin';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: const [
                          TurkishAmountInputFormatter(allowExpressions: false),
                        ],
                        decoration: InputDecoration(
                          labelText: 'Tutar (₺)',
                          prefixIcon: const Icon(Icons.currency_lira),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: palette.border),
                          ),
                        ),
                        validator: (value) {
                          if (value == null ||
                              Formatters.parseAmount(value) == null) {
                            return 'Geçerli bir tutar girin';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        key: _categoryFieldKey,
                        initialValue: effectiveCategoryId,
                        decoration: InputDecoration(
                          labelText: 'Kategori',
                          prefixIcon: const Icon(Icons.category_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: palette.border),
                          ),
                        ),
                        items: categories
                            .map(
                              (cat) => DropdownMenuItem<String>(
                                value: cat.id,
                                child: Row(
                                  children: [
                                    Icon(cat.icon, color: cat.color, size: 18),
                                    const SizedBox(width: 10),
                                    Text(cat.name),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedCategoryId = value);
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        initialValue: effectiveAccountId,
                        decoration: InputDecoration(
                          labelText: 'Hesap',
                          prefixIcon: const Icon(
                            Icons.account_balance_wallet_outlined,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: palette.border),
                          ),
                        ),
                        items: accounts
                            .map(
                              (acc) => DropdownMenuItem<String>(
                                value: acc.id,
                                child: Row(
                                  children: [
                                    Icon(acc.icon, color: acc.color, size: 18),
                                    const SizedBox(width: 10),
                                    Text(acc.name),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedAccountId = value);
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      SegmentedButton<RecurringFrequency>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: RecurringFrequency.weekly,
                            label: Text('Haftalık'),
                          ),
                          ButtonSegment(
                            value: RecurringFrequency.monthly,
                            label: Text('Aylık'),
                          ),
                          ButtonSegment(
                            value: RecurringFrequency.yearly,
                            label: Text('Yıllık'),
                          ),
                        ],
                        selected: {_selectedFrequency},
                        onSelectionChanged: (selection) {
                          setState(() => _selectedFrequency = selection.first);
                        },
                      ),
                      const SizedBox(height: 16),
                      if (_selectedFrequency == RecurringFrequency.weekly)
                        DropdownButtonFormField<int>(
                          initialValue: _weekday,
                          decoration: InputDecoration(
                            labelText: 'Haftanın Günü',
                            prefixIcon: const Icon(
                              Icons.calendar_view_week_outlined,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(color: palette.border),
                            ),
                          ),
                          items: List.generate(
                            7,
                            (index) => DropdownMenuItem<int>(
                              value: index + 1,
                              child: Text('Her ${_weekdayLabels[index]}'),
                            ),
                          ),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _weekday = value);
                            }
                          },
                        )
                      else if (_selectedFrequency == RecurringFrequency.monthly)
                        DropdownButtonFormField<int>(
                          initialValue: _dayOfMonth,
                          decoration: InputDecoration(
                            labelText: 'Ayın Günü',
                            prefixIcon: const Icon(
                              Icons.calendar_month_outlined,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(color: palette.border),
                            ),
                          ),
                          items: List.generate(
                            31,
                            (index) => DropdownMenuItem<int>(
                              value: index + 1,
                              child: Text('Her ayın ${index + 1}. günü'),
                            ),
                          ),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _dayOfMonth = value);
                            }
                          },
                        )
                      else
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                initialValue: _dayOfMonth,
                                decoration: InputDecoration(
                                  labelText: 'Gün',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: BorderSide(
                                      color: palette.border,
                                    ),
                                  ),
                                ),
                                items: List.generate(
                                  31,
                                  (index) => DropdownMenuItem<int>(
                                    value: index + 1,
                                    child: Text('${index + 1}'),
                                  ),
                                ),
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() => _dayOfMonth = value);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: DropdownButtonFormField<int>(
                                initialValue: _monthOfYear,
                                decoration: InputDecoration(
                                  labelText: 'Ay',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: BorderSide(
                                      color: palette.border,
                                    ),
                                  ),
                                ),
                                items: List.generate(
                                  12,
                                  (index) => DropdownMenuItem<int>(
                                    value: index + 1,
                                    child: Text(_monthLabels[index]),
                                  ),
                                ),
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() => _monthOfYear = value);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: 16),
                      SegmentedButton<RecurringMode>(
                        segments: const [
                          ButtonSegment(
                            value: RecurringMode.manual,
                            label: Text('Onayımla Ekle'),
                          ),
                          ButtonSegment(
                            value: RecurringMode.auto,
                            label: Text('Otomatik Ekle'),
                          ),
                        ],
                        selected: {_selectedMode},
                        onSelectionChanged: (selection) {
                          setState(() => _selectedMode = selection.first);
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _noteController,
                        maxLines: 2,
                        maxLength: 140,
                        decoration: InputDecoration(
                          labelText: 'Not (İsteğe bağlı)',
                          prefixIcon: const Icon(Icons.notes_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: palette.border),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
              child: FilledButton(
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  _isEditing ? 'Güncelle' : 'Kaydet',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
