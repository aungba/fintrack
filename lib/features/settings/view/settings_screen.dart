import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/theme_bloc.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Text('Settings', style: theme.textTheme.headlineMedium),
              ),
            ),
          ),

          // Management section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text('MANAGEMENT',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(fontWeight: FontWeight.w600, letterSpacing: 1)),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : AppColors.lightCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                ),
                child: Column(
                  children: [
                    _SettingsTile(
                      icon: Icons.account_balance_wallet_rounded,
                      iconColor: AppColors.accountBank,
                      title: 'Accounts',
                      subtitle: 'Manage your financial accounts',
                      onTap: () => context.push('/accounts'),
                    ),
                    Divider(
                        height: 1,
                        indent: 56,
                        color: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder),
                    _SettingsTile(
                      icon: Icons.category_rounded,
                      iconColor: AppColors.accent,
                      title: 'Categories',
                      subtitle: 'Manage income & expense categories',
                      onTap: () => context.push('/categories'),
                    ),
                    Divider(
                        height: 1,
                        indent: 56,
                        color: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder),
                    _SettingsTile(
                      icon: Icons.pie_chart_rounded,
                      iconColor: AppColors.expense,
                      title: 'Budgets',
                      subtitle: 'Set spending limits by category',
                      onTap: () => context.push('/budgets'),
                    ),
                    Divider(
                        height: 1,
                        indent: 56,
                        color: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder),
                    _SettingsTile(
                      icon: Icons.flag_rounded,
                      iconColor: AppColors.income,
                      title: 'Savings Goals',
                      subtitle: 'Track progress toward targets',
                      onTap: () => context.push('/goals'),
                    ),
                    Divider(
                        height: 1,
                        indent: 56,
                        color: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder),
                    _SettingsTile(
                      icon: Icons.currency_exchange_rounded,
                      iconColor: AppColors.warning,
                      title: 'Currencies',
                      subtitle: 'Manage currencies & exchange rates',
                      onTap: () => context.push('/currencies'),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Appearance section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Text('APPEARANCE',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(fontWeight: FontWeight.w600, letterSpacing: 1)),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : AppColors.lightCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                ),
                child: BlocBuilder<ThemeBloc, ThemeState>(
                  builder: (context, themeState) {
                    return SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 4),
                      title: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.amber.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              themeState.isDark
                                  ? Icons.dark_mode_rounded
                                  : Icons.light_mode_rounded,
                              color: Colors.amber,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Text('Dark Mode'),
                        ],
                      ),
                      value: themeState.isDark,
                      onChanged: (_) =>
                          context.read<ThemeBloc>().add(ToggleTheme()),
                      activeColor: AppColors.primary,
                    );
                  },
                ),
              ),
            ),
          ),

          // Data section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Text('DATA',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(fontWeight: FontWeight.w600, letterSpacing: 1)),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : AppColors.lightCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                ),
                child: Column(
                  children: [
                    _SettingsTile(
                      icon: Icons.import_export_rounded,
                      iconColor: AppColors.income,
                      title: 'Export & Import',
                      subtitle: 'PDF, CSV, JSON export & data import',
                      onTap: () => context.push('/export-import'),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // About section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : AppColors.lightCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                ),
                child: _SettingsTile(
                  icon: Icons.info_outline_rounded,
                  iconColor: AppColors.primary,
                  title: 'About FinTrack',
                  subtitle: 'Version 1.0.0',
                  onTap: () {
                    showAboutDialog(
                      context: context,
                      applicationName: 'FinTrack',
                      applicationVersion: '1.0.0',
                      applicationLegalese: '© 2026 FinTrack',
                    );
                  },
                ),
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withOpacity(0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(title, style: theme.textTheme.titleSmall),
      subtitle: Text(subtitle, style: theme.textTheme.bodySmall),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: theme.textTheme.bodySmall?.color,
      ),
      onTap: onTap,
    );
  }
}
