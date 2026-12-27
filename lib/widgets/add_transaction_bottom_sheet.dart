import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../providers/expense_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class AddTransactionBottomSheet extends StatefulWidget {
  final TransactionModel? existingTransaction;

  const AddTransactionBottomSheet({
    super.key,
    this.existingTransaction,
  });

  @override
  State<AddTransactionBottomSheet> createState() =>
      _AddTransactionBottomSheetState();
}

class _AddTransactionBottomSheetState extends State<AddTransactionBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _categoryFieldKey = GlobalKey<FormFieldState<String>>();
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late TransactionType _selectedType;
  String? _selectedCategoryId;
  late DateTime _selectedDate;

  bool get _isEditing => widget.existingTransaction != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTransaction;
    final provider = context.read<ExpenseProvider>();

    _titleController = TextEditingController(text: existing?.title ?? '');
    _amountController = TextEditingController(
      text: existing != null
          ? Formatters.formatEditableAmount(existing.amount)
          : '',
    );
    _noteController = TextEditingController(text: existing?.note ?? '');
    _selectedType = existing?.type ?? TransactionType.expense;
    _selectedDate = existing?.date ?? DateTime.now();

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
    final nextCategoryId = available.isNotEmpty
        ? available.first.id
        : (type == TransactionType.income
            ? fallbackIncomeCategory.id
            : fallbackExpenseCategory.id);
    setState(() {
      _selectedType = type;
      _selectedCategoryId = nextCategoryId;
    });
    _categoryFieldKey.currentState?.didChange(nextCategoryId);
  }

  Future<void> _presentDatePicker() async {
    final now = DateTime.now();
    final lastDate = _selectedDate.isAfter(now) ? _selectedDate : now;
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: lastDate,
    );
    if (pickedDate != null && mounted) {
      setState(() => _selectedDate = pickedDate);
    }
  }

  void _submitData() {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) return;

    final title = _titleController.text.trim();
    final amount = Formatters.parseAmount(_amountController.text)!;
    final rawNote = _noteController.text.trim();
    final note = rawNote.isEmpty ? null : rawNote;
    final categoryId = _selectedCategoryId ??
        (_selectedType == TransactionType.income
            ? fallbackIncomeCategory.id
            : fallbackExpenseCategory.id);

    final provider = context.read<ExpenseProvider>();
    final existing = widget.existingTransaction;
    if (existing != null) {
      provider.updateTransaction(
        existing.copyWith(
          title: title,
          amount: amount,
          categoryId: categoryId,
          date: _selectedDate,
          type: _selectedType,
          note: note,
          clearNote: note == null,
        ),
      );
    } else {
      provider.addTransaction(
        TransactionModel(
          title: title,
          amount: amount,
          categoryId: categoryId,
          date: _selectedDate,
          type: _selectedType,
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
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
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
                    _isEditing ? 'İşlemi Düzenle' : 'Yeni İşlem Ekle',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: palette.textPrimary,
                    ),
                  ),
                  IconButton(
                    color: palette.textSecondary,
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _TypeButton(
                      title: 'Gider',
                      isSelected: _selectedType == TransactionType.expense,
                      color: palette.expense,
                      icon: Icons.arrow_upward,
                      onTap: () => _selectType(TransactionType.expense),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _TypeButton(
                      title: 'Gelir',
                      isSelected: _selectedType == TransactionType.income,
                      color: palette.income,
                      icon: Icons.arrow_downward,
                      onTap: () => _selectType(TransactionType.income),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _titleController,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'İşlem Başlığı (Örn: Market)',
                  prefixIcon: const Icon(Icons.edit_outlined),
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
                textInputAction: TextInputAction.next,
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
                items: categories.map((category) {
                  return DropdownMenuItem<String>(
                    value: category.id,
                    child: Row(
                      children: [
                        Icon(category.icon, color: category.color, size: 20),
                        const SizedBox(width: 12),
                        Text(category.name),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() => _selectedCategoryId = value);
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Lütfen bir kategori seçin';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: _presentDatePicker,
                borderRadius: BorderRadius.circular(16),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Tarih',
                    prefixIcon: const Icon(Icons.calendar_today_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: palette.border),
                    ),
                  ),
                  child: Text(
                    Formatters.date(_selectedDate),
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _noteController,
                maxLines: 2,
                maxLength: 140,
                textInputAction: TextInputAction.done,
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
                onPressed: _submitData,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  _isEditing ? 'Güncelle' : 'İşlemi Kaydet',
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

class _TypeButton extends StatelessWidget {
  final String title;
  final bool isSelected;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  const _TypeButton({
    required this.title,
    required this.isSelected,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : palette.border,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected ? color : palette.textMuted,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? color : palette.textMuted,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
