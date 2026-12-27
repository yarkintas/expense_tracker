import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/account_model.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../providers/expense_provider.dart';
import '../theme/app_theme.dart';
import '../utils/amount_input_formatter.dart';
import '../utils/formatters.dart';

class AddTransactionBottomSheet extends StatefulWidget {
  final TransactionModel? existingTransaction;
  final TransactionType? initialType;
  final void Function(List<TransactionModel> removed)?
  onInstallmentGroupDeleted;

  const AddTransactionBottomSheet({
    super.key,
    this.existingTransaction,
    this.initialType,
    this.onInstallmentGroupDeleted,
  });

  @override
  State<AddTransactionBottomSheet> createState() =>
      _AddTransactionBottomSheetState();
}

class _AddTransactionBottomSheetState extends State<AddTransactionBottomSheet> {
  static const List<int> _installmentOptions = [1, 2, 3, 4, 6, 9, 12];

  final _formKey = GlobalKey<FormState>();
  final _categoryFieldKey = GlobalKey<FormFieldState<String>>();
  final _accountFieldKey = GlobalKey<FormFieldState<String>>();
  final _toAccountFieldKey = GlobalKey<FormFieldState<String>>();
  final _titleFocusNode = FocusNode();
  final _amountFocusNode = FocusNode();

  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  late TransactionType _selectedType;
  String? _selectedCategoryId;
  late String _selectedAccountId;
  String? _selectedToAccountId;
  late DateTime _selectedDate;
  int _installmentCount = 1;
  bool _amountIsTotal = true;

  bool get _isEditing => widget.existingTransaction != null;
  bool get _isTransfer => _selectedType == TransactionType.transfer;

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
    _selectedType =
        existing?.type ?? widget.initialType ?? TransactionType.expense;
    _selectedDate = existing?.date ?? provider.currentNow;

    final accounts = provider.accounts;
    if (existing != null && accounts.any((a) => a.id == existing.accountId)) {
      _selectedAccountId = existing.accountId;
    } else if (provider.accountFilter != null &&
        accounts.any((a) => a.id == provider.accountFilter)) {
      _selectedAccountId = provider.accountFilter!;
    } else {
      _selectedAccountId = accounts.isNotEmpty
          ? accounts.first.id
          : defaultCashAccount.id;
    }

    if (existing?.toAccountId != null &&
        accounts.any((a) => a.id == existing!.toAccountId)) {
      _selectedToAccountId = existing!.toAccountId;
    } else {
      final alternative = accounts
          .where((a) => a.id != _selectedAccountId)
          .toList();
      _selectedToAccountId = alternative.isNotEmpty
          ? alternative.first.id
          : null;
    }

    final catType = _isTransfer ? TransactionType.expense : _selectedType;
    final available = provider.categoriesForType(catType);
    if (existing != null && available.any((c) => c.id == existing.categoryId)) {
      _selectedCategoryId = existing.categoryId;
    } else if (available.isNotEmpty) {
      _selectedCategoryId = available.first.id;
    } else {
      _selectedCategoryId = catType == TransactionType.income
          ? fallbackIncomeCategory.id
          : fallbackExpenseCategory.id;
    }

    _titleController.addListener(_onTextChanged);
    _amountController.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _titleController
      ..removeListener(_onTextChanged)
      ..dispose();
    _amountController
      ..removeListener(_onTextChanged)
      ..dispose();
    _noteController.dispose();
    _titleFocusNode.dispose();
    _amountFocusNode.dispose();
    super.dispose();
  }

  void _selectType(TransactionType type) {
    if (_selectedType == type) return;
    final provider = context.read<ExpenseProvider>();
    final catType = type == TransactionType.transfer
        ? TransactionType.expense
        : type;
    final available = provider.categoriesForType(catType);
    final nextCategoryId = available.isNotEmpty
        ? available.first.id
        : (catType == TransactionType.income
              ? fallbackIncomeCategory.id
              : fallbackExpenseCategory.id);

    setState(() {
      _selectedType = type;
      _selectedCategoryId = nextCategoryId;
      if (type != TransactionType.expense) {
        _installmentCount = 1;
      }
      if (type == TransactionType.transfer &&
          (_selectedToAccountId == null ||
              _selectedToAccountId == _selectedAccountId)) {
        final alt = provider.accounts
            .where((a) => a.id != _selectedAccountId)
            .toList();
        _selectedToAccountId = alt.isNotEmpty ? alt.first.id : null;
      }
    });
    _categoryFieldKey.currentState?.didChange(nextCategoryId);
    _toAccountFieldKey.currentState?.didChange(_selectedToAccountId);
  }

  void _applySuggestion(TitleSuggestion suggestion) {
    final provider = context.read<ExpenseProvider>();
    final availableCats = provider.categoriesForType(suggestion.type);
    final resolvedCatId =
        availableCats.any((c) => c.id == suggestion.categoryId)
        ? suggestion.categoryId
        : (availableCats.isNotEmpty
              ? availableCats.first.id
              : _selectedCategoryId);
    final resolvedAccountId =
        provider.accounts.any((a) => a.id == suggestion.accountId)
        ? suggestion.accountId
        : _selectedAccountId;

    setState(() {
      _titleController.text = suggestion.title;
      _titleController.selection = TextSelection.collapsed(
        offset: suggestion.title.length,
      );
      _selectedCategoryId = resolvedCatId;
      _selectedAccountId = resolvedAccountId;
    });
    _categoryFieldKey.currentState?.didChange(resolvedCatId);
    _accountFieldKey.currentState?.didChange(resolvedAccountId);
    _amountFocusNode.requestFocus();
  }

  void _insertOperator(String op) {
    if (op == '=') {
      final evaluated = Formatters.parseAmount(_amountController.text);
      if (evaluated != null) {
        final formatted = Formatters.formatEditableAmount(evaluated);
        _amountController.value = TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
        );
      }
      return;
    }

    final value = _amountController.value;
    final text = value.text;
    final start = value.selection.start < 0
        ? text.length
        : value.selection.start;
    final end = value.selection.end < 0 ? text.length : value.selection.end;
    final replaced = text.replaceRange(start, end, op);
    _amountController.value = TextEditingValue(
      text: replaced,
      selection: TextSelection.collapsed(offset: start + op.length),
    );
    _amountFocusNode.requestFocus();
  }

  Future<void> _presentDatePicker() async {
    final now = context.read<ExpenseProvider>().currentNow;
    final maxDate = DateTime(now.year + 5, 12, 31);
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: _selectedDate.isAfter(maxDate) ? _selectedDate : maxDate,
    );
    if (pickedDate != null && mounted) {
      setState(() {
        _selectedDate = DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
          _selectedDate.hour,
          _selectedDate.minute,
          _selectedDate.second,
        );
      });
    }
  }

  Future<void> _confirmDeleteInstallmentGroup() async {
    final existing = widget.existingTransaction;
    final groupId = existing?.installmentGroupId;
    if (groupId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tüm Taksitleri Sil'),
        content: Text(
          '"${existing!.title}" işlemine ait ${existing.installmentTotal} taksitin tamamı silinecek. Devam edilsin mi?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Tümünü Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final provider = context.read<ExpenseProvider>();
    final navigator = Navigator.of(context);
    final removed = await provider.deleteInstallmentGroup(groupId);
    widget.onInstallmentGroupDeleted?.call(removed);
    if (mounted) {
      navigator.pop();
    }
  }

  void _submitData() {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) return;

    final rawTitle = _titleController.text.trim();
    final title = _isTransfer && rawTitle.isEmpty
        ? 'Hesap Transferi'
        : rawTitle;
    final amount = Formatters.parseAmount(_amountController.text)!;
    final rawNote = _noteController.text.trim();
    final note = rawNote.isEmpty ? null : rawNote;
    final categoryId = _isTransfer
        ? fallbackExpenseCategory.id
        : (_selectedCategoryId ??
              (_selectedType == TransactionType.income
                  ? fallbackIncomeCategory.id
                  : fallbackExpenseCategory.id));

    final provider = context.read<ExpenseProvider>();
    final existing = widget.existingTransaction;
    if (existing != null) {
      provider.updateTransaction(
        existing.copyWith(
          title: title,
          amount: amount,
          categoryId: categoryId,
          accountId: _selectedAccountId,
          toAccountId: _isTransfer ? _selectedToAccountId : null,
          clearToAccountId: !_isTransfer,
          date: _selectedDate,
          type: _selectedType,
          note: note,
          clearNote: note == null,
        ),
      );
    } else if (_selectedType == TransactionType.expense &&
        _installmentCount > 1) {
      provider.addInstallmentExpense(
        title: title,
        amount: amount,
        amountIsTotal: _amountIsTotal,
        installmentCount: _installmentCount,
        categoryId: categoryId,
        accountId: _selectedAccountId,
        firstDate: _selectedDate,
        note: note,
      );
    } else {
      provider.addTransaction(
        TransactionModel(
          title: title,
          amount: amount,
          categoryId: categoryId,
          accountId: _selectedAccountId,
          toAccountId: _isTransfer ? _selectedToAccountId : null,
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
    final provider = context.watch<ExpenseProvider>();
    final accounts = provider.accounts;
    final catType = _isTransfer ? TransactionType.expense : _selectedType;
    final categories = provider.categoriesForType(catType);
    final effectiveCategoryId =
        categories.any((c) => c.id == _selectedCategoryId)
        ? _selectedCategoryId
        : (categories.isNotEmpty ? categories.first.id : null);
    final effectiveAccountId = accounts.any((a) => a.id == _selectedAccountId)
        ? _selectedAccountId
        : (accounts.isNotEmpty ? accounts.first.id : null);
    final effectiveToAccountId =
        accounts.any((a) => a.id == _selectedToAccountId)
        ? _selectedToAccountId
        : null;

    final suggestions = _isTransfer
        ? const <TitleSuggestion>[]
        : provider.titleSuggestionsFor(_selectedType);
    final showQuickChips =
        !_isEditing &&
        !_isTransfer &&
        _titleController.text.trim().isEmpty &&
        suggestions.isNotEmpty;

    final hasMath = Formatters.hasMathOperator(_amountController.text);
    final evaluatedAmount = Formatters.parseAmount(_amountController.text);
    final canTransfer = accounts.length >= 2;
    final existing = widget.existingTransaction;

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
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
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
                      Row(
                        children: [
                          Expanded(
                            child: _TypeButton(
                              title: 'Gider',
                              isSelected:
                                  _selectedType == TransactionType.expense,
                              color: palette.expense,
                              icon: Icons.arrow_upward,
                              onTap: () => _selectType(TransactionType.expense),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _TypeButton(
                              title: 'Gelir',
                              isSelected:
                                  _selectedType == TransactionType.income,
                              color: palette.income,
                              icon: Icons.arrow_downward,
                              onTap: () => _selectType(TransactionType.income),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _TypeButton(
                              title: 'Transfer',
                              isSelected:
                                  _selectedType == TransactionType.transfer,
                              color: palette.accent,
                              icon: Icons.swap_horiz,
                              onTap: () =>
                                  _selectType(TransactionType.transfer),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      RawAutocomplete<TitleSuggestion>(
                        textEditingController: _titleController,
                        focusNode: _titleFocusNode,
                        displayStringForOption: (option) => option.title,
                        optionsBuilder: (value) {
                          if (_isTransfer) return const Iterable.empty();
                          final query = Formatters.normalizeTurkish(value.text);
                          if (query.isEmpty) return const Iterable.empty();
                          return suggestions
                              .where(
                                (s) =>
                                    Formatters.normalizeTurkish(
                                      s.title,
                                    ).contains(query) &&
                                    Formatters.normalizeTurkish(s.title) !=
                                        query,
                              )
                              .take(5);
                        },
                        onSelected: _applySuggestion,
                        fieldViewBuilder:
                            (context, controller, focusNode, onFieldSubmitted) {
                              return TextFormField(
                                controller: controller,
                                focusNode: focusNode,
                                textInputAction: TextInputAction.next,
                                onFieldSubmitted: (_) =>
                                    _amountFocusNode.requestFocus(),
                                decoration: InputDecoration(
                                  labelText: _isTransfer
                                      ? 'Açıklama (İsteğe bağlı)'
                                      : 'İşlem Başlığı (Örn: Market)',
                                  prefixIcon: Icon(
                                    _isTransfer
                                        ? Icons.swap_horiz
                                        : Icons.edit_outlined,
                                  ),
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
                                validator: (value) {
                                  if (_isTransfer) return null;
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Lütfen bir başlık girin';
                                  }
                                  return null;
                                },
                              );
                            },
                        optionsViewBuilder: (context, onSelected, options) {
                          final list = options.toList();
                          return Align(
                            alignment: Alignment.topLeft,
                            child: Material(
                              elevation: 6,
                              color: palette.card,
                              borderRadius: BorderRadius.circular(14),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxHeight: 220,
                                ),
                                child: ListView.separated(
                                  padding: EdgeInsets.zero,
                                  shrinkWrap: true,
                                  itemCount: list.length,
                                  separatorBuilder: (_, _) =>
                                      Divider(height: 1, color: palette.border),
                                  itemBuilder: (context, index) {
                                    final opt = list[index];
                                    final cat = provider.resolveCategory(
                                      opt.categoryId,
                                      type: opt.type,
                                    );
                                    return ListTile(
                                      dense: true,
                                      leading: Icon(
                                        cat.icon,
                                        color: cat.color,
                                        size: 18,
                                      ),
                                      title: Text(
                                        opt.title,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      subtitle: Text(
                                        '${cat.name} · ${provider.resolveAccount(opt.accountId).name}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: palette.textMuted,
                                        ),
                                      ),
                                      onTap: () => onSelected(opt),
                                    );
                                  },
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      if (showQuickChips) ...[
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final s in suggestions.take(5)) ...[
                                ActionChip(
                                  label: Text(
                                    s.title,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => _applySuggestion(s),
                                ),
                                const SizedBox(width: 6),
                              ],
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _amountController,
                        focusNode: _amountFocusNode,
                        keyboardType: TextInputType.text,
                        textInputAction: TextInputAction.next,
                        inputFormatters: const [
                          TurkishAmountInputFormatter(allowExpressions: true),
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
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final op in const ['+', '-', '×', '÷', '=']) ...[
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  right: op == '=' ? 0 : 6,
                                ),
                                child: OutlinedButton(
                                  onPressed: () => _insertOperator(op),
                                  style: OutlinedButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                    ),
                                    minimumSize: const Size(0, 34),
                                    side: BorderSide(
                                      color: op == '='
                                          ? palette.accent.withValues(
                                              alpha: 0.5,
                                            )
                                          : palette.border,
                                    ),
                                    backgroundColor: op == '='
                                        ? palette.accent.withValues(alpha: 0.08)
                                        : palette.card,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: Text(
                                    op,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: op == '='
                                          ? palette.accent
                                          : palette.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (hasMath) ...[
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            evaluatedAmount != null
                                ? '= ${Formatters.currency(evaluatedAmount)}'
                                : 'İşlem tamamlanmadı',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: evaluatedAmount != null
                                  ? palette.accent
                                  : palette.textMuted,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      if (_isTransfer) ...[
                        if (!canTransfer)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              'Transfer yapabilmek için en az 2 hesap tanımlı olmalıdır.',
                              style: TextStyle(
                                color: palette.expense,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        DropdownButtonFormField<String>(
                          key: _accountFieldKey,
                          initialValue: effectiveAccountId,
                          decoration: InputDecoration(
                            labelText: 'Gönderen Hesap',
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
                          items: accounts.map(_accountDropdownItem).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _selectedAccountId = value);
                            }
                          },
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          key: _toAccountFieldKey,
                          initialValue: effectiveToAccountId,
                          decoration: InputDecoration(
                            labelText: 'Alıcı Hesap',
                            prefixIcon: const Icon(Icons.move_down_outlined),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(color: palette.border),
                            ),
                          ),
                          items: accounts.map(_accountDropdownItem).toList(),
                          onChanged: (value) {
                            setState(() => _selectedToAccountId = value);
                          },
                          validator: (value) {
                            if (!_isTransfer) return null;
                            if (value == null || value.isEmpty) {
                              return 'Lütfen alıcı hesabı seçin';
                            }
                            if (value == _selectedAccountId) {
                              return 'Gönderen ve alıcı hesap farklı olmalıdır';
                            }
                            return null;
                          },
                        ),
                      ] else ...[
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
                                  Icon(
                                    category.icon,
                                    color: category.color,
                                    size: 20,
                                  ),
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
                            if (_isTransfer) return null;
                            if (value == null || value.isEmpty) {
                              return 'Lütfen bir kategori seçin';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          key: _accountFieldKey,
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
                          items: accounts.map(_accountDropdownItem).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _selectedAccountId = value);
                            }
                          },
                        ),
                      ],
                      if (!_isEditing &&
                          _selectedType == TransactionType.expense) ...[
                        const SizedBox(height: 16),
                        DropdownButtonFormField<int>(
                          initialValue: _installmentCount,
                          decoration: InputDecoration(
                            labelText: 'Taksit',
                            prefixIcon: const Icon(Icons.credit_score_outlined),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(color: palette.border),
                            ),
                          ),
                          items: _installmentOptions
                              .map(
                                (count) => DropdownMenuItem<int>(
                                  value: count,
                                  child: Text(
                                    count == 1 ? 'Tek Çekim' : '$count Taksit',
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _installmentCount = value);
                            }
                          },
                        ),
                        if (_installmentCount > 1) ...[
                          const SizedBox(height: 10),
                          SegmentedButton<bool>(
                            showSelectedIcon: false,
                            segments: const [
                              ButtonSegment(
                                value: true,
                                label: Text('Toplam Tutar'),
                              ),
                              ButtonSegment(
                                value: false,
                                label: Text('Aylık Taksit'),
                              ),
                            ],
                            selected: {_amountIsTotal},
                            onSelectionChanged: (selection) {
                              setState(() => _amountIsTotal = selection.first);
                            },
                          ),
                          if (evaluatedAmount != null) ...[
                            const SizedBox(height: 8),
                            _InstallmentPreview(
                              amount: evaluatedAmount,
                              count: _installmentCount,
                              amountIsTotal: _amountIsTotal,
                              firstDate: _selectedDate,
                            ),
                          ],
                        ],
                      ],
                      const SizedBox(height: 16),
                      InkWell(
                        onTap: _presentDatePicker,
                        borderRadius: BorderRadius.circular(16),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'Tarih',
                            prefixIcon: const Icon(
                              Icons.calendar_today_outlined,
                            ),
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
                      if (existing != null && existing.isInstallment) ...[
                        const SizedBox(height: 10),
                        TextButton.icon(
                          onPressed: _confirmDeleteInstallmentGroup,
                          style: TextButton.styleFrom(
                            foregroundColor: palette.expense,
                          ),
                          icon: const Icon(
                            Icons.delete_sweep_outlined,
                            size: 18,
                          ),
                          label: Text(
                            'Tüm Taksitleri Sil (${existing.installmentTotal})',
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
              child: FilledButton(
                onPressed: (_isTransfer && !canTransfer) ? null : _submitData,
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
            ),
          ],
        ),
      ),
    );
  }

  DropdownMenuItem<String> _accountDropdownItem(AccountModel account) {
    return DropdownMenuItem<String>(
      value: account.id,
      child: Row(
        children: [
          Icon(account.icon, color: account.color, size: 18),
          const SizedBox(width: 10),
          Text(account.name),
        ],
      ),
    );
  }
}

class _InstallmentPreview extends StatelessWidget {
  final double amount;
  final int count;
  final bool amountIsTotal;
  final DateTime firstDate;

  const _InstallmentPreview({
    required this.amount,
    required this.count,
    required this.amountIsTotal,
    required this.firstDate,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final perMonth = amountIsTotal ? amount / count : amount;
    final total = amountIsTotal ? amount : amount * count;
    final lastMonth = DateTime(firstDate.year, firstDate.month + count - 1);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: palette.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.accent.withValues(alpha: 0.25)),
      ),
      child: Text(
        'Aylık ~${Formatters.currency(perMonth)} · Toplam ${Formatters.currency(total)}\n${Formatters.monthYear(firstDate)} – ${Formatters.monthYear(lastMonth)}',
        style: TextStyle(
          fontSize: 12,
          color: palette.textSecondary,
          height: 1.4,
          fontFeatures: const [FontFeature.tabularFigures()],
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
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : palette.border,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: isSelected ? color : palette.textMuted, size: 18),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  color: isSelected ? color : palette.textMuted,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
