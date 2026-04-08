export type TransactionType = 'expense' | 'income';
export type Theme = 'light' | 'dark' | 'system';

export interface Category {
  id: string;
  name: string;
  icon: string; // Lucide icon name
  color: string; // Tailwind color class
}

export interface Transaction {
  id: string;
  title: string;
  amount: number;
  categoryId: string;
  date: string;
  type: TransactionType;
}

export const DEFAULT_CATEGORIES: Category[] = [
  { id: '1', name: 'Gıda', icon: 'Utensils', color: 'bg-orange-100 text-orange-600 dark:bg-orange-900/30 dark:text-orange-400' },
  { id: '2', name: 'Ulaşım', icon: 'Car', color: 'bg-blue-100 text-blue-600 dark:bg-blue-900/30 dark:text-blue-400' },
  { id: '3', name: 'Eğlence', icon: 'Gamepad2', color: 'bg-purple-100 text-purple-600 dark:bg-purple-900/30 dark:text-purple-400' },
  { id: '4', name: 'Sağlık', icon: 'HeartPulse', color: 'bg-rose-100 text-rose-600 dark:bg-rose-900/30 dark:text-rose-400' },
  { id: '5', name: 'Alışveriş', icon: 'ShoppingBag', color: 'bg-emerald-100 text-emerald-600 dark:bg-emerald-900/30 dark:text-emerald-400' },
  { id: '6', name: 'Maaş/Gelir', icon: 'Wallet', color: 'bg-teal-100 text-teal-600 dark:bg-teal-900/30 dark:text-teal-400' },
  { id: '7', name: 'Diğer', icon: 'MoreHorizontal', color: 'bg-zinc-100 text-zinc-600 dark:bg-zinc-800 dark:text-zinc-400' },
];

export const STORAGE_KEYS = {
  TRANSACTIONS: 'harcama_takibi_transactions',
  CATEGORIES: 'harcama_takibi_categories',
  THEME: 'harcama_takibi_theme',
};
