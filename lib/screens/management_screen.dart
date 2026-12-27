import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/account_model.dart';
import '../models/category_model.dart';
import '../models/recurring_rule_model.dart';
import '../models/transaction_model.dart';
import '../providers/expense_provider.dart';
import '../services/backup_file_helper.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/account_bottom_sheet.dart';
import '../widgets/category_bottom_sheet.dart';
import '../widgets/recurring_rule_bottom_sheet.dart';

class ManagementScreen extends StatefulWidget {
  const ManagementScreen({super.key});

  @override
  State<ManagementScreen> createState() => _ManagementScreenState();
}

class _ManagementScreenState extends State<ManagementScreen> {
  CategoryKind _categoryTab = CategoryKind.expense;

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _openCategorySheet({CategoryModel? existing}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CategoryBottomSheet(
        existingCategory: existing,
        initialKind: _categoryTab,
      ),
    );
  }

  void _openAccountSheet({AccountModel? existing}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AccountBottomSheet(existingAccount: existing),
    );
  }

  void _openRecurringSheet({RecurringRuleModel? existing}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RecurringRuleBottomSheet(existingRule: existing),
    );
  }

  Future<void> _toggleBiometricLock(bool targetValue) async {
    final provider = context.read<ExpenseProvider>();
    final available = await provider.biometricAuthService.isAvailable();
    if (!available) {
      _showSnack('Bu cihazda parmak izi veya cihaz kilidi desteklenmiyor.');
      return;
    }

    provider.suppressNextLock();
    final verified = await provider.biometricAuthService.authenticate(
      reason: targetValue
          ? 'Biyometrik kilidi etkinleştirmek için doğrulayın'
          : 'Biyometrik kilidi kapatmak için doğrulayın',
    );
    if (!verified || !mounted) return;

    await provider.setBiometricLockEnabled(targetValue);
    _showSnack(
      targetValue
          ? 'Biyometrik / cihaz kilidi etkinleştirildi.'
          : 'Biyometrik / cihaz kilidi kapatıldı.',
    );
  }

  Future<void> _confirmDeleteAccount(AccountModel account) async {
    final provider = context.read<ExpenseProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hesabı Sil'),
        content: Text(
          '"${account.name}" hesabı silinecek. Bu hesaba bağlı işlemler silinmez ve "${defaultCashAccount.name}" hesabına taşınır.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await provider.deleteAccount(account.id);
      _showSnack(
        '"${account.name}" silindi, işlemler "${defaultCashAccount.name}" hesabına taşındı.',
      );
    }
  }

  Future<void> _confirmDeleteCategory(CategoryModel category) async {
    final provider = context.read<ExpenseProvider>();
    final fallbackName = category.kind == CategoryKind.income
        ? fallbackIncomeCategory.name
        : fallbackExpenseCategory.name;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Kategoriyi Sil'),
        content: Text(
          '"${category.name}" kategorisi silinecek. Bu kategoriye bağlı işlemler silinmez ve "$fallbackName" kategorisine taşınır.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await provider.deleteCategory(category.id);
      _showSnack('"${category.name}" silindi, işlemler "$fallbackName"e taşındı.');
    }
  }

  Future<void> _deleteRuleWithUndo(RecurringRuleModel rule) async {
    final provider = context.read<ExpenseProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final removed = await provider.deleteRecurringRule(rule.id);
    if (removed == null || !mounted) return;
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: const Text('Sabit işlem silindi'),
          action: SnackBarAction(
            label: 'Geri Al',
            onPressed: () => provider.restoreRecurringRule(removed),
          ),
        ),
      );
  }

  Future<void> _pickAutoBackupFolder() async {
    final provider = context.read<ExpenseProvider>();
    provider.suppressNextLock();
    final uri = await provider.androidPlatformService.pickAutoBackupFolder();
    if (!mounted) return;
    if (uri != null && uri.isNotEmpty) {
      await provider.setAutoBackupFolderUri(uri);
      final written = await provider.runAutoBackupNow();
      _showSnack(
        written != null
            ? 'Otomatik yedek klasörü ayarlandı ve ilk yedek alındı.'
            : 'Otomatik yedek klasörü kaydedildi.',
      );
    }
  }

  Future<void> _restoreLatestAutoBackup() async {
    final provider = context.read<ExpenseProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Otomatik Yedekten Geri Yükle'),
        content: const Text(
          'Mevcut tüm veriler son otomatik yerel yedekle değiştirilecek. Devam edilsin mi?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Geri Yükle'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final snapshot = await provider.restoreLatestAutoBackup();
      if (snapshot == null) {
        _showSnack('Henüz otomatik yerel yedek bulunmuyor.');
        return;
      }
      _showSnack(
        '${snapshot.transactions.length} işlem ve ${snapshot.accounts.length} hesap geri yüklendi.',
      );
    } on FormatException catch (e) {
      _showSnack(e.message);
    } on Object {
      _showSnack('Otomatik yedek okunamadı.');
    }
  }

  Future<void> _exportJson() async {
    final provider = context.read<ExpenseProvider>();
    final json = provider.exportBackupJson();
    final dateTag = Formatters.yearMonthKey(provider.currentNow);
    provider.suppressNextLock();
    try {
      await BackupFileHelper.shareTextAsFile(
        content: json,
        fileName: 'harcama_takibi_yedek_$dateTag.json',
        mimeType: 'application/json',
        subject: 'Harcama Takibi JSON Yedeği',
      );
    } on Exception {
      await Clipboard.setData(ClipboardData(text: json));
      _showSnack('Dosya paylaşımı açılamadı, JSON yedeği panoya kopyalandı.');
    }
  }

  Future<void> _saveJsonToDevice() async {
    final provider = context.read<ExpenseProvider>();
    final json = provider.exportBackupJson();
    final dateTag = Formatters.yearMonthKey(provider.currentNow);
    provider.suppressNextLock();
    try {
      final uri = await BackupFileHelper.saveTextToDevice(
        content: json,
        fileName: 'harcama_takibi_yedek_$dateTag.json',
        mimeType: 'application/json',
      );
      if (uri != null) {
        _showSnack('JSON yedeği cihaza kaydedildi.');
      }
    } on Object {
      _showSnack('Dosya kaydedilemedi. Paylaş veya kopyala seçeneğini deneyin.');
    }
  }

  Future<void> _copyJson() async {
    final json = context.read<ExpenseProvider>().exportBackupJson();
    await Clipboard.setData(ClipboardData(text: json));
    _showSnack('JSON yedeği panoya kopyalandı.');
  }

  Future<void> _exportCsv() async {
    final provider = context.read<ExpenseProvider>();
    final periodLabel = provider.selectedMonth == null
        ? 'Seçili Dönem'
        : Formatters.monthYear(provider.selectedMonth!);

    final periodOnly = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('CSV Dışa Aktarım'),
        content: const Text('Hangi dönemdeki işlemler dışa aktarılsın?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(periodLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Tüm Zamanlar'),
          ),
        ],
      ),
    );
    if (periodOnly == null || !mounted) return;

    final csv = provider.exportTransactionsCsv(periodOnly: periodOnly);
    final dateTag = periodOnly && provider.selectedMonth != null
        ? Formatters.yearMonthKey(provider.selectedMonth!)
        : Formatters.yearMonthKey(provider.currentNow);
    final fileName = periodOnly
        ? 'harcama_takibi_$dateTag.csv'
        : 'harcama_takibi_tum_$dateTag.csv';

    provider.suppressNextLock();
    try {
      await BackupFileHelper.shareTextAsFile(
        content: csv,
        fileName: fileName,
        mimeType: 'text/csv',
        subject: 'Harcama Takibi CSV Dışa Aktarım',
      );
    } on Exception {
      await Clipboard.setData(ClipboardData(text: csv));
      _showSnack('Dosya paylaşımı açılamadı, CSV verisi panoya kopyalandı.');
    }
  }

  Future<void> _importFromFile() async {
    final provider = context.read<ExpenseProvider>();
    provider.suppressNextLock();
    try {
      final raw = await BackupFileHelper.pickBackupJson();
      if (raw == null || !mounted) return;
      await _confirmAndRestoreJson(raw);
    } on Exception {
      _showSnack('Dosya okunamadı. İsterseniz JSON yapıştırarak yükleyin.');
    }
  }

  Future<void> _openPasteJsonDialog() async {
    final controller = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('JSON Yedek Yapıştır'),
        content: TextField(
          controller: controller,
          maxLines: 8,
          decoration: const InputDecoration(
            hintText: '{"schemaVersion": 3, ...}',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Geri Yükle'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (raw == null || raw.trim().isEmpty || !mounted) return;
    await _confirmAndRestoreJson(raw);
  }

  Future<void> _confirmAndRestoreJson(String rawJson) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Yedeği Geri Yükle'),
        content: const Text(
          'Mevcut işlemler, hesaplar, kategoriler, bütçeler ve sabit işlemler seçilen yedekle değiştirilecek. Devam edilsin mi?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Devam Et'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final snapshot = await context.read<ExpenseProvider>().importBackupJson(
            rawJson,
          );
      _showSnack(
        '${snapshot.transactions.length} işlem, ${snapshot.accounts.length} hesap ve ${snapshot.categories.length} kategori geri yüklendi.',
      );
    } on FormatException catch (e) {
      _showSnack(e.message);
    } on Object {
      _showSnack('Yedek dosyası işlenirken beklenmeyen bir hata oluştu.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final provider = context.watch<ExpenseProvider>();
    final rules = provider.recurringRules;
    final accounts = provider.accounts;
    final categories = provider.categories
        .where((c) => c.kind == _categoryTab)
        .toList();
    final isPrivacyMode = provider.isPrivacyMode;
    final lastBackup = provider.lastAutoBackupAt;

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        title: const Text(
          'Yönetim',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 48),
        children: [
          // --- Appearance & Security ---
          const _SectionTitle(title: 'Görünüm & Güvenlik'),
          const SizedBox(height: 10),
          Material(
            color: palette.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: palette.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('Sistem'),
                        icon: Icon(Icons.settings_brightness_outlined, size: 18),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Aydınlık'),
                        icon: Icon(Icons.light_mode_outlined, size: 18),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('Karanlık'),
                        icon: Icon(Icons.dark_mode_outlined, size: 18),
                      ),
                    ],
                    selected: {provider.themeMode},
                    onSelectionChanged: (selection) {
                      provider.setThemeMode(selection.first);
                    },
                  ),
                ),
                Divider(height: 1, color: palette.border),
                SwitchListTile(
                  secondary: Icon(
                    Icons.visibility_off_outlined,
                    color: palette.textSecondary,
                  ),
                  title: const Text('Gizlilik Modu (Tutarları Gizle)'),
                  subtitle: const Text('Tutarları ekranlarda ve widgetta maskeler'),
                  value: isPrivacyMode,
                  onChanged: provider.setPrivacyMode,
                ),
                Divider(height: 1, color: palette.border),
                SwitchListTile(
                  secondary: Icon(
                    Icons.fingerprint,
                    color: palette.textSecondary,
                  ),
                  title: const Text('Biyometrik / Cihaz Kilidi'),
                  subtitle: const Text('Uygulama açılışında doğrulama ister'),
                  value: provider.biometricLockEnabled,
                  onChanged: _toggleBiometricLock,
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // --- Accounts ---
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const _SectionTitle(title: 'Hesaplar / Cüzdanlar'),
              TextButton.icon(
                onPressed: () => _openAccountSheet(),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Hesap Ekle'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Material(
            color: palette.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: palette.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < accounts.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: palette.border),
                  ListTile(
                    onTap: () => _openAccountSheet(existing: accounts[i]),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: accounts[i].color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        accounts[i].icon,
                        color: accounts[i].color,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      accounts[i].name,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      '${accounts[i].kind.label} · ${Formatters.currency(provider.balanceForAccount(accounts[i].id), masked: isPrivacyMode)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textMuted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    trailing: accounts[i].isProtectedFallback
                        ? null
                        : IconButton(
                            tooltip: 'Hesabı Sil',
                            icon: Icon(
                              Icons.delete_outline,
                              color: palette.textMuted,
                            ),
                            onPressed: () => _confirmDeleteAccount(accounts[i]),
                          ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 24),

          // --- Recurring Rules ---
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const _SectionTitle(title: 'Tekrarlayan İşlemler'),
              TextButton.icon(
                onPressed: () => _openRecurringSheet(),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Ekle'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (rules.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: palette.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: palette.border),
              ),
              child: Text(
                'Maaş, kira veya abonelik gibi haftalık, aylık ve yıllık sabit işlemleri buradan ekleyebilirsiniz.',
                style: TextStyle(color: palette.textMuted, fontSize: 13),
              ),
            )
          else
            Material(
              color: palette.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: palette.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < rules.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: palette.border),
                    _RecurringRuleTile(
                      rule: rules[i],
                      category: provider.resolveCategory(
                        rules[i].categoryId,
                        type: rules[i].type,
                      ),
                      accountName:
                          provider.resolveAccount(rules[i].accountId).name,
                      isPrivacyMode: isPrivacyMode,
                      onTap: () => _openRecurringSheet(existing: rules[i]),
                      onToggleActive: (value) =>
                          provider.toggleRecurringRuleActive(rules[i].id, value),
                      onDelete: () => _deleteRuleWithUndo(rules[i]),
                    ),
                  ],
                ],
              ),
            ),

          const SizedBox(height: 24),

          // --- Categories ---
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const _SectionTitle(title: 'Kategoriler'),
              TextButton.icon(
                onPressed: () => _openCategorySheet(),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Yeni'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SegmentedButton<CategoryKind>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: CategoryKind.expense,
                label: Text('Gider Kategorileri'),
              ),
              ButtonSegment(
                value: CategoryKind.income,
                label: Text('Gelir Kategorileri'),
              ),
            ],
            selected: {_categoryTab},
            onSelectionChanged: (selection) {
              setState(() => _categoryTab = selection.first);
            },
          ),
          const SizedBox(height: 12),
          Material(
            color: palette.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: palette.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < categories.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: palette.border),
                  ListTile(
                    onTap: () => _openCategorySheet(existing: categories[i]),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: categories[i].color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        categories[i].icon,
                        color: categories[i].color,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      categories[i].name,
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        color: palette.textPrimary,
                      ),
                    ),
                    subtitle: categories[i].isProtectedFallback
                        ? Text(
                            'Varsayılan yedek kategori',
                            style: TextStyle(
                              fontSize: 12,
                              color: palette.textMuted,
                            ),
                          )
                        : null,
                    trailing: categories[i].isProtectedFallback
                        ? null
                        : IconButton(
                            tooltip: 'Kategoriyi Sil',
                            icon: Icon(
                              Icons.delete_outline,
                              color: palette.textMuted,
                            ),
                            onPressed: () =>
                                _confirmDeleteCategory(categories[i]),
                          ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 24),

          // --- Backup & Export ---
          const _SectionTitle(title: 'Yedekleme & Dışa Aktarma'),
          const SizedBox(height: 10),
          Material(
            color: palette.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: palette.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(Icons.backup_outlined, color: palette.accent),
                  title: const Text('Otomatik Yerel Yedekleme'),
                  subtitle: Text(
                    lastBackup != null
                        ? 'Son yedek: ${Formatters.dateTime(lastBackup)}'
                        : 'Değişikliklerde son 7 günün yedeğini saklar',
                  ),
                  value: provider.autoBackupEnabled,
                  onChanged: provider.setAutoBackupEnabled,
                ),
                Divider(height: 1, color: palette.border),
                ListTile(
                  leading: Icon(
                    Icons.folder_outlined,
                    color: palette.textSecondary,
                  ),
                  title: const Text('Harici Yedek Klasörü Seç'),
                  subtitle: Text(
                    provider.autoBackupFolderUri != null
                        ? 'Otomatik kopya klasörü bağlı'
                        : 'Android dosya klasörüne otomatik kopyala',
                  ),
                  trailing: provider.autoBackupFolderUri != null
                      ? IconButton(
                          tooltip: 'Klasör Bağlantısını Kaldır',
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () =>
                              provider.setAutoBackupFolderUri(null),
                        )
                      : null,
                  onTap: _pickAutoBackupFolder,
                ),
                Divider(height: 1, color: palette.border),
                ListTile(
                  leading: Icon(
                    Icons.history_outlined,
                    color: palette.textSecondary,
                  ),
                  title: const Text('Son Otomatik Yedekten Geri Yükle'),
                  onTap: _restoreLatestAutoBackup,
                ),
                Divider(height: 1, color: palette.border),
                ListTile(
                  leading: Icon(Icons.download_outlined, color: palette.accent),
                  title: const Text('JSON Yedek Al (Paylaş)'),
                  subtitle: const Text('Tüm verileri tam yedek olarak dışa aktar'),
                  onTap: _exportJson,
                ),
                Divider(height: 1, color: palette.border),
                ListTile(
                  leading: Icon(Icons.save_outlined, color: palette.accent),
                  title: const Text('JSON Yedeği Cihaza Kaydet'),
                  onTap: _saveJsonToDevice,
                ),
                Divider(height: 1, color: palette.border),
                ListTile(
                  leading: Icon(Icons.copy_outlined, color: palette.textSecondary),
                  title: const Text('JSON Yedeği Panoya Kopyala'),
                  onTap: _copyJson,
                ),
                Divider(height: 1, color: palette.border),
                ListTile(
                  leading: Icon(Icons.upload_file_outlined, color: palette.accent),
                  title: const Text('JSON Yedeğinden Geri Yükle'),
                  subtitle: const Text('Dosya seçerek verileri geri yükle'),
                  onTap: _importFromFile,
                ),
                Divider(height: 1, color: palette.border),
                ListTile(
                  leading: Icon(Icons.paste_outlined, color: palette.textSecondary),
                  title: const Text('JSON Yapıştırarak Geri Yükle'),
                  onTap: _openPasteJsonDialog,
                ),
                Divider(height: 1, color: palette.border),
                ListTile(
                  leading: Icon(Icons.table_chart_outlined, color: palette.accent),
                  title: const Text('CSV Dışa Aktar (Excel uyumlu)'),
                  subtitle: const Text('Seçili dönem veya tüm zamanlar (; ayraçlı)'),
                  onTap: _exportCsv,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: context.palette.textPrimary,
      ),
    );
  }
}

class _RecurringRuleTile extends StatelessWidget {
  final RecurringRuleModel rule;
  final CategoryModel category;
  final String accountName;
  final bool isPrivacyMode;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggleActive;
  final VoidCallback onDelete;

  const _RecurringRuleTile({
    required this.rule,
    required this.category,
    required this.accountName,
    required this.isPrivacyMode,
    required this.onTap,
    required this.onToggleActive,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isExpense = rule.type == TransactionType.expense;
    final modeText = rule.mode == RecurringMode.auto ? 'Otomatik' : 'Onaylı';
    final amountText = isPrivacyMode
        ? Formatters.maskedCurrency
        : '${isExpense ? '-' : '+'}${Formatters.currency(rule.amount)}';

    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: category.color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(category.icon, color: category.color, size: 20),
      ),
      title: Text(
        rule.title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: palette.textPrimary,
        ),
      ),
      subtitle: Text(
        '$amountText · ${rule.scheduleSummary()} · $accountName · $modeText',
        style: TextStyle(
          fontSize: 12,
          color: palette.textMuted,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Switch(
            value: rule.isActive,
            onChanged: onToggleActive,
          ),
          IconButton(
            tooltip: 'Kuralı Sil',
            icon: Icon(Icons.delete_outline, color: palette.textMuted, size: 20),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
