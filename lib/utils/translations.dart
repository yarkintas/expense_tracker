class Translations {
  static const Map<String, Map<String, String>> dictionary = {
    'tr': {
      'app_title': 'Harcama Takibi',
      'total_balance': 'Toplam Bakiye',
      'income': 'Gelir',
      'expense': 'Gider',
      'no_transactions': 'Henüz hiç işlem yok, eklemeye başlayın!',
      'settings': 'Ayarlar',
      'global_currency': 'Ana Para Birimi (Global)',
      'exchange_rates': 'Döviz Kurları',
      'last_update': 'Son güncelleme: ',
      'not_updated': 'Henüz güncellenmedi',
      'sync_btn': 'Güncelle',
      'dark_theme': 'Karanlık Tema',
      'language': 'Dil (Language)',
      'rates_updated': 'Kurlar başarıyla güncellendi.',
      'rates_failed': 'İnternet bağlantısı yok.\nKayıtlı kurlar kullanılıyor.',
      'add_transaction': 'Yeni İşlem Ekle',
      'title_hint': 'İşlem Başlığı (Örn: Market)',
      'amount_hint': 'Miktar',
      'category_hint': 'Kategori',
      'save_btn': 'İşlemi Kaydet',
      'daily': 'Günlük',
      'weekly': 'Haftalık',
      'monthly': 'Aylık',
      'market': 'Market',
      'fatura': 'Fatura',
      'ulasim': 'Ulaşım',
      'eglence': 'Eğlence',
      'diger': 'Diğer',
      'maas': 'Maaş / Gelir',
      'search_hint': 'Arama yap...',
      'delete': 'Sil',
    },
    'en': {
      'app_title': 'Expense Tracker',
      'total_balance': 'Total Balance',
      'income': 'Income',
      'expense': 'Expense',
      'no_transactions': 'No transactions yet, start adding!',
      'settings': 'Settings',
      'global_currency': 'Global Currency',
      'exchange_rates': 'Exchange Rates',
      'last_update': 'Last update: ',
      'not_updated': 'Not updated yet',
      'sync_btn': 'Sync',
      'dark_theme': 'Dark Theme',
      'language': 'Language',
      'rates_updated': 'Exchange rates updated successfully.',
      'rates_failed': 'No internet. Using cached exchange rates.',
      'add_transaction': 'Add Transaction',
      'title_hint': 'Title (e.g. Groceries)',
      'amount_hint': 'Amount',
      'category_hint': 'Category',
      'save_btn': 'Save',
      'daily': 'Daily',
      'weekly': 'Weekly',
      'monthly': 'Monthly',
      'market': 'Groceries',
      'fatura': 'Bills',
      'ulasim': 'Transport',
      'eglence': 'Entertainment',
      'diger': 'Other',
      'maas': 'Salary / Income',
      'search_hint': 'Search...',
      'delete': 'Delete',
    }
  };

  static String t(String lang, String key) {
    String lowerKey = key.toLowerCase();
    if (dictionary.containsKey(lang)) {
      if (dictionary[lang]!.containsKey(lowerKey)) {
        return dictionary[lang]![lowerKey]!;
      }
    }
    return dictionary['en']?[lowerKey] ?? key;
  }
}
