import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/account_model.dart';
import '../providers/expense_provider.dart';
import '../theme/app_theme.dart';
import '../utils/amount_input_formatter.dart';
import '../utils/formatters.dart';

class AccountBottomSheet extends StatefulWidget {
  final AccountModel? existingAccount;

  const AccountBottomSheet({
    super.key,
    this.existingAccount,
  });

  @override
  State<AccountBottomSheet> createState() => _AccountBottomSheetState();
}

class _AccountBottomSheetState extends State<AccountBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _initialBalanceController;
  late AccountKind _selectedKind;
  late String _selectedIconKey;
  late int _selectedColorValue;

  bool get _isEditing => widget.existingAccount != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingAccount;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _initialBalanceController = TextEditingController(
      text: (existing != null && existing.initialBalance != 0)
          ? Formatters.formatEditableAmount(existing.initialBalance.abs())
          : '',
    );
    _selectedKind = existing?.kind ?? AccountKind.bank;
    _selectedIconKey = existing?.iconKey ?? 'account_balance';
    _selectedColorValue =
        existing?.colorValue ?? accountColorPalette.first.toARGB32();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _initialBalanceController.dispose();
    super.dispose();
  }

  void _submit() {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) return;

    final name = _nameController.text.trim();
    final rawBalance = _initialBalanceController.text.trim();
    double initialBalance = 0.0;
    if (rawBalance.isNotEmpty) {
      final parsed = Formatters.parseSingleNumber(rawBalance.replaceAll(' ', ''));
      if (parsed != null) {
        initialBalance = parsed;
      }
    }

    final provider = context.read<ExpenseProvider>();
    final existing = widget.existingAccount;
    if (existing != null) {
      provider.updateAccount(
        existing.copyWith(
          name: name,
          kind: _selectedKind,
          iconKey: _selectedIconKey,
          colorValue: _selectedColorValue,
          initialBalance: initialBalance,
        ),
      );
    } else {
      provider.addAccount(
        AccountModel(
          id: const Uuid().v4(),
          name: name,
          kind: _selectedKind,
          iconKey: _selectedIconKey,
          colorValue: _selectedColorValue,
          initialBalance: initialBalance,
          isDefault: false,
          sortOrder: 50,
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
    final iconEntries = accountIconRegistry.entries.toList();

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
                    _isEditing ? 'Hesabı Düzenle' : 'Yeni Hesap',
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
              SegmentedButton<AccountKind>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: AccountKind.cash, label: Text('Nakit')),
                  ButtonSegment(value: AccountKind.bank, label: Text('Banka')),
                  ButtonSegment(
                    value: AccountKind.creditCard,
                    label: Text('Kart'),
                  ),
                ],
                selected: {_selectedKind},
                onSelectionChanged: (selection) {
                  setState(() => _selectedKind = selection.first);
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Hesap Adı (Örn: Ziraat Bankası)',
                  prefixIcon: Icon(
                    accountIconRegistry[_selectedIconKey] ??
                        Icons.account_balance_wallet_outlined,
                    color: Color(_selectedColorValue),
                  ),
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
                    return 'Lütfen bir hesap adı girin';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _initialBalanceController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: const [
                  TurkishAmountInputFormatter(allowExpressions: false),
                ],
                decoration: InputDecoration(
                  labelText: 'Başlangıç Bakiyesi (₺, İsteğe bağlı)',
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
                  if (value == null || value.trim().isEmpty) return null;
                  if (Formatters.parseSingleNumber(value.replaceAll(' ', '')) ==
                      null) {
                    return 'Geçerli bir tutar girin';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              Text(
                'Renk',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: accountColorPalette.map((color) {
                  final val = color.toARGB32();
                  final isSelected = val == _selectedColorValue;
                  return InkWell(
                    onTap: () => setState(() => _selectedColorValue = val),
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: isSelected
                            ? Border.all(color: palette.textPrimary, width: 2.5)
                            : null,
                      ),
                      child: isSelected
                          ? const Icon(
                              Icons.check,
                              size: 18,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              Text(
                'İkon',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: iconEntries.map((entry) {
                  final isSelected = entry.key == _selectedIconKey;
                  return InkWell(
                    onTap: () => setState(() => _selectedIconKey = entry.key),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Color(_selectedColorValue).withValues(alpha: 0.16)
                            : palette.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? Color(_selectedColorValue)
                              : palette.border,
                          width: isSelected ? 1.8 : 1,
                        ),
                      ),
                      child: Icon(
                        entry.value,
                        size: 20,
                        color: isSelected
                            ? Color(_selectedColorValue)
                            : palette.textSecondary,
                      ),
                    ),
                  );
                }).toList(),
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
                  _isEditing ? 'Güncelle' : 'Hesap Ekle',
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
