import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'pagination_footer.dart';

class WarehouseTable extends StatelessWidget {
  final List<String> headers;
  final List<Widget> rows;
  final bool loading;
  final String? error;
  final int page, total, pageSize;
  final ValueChanged<int> onPage;
  final VoidCallback onRetry;
  const WarehouseTable({
    super.key,
    required this.headers,
    required this.rows,
    required this.loading,
    this.error,
    required this.page,
    required this.total,
    required this.pageSize,
    required this.onPage,
    required this.onRetry,
    this.flexes,
  });
  final List<int>? flexes;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppTheme.background,
      border: Border.all(color: AppTheme.borderLight),
      borderRadius: BorderRadius.circular(12),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        if (loading) const LinearProgressIndicator(),
        if (error != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    error!,
                    style: const TextStyle(color: AppTheme.error),
                  ),
                ),
                TextButton(onPressed: onRetry, child: const Text('Thử lại')),
              ],
            ),
          ),
        LayoutBuilder(
          builder: (context, constraints) {
            final minimumWidth = headers.length * 112.0;
            final table = Column(
              children: [
                Container(
                  color: AppTheme.surface,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      for (var i = 0; i < headers.length; i++)
                        Expanded(
                          flex: flexes?[i] ?? 1,
                          child: Padding(
                            padding: i == headers.length - 1
                                ? EdgeInsets.zero
                                : const EdgeInsets.only(right: 16.0),
                            child: Text(
                              headers[i],
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                if (rows.isEmpty && !loading && error == null)
                  const Padding(
                    padding: EdgeInsets.all(48),
                    child: Text('Không có kết quả phù hợp'),
                  ),
                for (final row in rows) ...[row, const Divider(height: 1)],
              ],
            );
            if (constraints.maxWidth >= minimumWidth) return table;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(width: minimumWidth, child: table),
            );
          },
        ),
        PaginationFooter(
          currentPage: page,
          totalPages: total == 0 ? 1 : (total / pageSize).ceil(),
          totalElements: total,
          pageSize: pageSize,
          onPageChanged: onPage,
        ),
      ],
    ),
  );
}
