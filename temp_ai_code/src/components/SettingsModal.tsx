import React, { useState } from 'react';
import { motion } from 'motion/react';
import { X, Plus, Trash2, Palette, Type, Moon, Sun, Monitor } from 'lucide-react';
import { Category, Theme } from '../types';

interface SettingsModalProps {
  categories: Category[];
  theme: Theme;
  onThemeChange: (theme: Theme) => void;
  onAddCategory: (category: Omit<Category, 'id'>) => void;
  onDeleteCategory: (id: string) => void;
  onClose: () => void;
}

const COLORS = [
  'bg-orange-100 text-orange-600 dark:bg-orange-900/30 dark:text-orange-400',
  'bg-blue-100 text-blue-600 dark:bg-blue-900/30 dark:text-blue-400',
  'bg-purple-100 text-purple-600 dark:bg-purple-900/30 dark:text-purple-400',
  'bg-rose-100 text-rose-600 dark:bg-rose-900/30 dark:text-rose-400',
  'bg-emerald-100 text-emerald-600 dark:bg-emerald-900/30 dark:text-emerald-400',
  'bg-zinc-100 text-zinc-600 dark:bg-zinc-800 dark:text-zinc-400',
  'bg-gold-100 text-gold-600 dark:bg-gold-900/30 dark:text-gold-400',
  'bg-teal-100 text-teal-600 dark:bg-teal-900/30 dark:text-teal-400',
];

export default function SettingsModal({ categories, theme, onThemeChange, onAddCategory, onDeleteCategory, onClose }: SettingsModalProps) {
  const [name, setName] = useState('');
  const [color, setColor] = useState(COLORS[0]);

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!name) return;
    onAddCategory({
      name,
      color,
      icon: 'Tag',
    });
    setName('');
  };

  return (
    <motion.div
      initial={{ opacity: 0 }}
      animate={{ opacity: 1 }}
      exit={{ opacity: 0 }}
      className="fixed inset-0 bg-zinc-900/60 backdrop-blur-sm z-50 flex items-center justify-center p-4 sm:p-0"
      onClick={onClose}
    >
      <motion.div
        initial={{ scale: 0.95, opacity: 0 }}
        animate={{ scale: 1, opacity: 1 }}
        exit={{ scale: 0.95, opacity: 0 }}
        className="bg-white dark:bg-zinc-900 w-full max-w-md rounded-[2rem] p-6 sm:p-8 shadow-2xl overflow-hidden relative border border-zinc-200 dark:border-zinc-800"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="flex items-center justify-between mb-6">
          <h2 className="text-2xl font-bold text-zinc-900 dark:text-zinc-100">Ayarlar</h2>
          <button
            onClick={onClose}
            className="p-2 bg-zinc-100 dark:bg-zinc-800 hover:bg-zinc-200 dark:hover:bg-zinc-700 text-zinc-500 dark:text-zinc-400 rounded-full transition-colors"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Theme Selection */}
        <div className="mb-8">
          <h3 className="text-sm font-semibold text-zinc-600 dark:text-zinc-400 mb-3">Görünüm</h3>
          <div className="grid grid-cols-3 gap-2">
            <button
              onClick={() => onThemeChange('light')}
              className={`flex flex-col items-center gap-2 p-3 rounded-xl border transition-all ${theme === 'light' ? 'border-gold-500 bg-gold-50 dark:bg-gold-900/20 text-gold-600 dark:text-gold-400' : 'border-zinc-200 dark:border-zinc-700 text-zinc-500 dark:text-zinc-400 hover:bg-zinc-50 dark:hover:bg-zinc-800'}`}
            >
              <Sun className="w-5 h-5" />
              <span className="text-xs font-bold">Açık</span>
            </button>
            <button
              onClick={() => onThemeChange('dark')}
              className={`flex flex-col items-center gap-2 p-3 rounded-xl border transition-all ${theme === 'dark' ? 'border-gold-500 bg-gold-50 dark:bg-gold-900/20 text-gold-600 dark:text-gold-400' : 'border-zinc-200 dark:border-zinc-700 text-zinc-500 dark:text-zinc-400 hover:bg-zinc-50 dark:hover:bg-zinc-800'}`}
            >
              <Moon className="w-5 h-5" />
              <span className="text-xs font-bold">Koyu</span>
            </button>
            <button
              onClick={() => onThemeChange('system')}
              className={`flex flex-col items-center gap-2 p-3 rounded-xl border transition-all ${theme === 'system' ? 'border-gold-500 bg-gold-50 dark:bg-gold-900/20 text-gold-600 dark:text-gold-400' : 'border-zinc-200 dark:border-zinc-700 text-zinc-500 dark:text-zinc-400 hover:bg-zinc-50 dark:hover:bg-zinc-800'}`}
            >
              <Monitor className="w-5 h-5" />
              <span className="text-xs font-bold">Sistem</span>
            </button>
          </div>
        </div>

        <div className="h-px w-full bg-zinc-200 dark:bg-zinc-800 mb-6" />

        <h3 className="text-sm font-semibold text-zinc-600 dark:text-zinc-400 mb-3">Kategoriler</h3>
        <form onSubmit={handleSubmit} className="space-y-4 mb-6">
          <div className="flex gap-2">
            <input
              type="text"
              value={name}
              onChange={(e) => setName(e.target.value)}
              placeholder="Yeni kategori..."
              className="flex-1 bg-zinc-50 dark:bg-zinc-800/50 border border-zinc-200 dark:border-zinc-700 rounded-xl p-3 text-sm text-zinc-900 dark:text-zinc-100 placeholder:text-zinc-400 focus:ring-2 focus:ring-gold-500 outline-none"
            />
            <button
              type="submit"
              className="bg-zinc-900 dark:bg-zinc-100 text-white dark:text-zinc-900 p-3 rounded-xl hover:bg-zinc-800 dark:hover:bg-white transition-colors"
            >
              <Plus className="w-5 h-5" />
            </button>
          </div>
          
          <div className="flex flex-wrap gap-2">
            {COLORS.map((c) => (
              <button
                key={c}
                type="button"
                onClick={() => setColor(c)}
                className={`w-6 h-6 rounded-full transition-all ${c.split(' ')[0]} ${
                  color === c ? 'ring-2 ring-offset-2 dark:ring-offset-zinc-900 ring-gold-500 scale-110' : ''
                }`}
              />
            ))}
          </div>
        </form>

        <div className="space-y-2 max-h-48 overflow-y-auto pr-2 custom-scrollbar">
          {categories.map((cat) => (
            <div
              key={cat.id}
              className="flex items-center justify-between p-3 bg-zinc-50 dark:bg-zinc-800/50 rounded-xl border border-zinc-100 dark:border-zinc-800"
            >
              <div className="flex items-center gap-3">
                <div className={`w-3 h-3 rounded-full ${cat.color.split(' ')[0]}`} />
                <span className="font-semibold text-sm text-zinc-700 dark:text-zinc-300">{cat.name}</span>
              </div>
              <button
                onClick={() => onDeleteCategory(cat.id)}
                className="p-1.5 text-zinc-400 hover:text-rose-500 dark:hover:text-rose-400 transition-colors"
                disabled={categories.length <= 1}
              >
                <Trash2 className="w-4 h-4" />
              </button>
            </div>
          ))}
        </div>
      </motion.div>
    </motion.div>
  );
}
