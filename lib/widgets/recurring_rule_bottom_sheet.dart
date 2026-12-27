import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/category_model.dart';
import '../models/recurring_rule_model.dart';
import '../models/transaction_model.dart';
import '../providers/expense_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class RecurringRuleBottomSheet extends StatefulWidget {
  final RecurringRuleModel? existingRule;

  const RecurringRuleBottomSheet({
    super.key,
    this.existingRule,
  });

  @override
  State<RecurringRuleBottomSheet> createState() =>
      _RecurringRuleBottomSheetState();
}

class _RecurringRuleBottomSheetState extends State<RecurringRuleBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _categoryFieldKey = GlobalKey<FormFieldState<String>>();
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late TransactionType _selectedType;
  late String _selectedCategoryId;
  late int _dayOfMonth;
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
    _dayOfMonth = existing?.dayOfMonth ?? 1;
    _selectedMode = existing?.mode ?? RecurringMode.manual;

    final available = provider.categoriesForType(_selectedType);
    if (existing != null &&
        available.any((c) => c.id == existing.categoryId)) {
      _selectedCategoryId = existing.categoryId;
    } else if (available.isNotEmpty) {
      _selectedCategoryId = available.first.id;
    } else {
      _selectedCategoryId = _selectedType == TransactionType.income
          ? fallbackIncomeCategory.id
          : fallbackExpenseCategory.id;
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
          type: _selectedType,
          dayOfMonth: _dayOfMonth,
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
          type: _selectedType,
          dayOfMonth: _dayOfMonth,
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
    final categories =
        context.watch<ExpenseProvider>().categoriesForType(_selectedType);
    final effectiveCategoryId =
        categories.any((c) => c.id == _selectedCategoryId)
            ? _selectedCategoryId
            : (categories.isNotEmpty ? categories.first.id : null);

    return Container(
      padding: EdgeInsets.only(
        bottom: bottomInset > 0 ? bottomInset + 24 : safeBottom + 24,
        left: 24,
        right: 24,
        top: 16,
      ),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
              const SizedBox(height: 20),
              Row(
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
              const SizedBox(height: 16),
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
                onSelectionChanged: (selection) => _selectType(selection.first),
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
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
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
                  if (value == null || Formatters.parseAmount(value) == null) {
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
              DropdownButtonFormField<int>(
                initialValue: _dayOfMonth,
                decoration: InputDecoration(
                  labelText: 'Ayın Günü',
                  prefixIcon: const Icon(Icons.calendar_month_outlined),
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
              const SizedBox(height: 20),
              FilledButton(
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
            ],
          ),
        ),
      ),
    );
  }
}
