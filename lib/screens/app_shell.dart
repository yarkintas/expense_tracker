import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/transaction_model.dart';
import '../providers/expense_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/add_transaction_bottom_sheet.dart';
import 'budgets_screen.dart';
import 'home_screen.dart';
import 'management_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  bool _initialLockChecked = false;
  bool _isLocked = false;
  bool _isAuthenticating = false;
  String? _pendingQuickAction;
  ExpenseProvider? _boundProvider;

  static const List<Widget> _pages = [
    HomeScreen(),
    BudgetsScreen(),
    ManagementScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkInitialLaunchAction();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = context.read<ExpenseProvider>();
    if (!identical(_boundProvider, provider)) {
      _boundProvider?.androidPlatformService.setQuickActionListener(null);
      _boundProvider?.removeListener(_onProviderUpdated);
      _boundProvider = provider;
      provider.addListener(_onProviderUpdated);
      provider.androidPlatformService.setQuickActionListener(_handleQuickAction);
      _onProviderUpdated();
    }
  }

  void _onProviderUpdated() {
    final provider = _boundProvider;
    if (provider == null || !provider.isLoaded || _initialLockChecked) return;
    _initialLockChecked = true;
    if (provider.biometricLockEnabled) {
      if (mounted) {
        setState(() => _isLocked = true);
        unawaited(_promptUnlock());
      }
    } else if (_pendingQuickAction != null) {
      final action = _pendingQuickAction!;
      _pendingQuickAction = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _openQuickActionSheet(action);
      });
    }
  }

  Future<void> _checkInitialLaunchAction() async {
    if (!mounted) return;
    final provider = context.read<ExpenseProvider>();
    final action = await provider.androidPlatformService.consumeLaunchAction();
    if (action != null && mounted) {
      _handleQuickAction(action);
    }
  }

  void _handleQuickAction(String action) {
    if (!mounted) return;
    if (_isLocked || !(_boundProvider?.isLoaded ?? false)) {
      _pendingQuickAction = action;
      return;
    }
    _openQuickActionSheet(action);
  }

  void _openQuickActionSheet(String action) {
    if (!mounted) return;
    final initialType = action == 'quick_add_income'
        ? TransactionType.income
        : TransactionType.expense;
    setState(() => _selectedIndex = 0);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddTransactionBottomSheet(initialType: initialType),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    final provider = context.read<ExpenseProvider>();
    if (state == AppLifecycleState.resumed) {
      unawaited(provider.processDueRecurringRules());
      unawaited(provider.syncHomeWidget());
      if (provider.isLoaded &&
          provider.biometricLockEnabled &&
          !provider.consumeLockSuppression() &&
          !_isAuthenticating) {
        setState(() => _isLocked = true);
        unawaited(_promptUnlock());
      }
    }
  }

  Future<void> _promptUnlock() async {
    if (_isAuthenticating || !mounted) return;
    final provider = context.read<ExpenseProvider>();
    setState(() => _isAuthenticating = true);

    final available = await provider.biometricAuthService.isAvailable();
    if (!available) {
      if (mounted) {
        setState(() {
          _isAuthenticating = false;
          _isLocked = false;
        });
        _flushPendingQuickAction();
      }
      return;
    }

    final ok = await provider.biometricAuthService.authenticate(
      reason: 'Harcama Takibi kilidini açmak için doğrulayın',
    );
    if (!mounted) return;
    setState(() {
      _isAuthenticating = false;
      _isLocked = !ok;
    });
    if (ok) {
      _flushPendingQuickAction();
    }
  }

  void _flushPendingQuickAction() {
    final action = _pendingQuickAction;
    if (action == null) return;
    _pendingQuickAction = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _openQuickActionSheet(action);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _boundProvider?.androidPlatformService.setQuickActionListener(null);
    _boundProvider?.removeListener(_onProviderUpdated);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    if (_isLocked) {
      return _BiometricLockScreen(
        isAuthenticating: _isAuthenticating,
        onUnlockTap: _promptUnlock,
      );
    }

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: palette.border)),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) {
            setState(() => _selectedIndex = index);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.pie_chart_outline),
              selectedIcon: Icon(Icons.pie_chart),
              label: 'Özet',
            ),
            NavigationDestination(
              icon: Icon(Icons.track_changes_outlined),
              selectedIcon: Icon(Icons.track_changes),
              label: 'Bütçe',
            ),
            NavigationDestination(
              icon: Icon(Icons.tune_outlined),
              selectedIcon: Icon(Icons.tune),
              label: 'Yönetim',
            ),
          ],
        ),
      ),
    );
  }
}

class _BiometricLockScreen extends StatelessWidget {
  final bool isAuthenticating;
  final VoidCallback onUnlockTap;

  const _BiometricLockScreen({
    required this.isAuthenticating,
    required this.onUnlockTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: palette.heroBackground,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Icon(
                    Icons.fingerprint,
                    size: 46,
                    color: palette.heroIncome,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Harcama Takibi',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Devam etmek için parmak izi veya cihaz kilidinizi doğrulayın.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: palette.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 28),
                FilledButton.icon(
                  onPressed: isAuthenticating ? null : onUnlockTap,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.lock_open_outlined),
                  label: Text(
                    isAuthenticating ? 'Doğrulanıyor...' : 'Kilidi Aç',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
