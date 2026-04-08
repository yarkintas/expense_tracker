import React, { useState, useMemo, useEffect } from 'react';
import { motion, AnimatePresence } from 'motion/react';
import { Plus, Search, Filter, LayoutGrid, List as ListIcon, Settings } from 'lucide-react';
import { Transaction, Category, DEFAULT_CATEGORIES, STORAGE_KEYS, Theme } from './types';
import SummaryCard from './components/SummaryCard';
import TransactionItem from './components/TransactionItem';
import AddTransactionForm from './components/AddTransactionForm';
import SpendingChart from './components/SpendingChart';
import SettingsModal from './components/SettingsModal';

export default function App() {
  const [transactions, setTransactions] = useState<Transaction[]>([]);
  const [categories, setCategories] = useState<Category[]>(DEFAULT_CATEGORIES);
  const [theme, setTheme] = useState<Theme>('system');
  const [isFormOpen, setIsFormOpen] = useState(false);
  const [isSettingsOpen, setIsSettingsOpen] = useState(false);
  const [searchQuery, setSearchQuery] = useState('');
  const [isLoaded, setIsLoaded] = useState(false);

  // Load data from localStorage
  useEffect(() => {
    const savedTransactions = localStorage.getItem(STORAGE_KEYS.TRANSACTIONS);
    const savedCategories = localStorage.getItem(STORAGE_KEYS.CATEGORIES);
    const savedTheme = localStorage.getItem(STORAGE_KEYS.THEME) as Theme;

    if (savedTransactions) {
      setTransactions(JSON.parse(savedTransactions));
    }
    if (savedCategories) {
      setCategories(JSON.parse(savedCategories));
    }
    if (savedTheme) {
      setTheme(savedTheme);
    }
    setIsLoaded(true);
  }, []);

  // Save data to localStorage
  useEffect(() => {
    if (isLoaded) {
      localStorage.setItem(STORAGE_KEYS.TRANSACTIONS, JSON.stringify(transactions));
      localStorage.setItem(STORAGE_KEYS.CATEGORIES, JSON.stringify(categories));
      localStorage.setItem(STORAGE_KEYS.THEME, theme);
    }
  }, [transactions, categories, theme, isLoaded]);

  // Apply theme
  useEffect(() => {
    const root = window.document.documentElement;
    root.classList.remove('light', 'dark');

    if (theme === 'system') {
      const systemTheme = window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
      root.classList.add(systemTheme);
    } else {
      root.classList.add(theme);
    }
  }, [theme]);

  // Listen for system theme changes
  useEffect(() => {
    if (theme !== 'system') return;
    
    const mediaQuery = window.matchMedia('(prefers-color-scheme: dark)');
    const handleChange = (e: MediaQueryListEvent) => {
      const root = window.document.documentElement;
      root.classList.remove('light', 'dark');
      root.classList.add(e.matches ? 'dark' : 'light');
    };

    mediaQuery.addEventListener('change', handleChange);
    return () => mediaQuery.removeEventListener('change', handleChange);
  }, [theme]);

  const income = useMemo(() => 
    transactions.filter(t => t.type === 'income').reduce((sum, t) => sum + t.amount, 0), 
  [transactions]);

  const expense = useMemo(() => 
    transactions.filter(t => t.type === 'expense').reduce((sum, t) => sum + t.amount, 0), 
  [transactions]);

  const balance = income - expense;

  const filteredTransactions = useMemo(() => 
    transactions
      .filter(t => t.title.toLowerCase().includes(searchQuery.toLowerCase()))
      .sort((a, b) => new Date(b.date).getTime() - new Date(a.date).getTime()),
  [transactions, searchQuery]);

  const handleAddTransaction = (newTransaction: Omit<Transaction, 'id'>) => {
    const transactionWithId: Transaction = {
      ...newTransaction,
      id: Math.random().toString(36).substring(2, 9),
    };
    setTransactions(prev => [transactionWithId, ...prev]);
  };

  const handleDeleteTransaction = (id: string) => {
    setTransactions(prev => prev.filter(t => t.id !== id));
  };

  const handleAddCategory = (newCat: Omit<Category, 'id'>) => {
    const catWithId: Category = {
      ...newCat,
      id: Math.random().toString(36).substring(2, 9),
    };
    setCategories(prev => [...prev, catWithId]);
  };

  const handleDeleteCategory = (id: string) => {
    setCategories(prev => prev.filter(cat => cat.id !== id));
    // Also remove transactions in that category
    setTransactions(prev => prev.filter(t => t.categoryId !== id));
  };

  if (!isLoaded) return null;

  return (
    <div className="min-h-screen bg-zinc-100 dark:bg-zinc-950 font-sans pb-24 transition-colors duration-200">
      {/* Header */}
      <header className="sticky top-0 z-40 bg-zinc-100/80 dark:bg-zinc-950/80 backdrop-blur-md border-b border-zinc-200/50 dark:border-zinc-800/50">
        <div className="max-w-2xl mx-auto px-6 py-4 flex items-center justify-between">
          <h1 className="text-xl font-extrabold text-zinc-900 dark:text-zinc-100 tracking-tight">Harcama Takibi</h1>
          <div className="flex items-center gap-2">
            <button 
              onClick={() => setIsSettingsOpen(true)}
              className="p-2 text-zinc-400 hover:text-gold-600 dark:hover:text-gold-400 hover:bg-gold-50 dark:hover:bg-gold-900/20 rounded-xl transition-all"
              title="Ayarlar"
            >
              <Settings className="w-5 h-5" />
            </button>
            <button className="p-2 text-zinc-400 hover:text-gold-600 dark:hover:text-gold-400 hover:bg-gold-50 dark:hover:bg-gold-900/20 rounded-xl transition-all">
              <Filter className="w-5 h-5" />
            </button>
          </div>
        </div>
      </header>

      <main className="max-w-2xl mx-auto px-6 pt-6">
        {/* Summary Section */}
        <SummaryCard balance={balance} income={income} expense={expense} />

        {/* Chart Section */}
        <SpendingChart transactions={transactions} categories={categories} />

        {/* Search Bar */}
        <div className="relative mb-8 group">
          <Search className="absolute left-4 top-1/2 -translate-y-1/2 w-5 h-5 text-zinc-400 group-focus-within:text-gold-500 transition-colors" />
          <input
            type="text"
            placeholder="İşlemlerde ara..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="w-full bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 rounded-2xl py-4 pl-12 pr-4 text-zinc-900 dark:text-zinc-100 placeholder:text-zinc-400 focus:ring-2 focus:ring-gold-500/20 focus:border-gold-500 transition-all outline-none shadow-sm"
          />
        </div>

        {/* Transaction List */}
        <div className="space-y-6">
          <div className="flex items-center justify-between px-1">
            <h2 className="font-bold text-zinc-800 dark:text-zinc-100 flex items-center gap-2">
              <ListIcon className="w-4 h-4 text-gold-500" /> Son İşlemler
            </h2>
            <span className="text-xs font-bold text-zinc-400 dark:text-zinc-500 uppercase tracking-wider">
              {filteredTransactions.length} Kayıt
            </span>
          </div>

          <div className="space-y-3">
            <AnimatePresence mode="popLayout">
              {filteredTransactions.length > 0 ? (
                filteredTransactions.map((transaction) => {
                  const category = categories.find(c => c.id === transaction.categoryId) || categories[categories.length - 1];
                  return (
                    <TransactionItem
                      key={transaction.id}
                      transaction={transaction}
                      category={category}
                      onDelete={handleDeleteTransaction}
                    />
                  );
                })
              ) : (
                <motion.div
                  initial={{ opacity: 0 }}
                  animate={{ opacity: 1 }}
                  className="text-center py-12 bg-white dark:bg-zinc-900 rounded-3xl border border-dashed border-zinc-200 dark:border-zinc-800"
                >
                  <p className="text-zinc-400 dark:text-zinc-500 font-medium">İşlem bulunamadı.</p>
                </motion.div>
              )}
            </AnimatePresence>
          </div>
        </div>
      </main>

      {/* Floating Action Button */}
      <motion.button
        whileHover={{ scale: 1.05 }}
        whileTap={{ scale: 0.95 }}
        onClick={() => setIsFormOpen(true)}
        className="fixed bottom-8 right-8 w-16 h-16 bg-gold-600 text-white rounded-2xl shadow-2xl shadow-gold-600/30 flex items-center justify-center z-50 group overflow-hidden"
      >
        <div className="absolute inset-0 bg-white/10 opacity-0 group-hover:opacity-100 transition-opacity" />
        <Plus className="w-8 h-8" />
      </motion.button>

      {/* Modals */}
      <AnimatePresence>
        {isFormOpen && (
          <AddTransactionForm
            categories={categories}
            onAdd={handleAddTransaction}
            onClose={() => setIsFormOpen(false)}
          />
        )}
        {isSettingsOpen && (
          <SettingsModal
            categories={categories}
            theme={theme}
            onThemeChange={setTheme}
            onAddCategory={handleAddCategory}
            onDeleteCategory={handleDeleteCategory}
            onClose={() => setIsSettingsOpen(false)}
          />
        )}
      </AnimatePresence>
    </div>
  );
}


