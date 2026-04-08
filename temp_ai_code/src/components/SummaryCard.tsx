import React from 'react';
import { motion } from 'motion/react';
import { Wallet, ArrowUpRight, ArrowDownRight } from 'lucide-react';

interface SummaryCardProps {
  balance: number;
  income: number;
  expense: number;
}

export default function SummaryCard({ balance, income, expense }: SummaryCardProps) {
  return (
    <motion.div
      initial={{ opacity: 0, y: 20 }}
      animate={{ opacity: 1, y: 0 }}
      className="bg-gold-600 dark:bg-gold-700 p-6 rounded-[2rem] text-white shadow-lg mb-8 border border-gold-500/20"
    >
      <div className="flex justify-between items-start mb-6">
        <div>
          <p className="text-gold-100 text-sm font-medium opacity-90">Toplam Bakiye</p>
          <h2 className="text-4xl font-bold mt-1 tracking-tight">
            ₺{balance.toLocaleString('tr-TR', { minimumFractionDigits: 2 })}
          </h2>
        </div>
        <div className="bg-white/10 p-3 rounded-2xl backdrop-blur-sm border border-white/10">
          <Wallet className="w-6 h-6 text-white" />
        </div>
      </div>
      
      <div className="grid grid-cols-2 gap-4">
        <div className="bg-black/10 p-4 rounded-2xl border border-white/5 flex items-center gap-3">
          <div className="bg-emerald-500/20 p-2 rounded-xl">
            <ArrowDownRight className="w-5 h-5 text-emerald-300" />
          </div>
          <div>
            <p className="text-xs text-gold-100 opacity-80">Gelir</p>
            <p className="font-semibold text-lg">₺{income.toLocaleString('tr-TR')}</p>
          </div>
        </div>
        <div className="bg-black/10 p-4 rounded-2xl border border-white/5 flex items-center gap-3">
          <div className="bg-rose-500/20 p-2 rounded-xl">
            <ArrowUpRight className="w-5 h-5 text-rose-300" />
          </div>
          <div>
            <p className="text-xs text-gold-100 opacity-80">Harcama</p>
            <p className="font-semibold text-lg">₺{expense.toLocaleString('tr-TR')}</p>
          </div>
        </div>
      </div>
    </motion.div>
  );
}
