import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/transaction_model.dart';
import '../models/category_model.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../utils/translations.dart';

class TransactionItem extends StatelessWidget {
  final TransactionModel transaction;
  final CategoryModel category;

  const TransactionItem({
    super.key,
    required this.transaction,
    required this.category,
  });

  String _getSymbol(String currencyCode) {
    const symbols = {'TRY': '₺', 'USD': '\$', 'EUR': '€', 'GBP': '£'};
    return symbols[currencyCode] ?? currencyCode;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final globalCurrency = provider.globalCurrency;
    
    final convertedAmount = provider.convert(transaction.amount, transaction.currency, globalCurrency);
    final isExpense = transaction.type == TransactionType.expense;
    
    final globalFormatter = NumberFormat.currency(symbol: _getSymbol(globalCurrency), decimalDigits: 2);
    final originalFormatter = NumberFormat.currency(symbol: _getSymbol(transaction.currency), decimalDigits: 2);
    
    final needsOriginalDisplay = transaction.currency != globalCurrency;
    
    return Dismissible(
      key: Key(transaction.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) {
        context.read<ExpenseProvider>().deleteTransaction(transaction.id);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.5)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: category.color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(category.icon, color: category.color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    Translations.t(provider.language, transaction.title),
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    Translations.t(provider.language, category.name),
                    style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 12),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${isExpense ? '-' : '+'}${globalFormatter.format(convertedAmount)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: isExpense ? Colors.red : Colors.green,
                  ),
                ),
                if (needsOriginalDisplay) ...[
                  const SizedBox(height: 2),
                  Text(
                    '(${originalFormatter.format(transaction.amount)})',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  DateFormat('dd MMM yyyy HH:mm', provider.language).format(transaction.date),
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}
