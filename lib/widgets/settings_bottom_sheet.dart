import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../utils/translations.dart';
import 'package:intl/intl.dart';

class SettingsBottomSheet extends StatefulWidget {
  const SettingsBottomSheet({super.key});

  @override
  State<SettingsBottomSheet> createState() => _SettingsBottomSheetState();
}

class _SettingsBottomSheetState extends State<SettingsBottomSheet> {
  String? _tempCurrency;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final lang = provider.language;
    final lastUpdate = provider.lastRatesUpdate;
    final timeStr = lastUpdate != null 
        ? DateFormat('dd MMM yyyy HH:mm', lang).format(lastUpdate)
        : Translations.t(lang, 'not_updated');

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(Translations.t(lang, 'settings'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.of(context).pop()),
            ],
          ),
          const SizedBox(height: 16),
          Text(Translations.t(lang, 'global_currency')),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _tempCurrency ?? provider.globalCurrency,
            decoration: InputDecoration(
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              prefixIcon: const Icon(Icons.language),
            ),
            items: ['TRY', 'USD', 'EUR', 'GBP'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
            onChanged: provider.isFetchingRates ? null : (val) async {
              if (val != null && val != provider.globalCurrency) {
                setState(() => _tempCurrency = val); // Optimistic UI update
                bool success = await provider.fetchExchangeRates(manual: true);
                if (!success && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(Translations.t(lang, 'rates_failed'))),
                  );
                }
                provider.setGlobalCurrency(val);
                if (mounted) setState(() => _tempCurrency = null);
              }
            },
          ),
          const SizedBox(height: 16),
          Text(Translations.t(lang, 'language')),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
             value: provider.language,
             decoration: InputDecoration(
               border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
               prefixIcon: const Icon(Icons.translate),
             ),
             items: const [
               DropdownMenuItem(value: 'tr', child: Text('Türkçe')),
               DropdownMenuItem(value: 'en', child: Text('English')),
             ],
             onChanged: (val) {
               if (val != null) {
                 provider.setLanguage(val);
               }
             },
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(Translations.t(lang, 'exchange_rates'), style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text('${Translations.t(lang, 'last_update')}$timeStr', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
              provider.isFetchingRates 
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                  : ElevatedButton.icon(
                      onPressed: () async {
                        bool success = await provider.fetchExchangeRates(manual: true);
                        if (mounted) {
                           ScaffoldMessenger.of(context).showSnackBar(
                             SnackBar(content: Text(Translations.t(lang, success ? 'rates_updated' : 'rates_failed')))
                           );
                        }
                      },
                      icon: const Icon(Icons.sync),
                      label: Text(Translations.t(lang, 'sync_btn')),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amber.shade800,
                        foregroundColor: Colors.white,
                      ),
                    ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(Translations.t(lang, 'dark_theme'), style: const TextStyle(fontWeight: FontWeight.bold)),
              Switch(
                value: provider.themeMode == ThemeMode.dark,
                onChanged: (val) {
                  provider.setThemeMode(val ? ThemeMode.dark : ThemeMode.light);
                },
                activeColor: Colors.amber.shade800,
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
