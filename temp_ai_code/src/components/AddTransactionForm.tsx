import React, { useState } from 'react';
import { motion } from 'motion/react';
import { X, Plus, Calendar, Tag, CreditCard, Type, ArrowDownRight, ArrowUpRight } from 'lucide-react';
import { Category, Transaction, TransactionType } from '../types';

interface AddTransactionFormProps {
  categories: Category[];
  onAdd: (transaction: Omit<Transaction, 'id'>) => void;
  onClose: () => void;
}

export default function AddTransactionForm({ categories, onAdd, onClose }: AddTransactionFormProps) {
  const [type, setType] = useState<TransactionType>('expense');
  const [title, setTitle] = useState('');
  const [amount, setAmount] = useState('');
  const [categoryId, setCategoryId] = useState<string>(categories[0]?.id || '');
  const [date, setDate] = useState(new Date().toISOString().split('T')[0]);

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!title || !amount || !categoryId) return;

    onAdd({
      title,
      amount: parseFloat(amount),
      categoryId,
      date,
      type,
    });
    onClose();
  };

  return (
    <motion.div
      initial={{ opacity: 0 }}
      animate={{ opacity: 1 }}
      exit={{ opacity: 0 }}
      className="fixed inset-0 bg-zinc-900/60 backdrop-blur-sm z-50 flex items-end sm:items-center justify-center p-4 sm:p-0"
      onClick={onClose}
    >
      <motion.div
        initial={{ y: '100%' }}
        animate={{ y: 0 }}
        exit={{ y: '100%' }}
        transition={{ type: 'spring', damping: 25, stiffness: 300 }}
        className="bg-white dark:bg-zinc-900 w-full max-w-lg rounded-t-[2rem] sm:rounded-[2rem] p-6 sm:p-8 shadow-2xl overflow-hidden relative border border-zinc-200 dark:border-zinc-800"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="flex items-center justify-between mb-6">
          <h2 className="text-2xl font-bold text-zinc-900 dark:text-zinc-100">Yeni Kayıt</h2>
          <button
            onClick={onClose}
            className="p-2 bg-zinc-100 dark:bg-zinc-800 hover:bg-zinc-200 dark:hover:bg-zinc-700 text-zinc-500 dark:text-zinc-400 rounded-full transition-colors"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Type Toggle */}
        <div className="flex p-1 bg-zinc-100 dark:bg-zinc-800 rounded-xl mb-6">
          <button
            type="button"
            onClick={() => setType('expense')}
            className={`flex-1 py-2.5 text-sm font-bold rounded-lg flex items-center justify-center gap-2 transition-all ${
              type === 'expense' 
                ? 'bg-white dark:bg-zinc-700 text-zinc-900 dark:text-zinc-100 shadow-sm' 
                : 'text-zinc-500 dark:text-zinc-400 hover:text-zinc-700 dark:hover:text-zinc-300'
            }`}
          >
            <ArrowUpRight className="w-4 h-4" /> Harcama
          </button>
          <button
            type="button"
            onClick={() => setType('income')}
            className={`flex-1 py-2.5 text-sm font-bold rounded-lg flex items-center justify-center gap-2 transition-all ${
              type === 'income' 
                ? 'bg-white dark:bg-zinc-700 text-emerald-600 dark:text-emerald-400 shadow-sm' 
                : 'text-zinc-500 dark:text-zinc-400 hover:text-zinc-700 dark:hover:text-zinc-300'
            }`}
          >
            <ArrowDownRight className="w-4 h-4" /> Gelir
          </button>
        </div>

        <form onSubmit={handleSubmit} className="space-y-5">
          <div className="space-y-1.5">
            <label className="text-sm font-semibold text-zinc-600 dark:text-zinc-400 flex items-center gap-2 ml-1">
              <Type className="w-4 h-4" /> Başlık
            </label>
            <input
              autoFocus
              type="text"
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              placeholder={type === 'expense' ? "Örn: Market Alışverişi" : "Örn: Maaş"}
              className="w-full bg-zinc-50 dark:bg-zinc-800/50 border border-zinc-200 dark:border-zinc-700 rounded-xl p-3.5 text-zinc-900 dark:text-zinc-100 placeholder:text-zinc-400 focus:ring-2 focus:ring-gold-500 focus:border-gold-500 transition-all outline-none"
              required
            />
          </div>

          <div className="grid grid-cols-2 gap-4">
            <div className="space-y-1.5">
              <label className="text-sm font-semibold text-zinc-600 dark:text-zinc-400 flex items-center gap-2 ml-1">
                <CreditCard className="w-4 h-4" /> Tutar (₺)
              </label>
              <input
                type="number"
                step="0.01"
                value={amount}
                onChange={(e) => setAmount(e.target.value)}
                placeholder="0.00"
                className="w-full bg-zinc-50 dark:bg-zinc-800/50 border border-zinc-200 dark:border-zinc-700 rounded-xl p-3.5 text-zinc-900 dark:text-zinc-100 placeholder:text-zinc-400 focus:ring-2 focus:ring-gold-500 focus:border-gold-500 transition-all outline-none"
                required
              />
            </div>
            <div className="space-y-1.5">
              <label className="text-sm font-semibold text-zinc-600 dark:text-zinc-400 flex items-center gap-2 ml-1">
                <Calendar className="w-4 h-4" /> Tarih
              </label>
              <input
                type="date"
                value={date}
                onChange={(e) => setDate(e.target.value)}
                className="w-full bg-zinc-50 dark:bg-zinc-800/50 border border-zinc-200 dark:border-zinc-700 rounded-xl p-3.5 text-zinc-900 dark:text-zinc-100 focus:ring-2 focus:ring-gold-500 focus:border-gold-500 transition-all outline-none"
                required
              />
            </div>
          </div>

          <div className="space-y-1.5">
            <label className="text-sm font-semibold text-zinc-600 dark:text-zinc-400 flex items-center gap-2 ml-1">
              <Tag className="w-4 h-4" /> Kategori
            </label>
            <div className="grid grid-cols-3 gap-2 max-h-40 overflow-y-auto pr-1 custom-scrollbar">
              {categories.map((cat) => (
                <button
                  key={cat.id}
                  type="button"
                  onClick={() => setCategoryId(cat.id)}
                  className={`py-2.5 px-2 rounded-xl text-xs font-bold transition-all border ${
                    categoryId === cat.id
                      ? 'bg-gold-600 border-gold-600 text-white shadow-md'
                      : 'bg-zinc-50 dark:bg-zinc-800/50 border-zinc-200 dark:border-zinc-700 text-zinc-600 dark:text-zinc-400 hover:border-gold-500/50'
                  }`}
                >
                  {cat.name}
                </button>
              ))}
            </div>
          </div>

          <button
            type="submit"
            className="w-full bg-gold-600 hover:bg-gold-700 text-white font-bold py-4 rounded-xl shadow-md transition-all flex items-center justify-center gap-2 mt-2"
          >
            <Plus className="w-5 h-5" /> {type === 'expense' ? 'Harcama Ekle' : 'Gelir Ekle'}
          </button>
        </form>
      </motion.div>
    </motion.div>
  );
}
