import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_l10n.dart';
import '../theme/app_tokens.dart';

class AppPaginationBar extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final int startItem;
  final int endItem;
  final int totalItems;
  final ValueChanged<int> onPageChanged;
  final String? summaryText;

  const AppPaginationBar({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.startItem,
    required this.endItem,
    required this.totalItems,
    required this.onPageChanged,
    this.summaryText,
  });

  int get _safeTotalPages => totalPages > 0 ? totalPages : 1;

  int get _safeCurrentPage => currentPage.clamp(1, _safeTotalPages);

  List<int?> _visiblePages() {
    final safeTotal = _safeTotalPages;
    final safeCurrent = _safeCurrentPage;

    if (safeTotal <= 5) {
      return List<int?>.generate(safeTotal, (i) => i + 1);
    }

    final pages = <int>{
      1,
      safeTotal,
      (safeCurrent - 1).clamp(1, safeTotal),
      safeCurrent,
      (safeCurrent + 1).clamp(1, safeTotal),
    }.toList()
      ..sort();

    final result = <int?>[];
    for (var i = 0; i < pages.length; i++) {
      if (i > 0) {
        final prev = pages[i - 1];
        final curr = pages[i];
        if (curr - prev == 2) {
          result.add(prev + 1);
        } else if (curr - prev > 2) {
          result.add(null);
        }
      }
      result.add(pages[i]);
    }
    return result;
  }

  Future<void> _showGoToPageDialog(BuildContext context) async {
    final safeTotal = _safeTotalPages;
    final safeCurrent = _safeCurrentPage;
    final selectedPage = await showDialog<int>(
      context: context,
      builder: (dialogContext) => _GoToPageDialog(
        currentPage: safeCurrent,
        totalPages: safeTotal,
      ),
    );

    if (selectedPage != null && selectedPage != safeCurrent) {
      onPageChanged(selectedPage);
    }
  }

  Widget _buildNavIconButton({
    required BuildContext context,
    required String tooltip,
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    final colorScheme = context.colorScheme;
    final appColors = context.appColors;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          onTap: onPressed,
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(
              icon,
              size: 20,
              color: onPressed != null
                  ? colorScheme.onSurface
                  : appColors.textMuted.withValues(alpha: 0.4),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPageChip({
    required BuildContext context,
    required int page,
    required bool isSelected,
  }) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$page',
      child: Material(
        color: isSelected ? colorScheme.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          onTap: isSelected ? null : () => onPageChanged(page),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs + 2),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  '$page',
                  style: textTheme.labelLarge?.copyWith(
                    color: isSelected
                        ? colorScheme.onPrimary
                        : colorScheme.onSurface,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appColors = context.appColors;
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final safeTotal = _safeTotalPages;
    final safeCurrent = _safeCurrentPage;
    final visiblePages = _visiblePages();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(
        top: AppSpacing.md,
        bottom: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: appColors.subtleBorder, width: 1),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildNavIconButton(
                    context: context,
                    tooltip: context.l10n.firstPage,
                    icon: Icons.keyboard_double_arrow_left_rounded,
                    onPressed: safeCurrent > 1 ? () => onPageChanged(1) : null,
                  ),
                  _buildNavIconButton(
                    context: context,
                    tooltip: context.l10n.previousPage,
                    icon: Icons.chevron_left_rounded,
                    onPressed: safeCurrent > 1
                        ? () => onPageChanged(safeCurrent - 1)
                        : null,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  for (var i = 0; i < visiblePages.length; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.xs),
                    if (visiblePages[i] == null)
                      Tooltip(
                        message: context.l10n.goToPage,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          onTap: () => _showGoToPageDialog(context),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 28,
                              minHeight: 34,
                            ),
                            child: Center(
                              widthFactor: 1,
                              heightFactor: 1,
                              child: Text(
                                '...',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: appColors.textMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      _buildPageChip(
                        context: context,
                        page: visiblePages[i]!,
                        isSelected: visiblePages[i] == safeCurrent,
                      ),
                  ],
                  const SizedBox(width: AppSpacing.xs),
                  _buildNavIconButton(
                    context: context,
                    tooltip: context.l10n.nextPage,
                    icon: Icons.chevron_right_rounded,
                    onPressed: safeCurrent < safeTotal
                        ? () => onPageChanged(safeCurrent + 1)
                        : null,
                  ),
                  _buildNavIconButton(
                    context: context,
                    tooltip: context.l10n.lastPage,
                    icon: Icons.keyboard_double_arrow_right_rounded,
                    onPressed: safeCurrent < safeTotal
                        ? () => onPageChanged(safeTotal)
                        : null,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                summaryText ??
                    context.l10n.showingSongsRange(
                      startItem,
                      endItem,
                      totalItems,
                    ),
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: appColors.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Tooltip(
                message: context.l10n.goToPage,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  onTap: () => _showGoToPageDialog(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs + 2,
                      vertical: 3,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          context.l10n.pageOfTotal(safeCurrent, safeTotal),
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.edit_outlined,
                          size: 13,
                          color: appColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GoToPageDialog extends StatefulWidget {
  final int currentPage;
  final int totalPages;

  const _GoToPageDialog({
    required this.currentPage,
    required this.totalPages,
  });

  @override
  State<_GoToPageDialog> createState() => _GoToPageDialogState();
}

class _GoToPageDialogState extends State<_GoToPageDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '${widget.currentPage}');
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = int.tryParse(_controller.text.trim());
    if (parsed == null || parsed < 1 || parsed > widget.totalPages) {
      setState(() {
        _errorText = context.l10n.invalidPageNumber(widget.totalPages);
      });
      return;
    }
    Navigator.of(context).pop(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final appColors = context.appColors;
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    return AlertDialog(
      backgroundColor: appColors.cardSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: appColors.subtleBorder),
      ),
      title: Text(
        context.l10n.goToPage,
        style: textTheme.titleLarge,
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.done,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: textTheme.bodyLarge,
        decoration: InputDecoration(
          hintText: context.l10n.enterPageNumberHint(widget.totalPages),
          errorText: _errorText,
          filled: true,
          fillColor: appColors.inputFill,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            borderSide: BorderSide(color: appColors.subtleBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            borderSide: BorderSide(color: appColors.subtleBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            borderSide: BorderSide(color: colorScheme.primary),
          ),
        ),
        onChanged: (_) {
          if (_errorText != null) {
            setState(() => _errorText = null);
          }
        },
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            context.l10n.cancel,
            style: textTheme.labelLarge?.copyWith(color: appColors.textMuted),
          ),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(context.l10n.goToPage),
        ),
      ],
    );
  }
}
