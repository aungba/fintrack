
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/services/export_service.dart';
import '../../../data/database/app_database.dart';

class ExportImportScreen extends StatefulWidget {
  const ExportImportScreen({super.key});

  @override
  State<ExportImportScreen> createState() => _ExportImportScreenState();
}

class _ExportImportScreenState extends State<ExportImportScreen> {
  bool _isExporting = false;
  String? _lastExportPath;

  // Date range filter
  DateTime? _startDate;
  DateTime? _endDate;

  late ExportService _exportService;

  @override
  void initState() {
    super.initState();
    _exportService = ExportService(database: context.read<AppDatabase>());
    // Default to current month
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month, 1);
    _endDate = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Export & Import'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Date range selector
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : AppColors.lightCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.date_range_rounded,
                        color: AppColors.primary, size: 20),
                    const SizedBox(width: 8),
                    Text('Date Range',
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _DateButton(
                        label: 'From',
                        date: _startDate,
                        isDark: isDark,
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: _startDate ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now(),
                          );
                          if (date != null) {
                            setState(() => _startDate = date);
                          }
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Icon(Icons.arrow_forward_rounded,
                          color: theme.textTheme.bodySmall?.color, size: 16),
                    ),
                    Expanded(
                      child: _DateButton(
                        label: 'To',
                        date: _endDate,
                        isDark: isDark,
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: _endDate ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate:
                                DateTime.now().add(const Duration(days: 1)),
                          );
                          if (date != null) {
                            setState(() => _endDate = DateTime(
                                date.year, date.month, date.day, 23, 59, 59));
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Quick presets
                Wrap(
                  spacing: 8,
                  children: [
                    _PresetChip(
                      label: 'This Month',
                      onTap: () {
                        final now = DateTime.now();
                        setState(() {
                          _startDate = DateTime(now.year, now.month, 1);
                          _endDate =
                              DateTime(now.year, now.month + 1, 0, 23, 59, 59);
                        });
                      },
                    ),
                    _PresetChip(
                      label: 'Last 3 Months',
                      onTap: () {
                        final now = DateTime.now();
                        setState(() {
                          _startDate = DateTime(now.year, now.month - 2, 1);
                          _endDate =
                              DateTime(now.year, now.month + 1, 0, 23, 59, 59);
                        });
                      },
                    ),
                    _PresetChip(
                      label: 'This Year',
                      onTap: () {
                        final now = DateTime.now();
                        setState(() {
                          _startDate = DateTime(now.year, 1, 1);
                          _endDate = DateTime(now.year, 12, 31, 23, 59, 59);
                        });
                      },
                    ),
                    _PresetChip(
                      label: 'All Time',
                      onTap: () {
                        setState(() {
                          _startDate = null;
                          _endDate = null;
                        });
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Export section
          Text(
            'EXPORT',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 12),

          Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : AppColors.lightCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              ),
            ),
            child: Column(
              children: [
                _ExportTile(
                  icon: Icons.picture_as_pdf_rounded,
                  iconColor: const Color(0xFFE53935),
                  title: 'Export as PDF',
                  subtitle: 'Payslip-style financial statement',
                  isLoading: _isExporting,
                  onTap: () => _export('pdf'),
                ),
                Divider(
                  height: 1,
                  indent: 56,
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
                _ExportTile(
                  icon: Icons.table_chart_rounded,
                  iconColor: const Color(0xFF43A047),
                  title: 'Export as CSV',
                  subtitle: 'Spreadsheet compatible format',
                  isLoading: _isExporting,
                  onTap: () => _export('csv'),
                ),
                Divider(
                  height: 1,
                  indent: 56,
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
                _ExportTile(
                  icon: Icons.data_object_rounded,
                  iconColor: const Color(0xFFFF8F00),
                  title: 'Export as JSON',
                  subtitle: 'Full data backup with all details',
                  isLoading: _isExporting,
                  onTap: () => _export('json'),
                ),
              ],
            ),
          ),

          // Last export info
          if (_lastExportPath != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.income.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.income.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_rounded,
                      color: AppColors.income, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Exported successfully!',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.income,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      _exportService.shareFile(_lastExportPath!);
                    },
                    child: const Text('Share'),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 24),

          // Import section
          Text(
            'IMPORT',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 12),

          Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : AppColors.lightCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              ),
            ),
            child: Column(
              children: [
                _ExportTile(
                  icon: Icons.file_download_outlined,
                  iconColor: AppColors.transfer,
                  title: 'Import from CSV',
                  subtitle: 'Import transactions from a CSV file',
                  isLoading: false,
                  onTap: () {
                    _showImportInfo('CSV');
                  },
                ),
                Divider(
                  height: 1,
                  indent: 56,
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
                _ExportTile(
                  icon: Icons.file_download_outlined,
                  iconColor: AppColors.warning,
                  title: 'Import from JSON',
                  subtitle: 'Restore from a FinTrack backup',
                  isLoading: false,
                  onTap: () {
                    _showImportInfo('JSON');
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Tip
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : AppColors.lightBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lightbulb_outline_rounded,
                    size: 20, color: AppColors.warning),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Tip: Use JSON export for full backups. PDF exports create '
                    'professional financial statements you can print or share.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Future<void> _export(String format) async {
    setState(() => _isExporting = true);

    try {
      String path;
      switch (format) {
        case 'pdf':
          path = await _exportService.exportToPDF(
            startDate: _startDate,
            endDate: _endDate,
          );
          break;
        case 'csv':
          path = await _exportService.exportToCSV(
            startDate: _startDate,
            endDate: _endDate,
          );
          break;
        case 'json':
          path = await _exportService.exportToJSON(
            startDate: _startDate,
            endDate: _endDate,
          );
          break;
        default:
          return;
      }

      setState(() {
        _isExporting = false;
        _lastExportPath = path;
      });

      if (mounted) {
        _showExportOptions(path);
      }
    } catch (e) {
      setState(() => _isExporting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: ${e.toString()}')),
        );
      }
    }
  }

  void _showExportOptions(String filePath) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppColors.darkCard : AppColors.lightCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                'Export Successful!',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'What would you like to do with the file?',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 20),

              // Save to Device button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    try {
                      final savedPath =
                          await _exportService.saveToDownloads(filePath);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Saved to: $savedPath'),
                            backgroundColor: AppColors.income,
                            duration: const Duration(seconds: 3),
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Save failed: ${e.toString()}'),
                            backgroundColor: AppColors.expense,
                          ),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.download_rounded),
                  label: const Text('Save to Device'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Share button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _exportService.shareFile(filePath);
                  },
                  icon: const Icon(Icons.share_rounded),
                  label: const Text('Share'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: BorderSide(
                      color: AppColors.primary.withValues(alpha: 0.5),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _showImportInfo(String format) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Import from $format'),
        content: Text(
          'To import data:\n\n'
          '1. Export your data from another device using the "$format Export" feature.\n'
          '2. Transfer the file to this device.\n'
          '3. Open the file with FinTrack.\n\n'
          'Note: Import will add new transactions without deleting existing ones.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}

class _DateButton extends StatelessWidget {
  final String label;
  final DateTime? date;
  final bool isDark;
  final VoidCallback onTap;

  const _DateButton({
    required this.label,
    required this.date,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.lightBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: theme.textTheme.bodySmall?.copyWith(fontSize: 10)),
            const SizedBox(height: 2),
            Text(
              date != null
                  ? DateFormat.yMMMd().format(date!)
                  : 'All time',
              style: theme.textTheme.titleSmall?.copyWith(fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _PresetChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 11)),
      onPressed: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _ExportTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool isLoading;
  final VoidCallback onTap;

  const _ExportTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.isLoading,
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
          color: iconColor.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(title, style: theme.textTheme.titleSmall),
      subtitle: Text(subtitle, style: theme.textTheme.bodySmall),
      trailing: isLoading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(Icons.chevron_right_rounded,
              color: theme.textTheme.bodySmall?.color),
      onTap: isLoading ? null : onTap,
    );
  }
}
