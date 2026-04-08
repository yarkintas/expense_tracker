import React from 'react';
import { motion } from 'motion/react';
import * as Icons from 'lucide-react';
import { Transaction, Category } from '../types';

interface TransactionItemProps {
  transaction: Transaction;
  category: Category;
  onDelete: (id: string) => void;
}

const TransactionItem: React.FC<TransactionItemProps> = ({ transaction, category, onDelete }) => {
  const IconComponent = (Icons as any)[category.icon] || Icons.MoreHorizontal;
  const isIncome = transaction.type === 'income';

  return (
    <motion.div
      layout
      initial={{ opacity: 0, x: -20 }}
      animate={{ opacity: 1, x: 0 }}
      exit={{ opacity: 0, scale: 0.95 }}
      className="group bg-white dark:bg-zinc-800 p-4 rounded-2xl flex items-center justify-between border border-zinc-200 dark:border-zinc-700 hover:border-gold-500 dark:hover:border-gold-500 hover:shadow-sm transition-all duration-200"
    >
      <div className="flex items-center gap-4">
        <div className={`p-3 rounded-xl ${category.color}`}>
          <IconComponent className="w-5 h-5" />
        </div>
        <div>
          <h3 className="font-semibold text-zinc-800 dark:text-zinc-100">{transaction.title}</h3>
          <p className="text-xs text-zinc-500 dark:text-zinc-400 font-medium mt-0.5">
            {new Date(transaction.date).toLocaleDateString('tr-TR', { 
              day: 'numeric', 
              month: 'long' 
            })} • {category.name}
          </p>
        </div>
      </div>
      
      <div className="flex items-center gap-4">
        <span className={`font-bold ${isIncome ? 'text-emerald-600 dark:text-emerald-400' : 'text-zinc-900 dark:text-zinc-100'}`}>
          {isIncome ? '+' : '-'}₺{transaction.amount.toLocaleString('tr-TR', { minimumFractionDigits: 2 })}
        </span>
        <button
          onClick={() => onDelete(transaction.id)}
          className="p-2 text-zinc-400 hover:text-rose-500 dark:hover:text-rose-400 hover:bg-rose-50 dark:hover:bg-rose-900/20 transition-colors rounded-xl"
          aria-label="Sil"
        >
          <Icons.Trash2 className="w-4 h-4" />
        </button>
      </div>
    </motion.div>
  );
};

export default TransactionItem;

