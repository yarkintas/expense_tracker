import React, { useMemo } from 'react';
import { PieChart, Pie, Cell, ResponsiveContainer, Tooltip, Legend } from 'recharts';
import { Transaction, Category } from '../types';
import { motion } from 'motion/react';

interface SpendingChartProps {
  transactions: Transaction[];
  categories: Category[];
}

export default function SpendingChart({ transactions, categories }: SpendingChartProps) {
  const data = useMemo(() => {
    const categoryTotals: Record<string, number> = {};
    
    // Only chart expenses
    transactions.filter(t => t.type === 'expense').forEach(exp => {
      categoryTotals[exp.categoryId] = (categoryTotals[exp.categoryId] || 0) + exp.amount;
    });

    return categories
      .map(cat => {
        // Extract a hex color from the tailwind class for the chart
        const colorMap: Record<string, string> = {
          'orange': '#f97316',
          'blue': '#3b82f6',
          'purple': '#a855f7',
          'rose': '#f43f5e',
          'emerald': '#10b981',
          'zinc': '#71717a',
          'gold': '#b8860b',
          'teal': '#14b8a6',
        };
        const colorKey = Object.keys(colorMap).find(k => cat.color.includes(k)) || 'zinc';
        
        return {
          name: cat.name,
          value: categoryTotals[cat.id] || 0,
          color: colorMap[colorKey]
        };
      })
      .filter(item => item.value > 0);
  }, [transactions, categories]);

  if (data.length === 0) return null;

  return (
    <motion.div 
      initial={{ opacity: 0, scale: 0.95 }}
      animate={{ opacity: 1, scale: 1 }}
      className="bg-white dark:bg-zinc-800 p-6 rounded-2xl border border-zinc-200 dark:border-zinc-700 shadow-sm mb-8"
    >
      <h3 className="font-bold text-zinc-800 dark:text-zinc-100 mb-4">Harcama Dağılımı</h3>
      <div className="h-64 w-full">
        <ResponsiveContainer width="100%" height="100%">
          <PieChart>
            <Pie
              data={data}
              cx="50%"
              cy="50%"
              innerRadius={60}
              outerRadius={80}
              paddingAngle={5}
              dataKey="value"
              stroke="none"
            >
              {data.map((entry, index) => (
                <Cell key={`cell-${index}`} fill={entry.color} />
              ))}
            </Pie>
            <Tooltip 
              formatter={(value: number) => `₺${value.toLocaleString('tr-TR')}`}
              contentStyle={{ 
                borderRadius: '0.75rem', 
                border: 'none', 
                boxShadow: '0 10px 15px -3px rgb(0 0 0 / 0.1)',
                backgroundColor: 'rgba(24, 24, 27, 0.9)',
                color: '#fff'
              }}
              itemStyle={{ color: '#fff' }}
            />
            <Legend verticalAlign="bottom" height={36} wrapperStyle={{ fontSize: '12px' }}/>
          </PieChart>
        </ResponsiveContainer>
      </div>
    </motion.div>
  );
}
