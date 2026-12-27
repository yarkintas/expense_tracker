import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/budget_model.dart';
import '../models/transaction_model.dart';
import '../providers/expense_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class BudgetBottomSheet extends StatefulWidget {
  final BudgetModel? existingBudget;
  final bool forceOverall;

  const BudgetBottomSheet({
    super.key,
    this.existingBudget,
    this.forceOverall = false,
  });

  @override
  State<BudgetBottomSheet> createState() => _BudgetBottomSheetState();
}

class _BudgetBottomSheetState extends State<BudgetBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _limitController;
  String? _selectedCategoryId;

  bool get _isEditing => widget.existingBudget != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingBudget;
    _limitController = TextEditingController(
      text: existing != null
          ? Formatters.formatEditableAmount(existing.monthlyLimit)
          : '',
    );
    if (existing != null) {
      _selectedCategoryId = existing.categoryId;
    } else if (widget.forceOverall) {
      _selectedCategoryId = null;
    } else {
      final expenseCats = context
          .read<ExpenseProvider>()
          .categoriesForType(TransactionType.expense);
      _selectedCategoryId =
          expenseCats.isNotEmpty ? expenseCats.first.id : null;
    }
  }

  @override
  void dispose() {
    _limitController.dispose();
    super.dispose();
  }

  void _submit() {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) return;

    final limit = Formatters.parseAmount(_limitController.text)!;
    context.read<ExpenseProvider>().setBudget(
          categoryId: _selectedCategoryId,
          monthlyLimit: limit,
        );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final safeBottom = MediaQuery.of(context).padding.bottom;
    final expenseCategories = context
        .watch<ExpenseProvider>()
        .categoriesForType(TransactionType.expense);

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
                    _isEditing ? 'Bütçeyi Düzenle' : 'Bütçe Limiti Ekle',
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
              DropdownButtonFormField<String>(
                initialValue: _selectedCategoryId ?? BudgetModel.overallId,
                decoration: InputDecoration(
                  labelText: 'Kapsam',
                  prefixIcon: const Icon(Icons.track_changes_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: palette.border),
                  ),
                ),
                items: [
                  const DropdownMenuItem<String>(
                    value: BudgetModel.overallId,
                    child: Text('Aylık Toplam Bütçe'),
                  ),
                  ...expenseCategories.map(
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
                  ),
                ],
                onChanged: _isEditing
                    ? null
                    : (value) {
                        setState(() {
                          _selectedCategoryId =
                              value == BudgetModel.overallId ? null : value;
                        });
                      },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _limitController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Aylık Limit (₺)',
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
                    return 'Geçerli bir limit girin';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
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
