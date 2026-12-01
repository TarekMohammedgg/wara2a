import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/invoice_formatting.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../l10n/app_localizations.dart';
import '../models/invoice.dart';
import '../view_models/invoice_details_cubit.dart';

class InvoiceDetailsView extends StatelessWidget {
  const InvoiceDetailsView({required this.invoiceId, super.key});

  final int invoiceId;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<InvoiceDetailsCubit, InvoiceDetailsState>(
      builder: (context, state) {
        if (state.status == InvoiceDetailsStatus.loading ||
            state.status == InvoiceDetailsStatus.initial) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (state.invoice == null) {
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                onPressed: () => context.go('/'),
                icon: const Icon(Icons.arrow_forward_rounded),
              ),
            ),
            body: Center(child: Text(AppLocalizations.of(context).noResults)),
          );
        }
        return _LoadedInvoiceDetails(invoice: state.invoice!);
      },
    );
  }
}

class _LoadedInvoiceDetails extends StatelessWidget {
  const _LoadedInvoiceDetails({required this.invoice});

  final Invoice invoice;

  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.delete),
        content: Text(l10n.detailsTitle),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final deleted = await context.read<InvoiceDetailsCubit>().delete();
    if (deleted && context.mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final persisted = invoice.id > 0;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
          icon: const Icon(Icons.arrow_forward_rounded),
        ),
        title: Text(l10n.detailsTitle),
        actions: [
          if (persisted)
            IconButton(
              // Reload after editing: the route is reused, not rebuilt.
              onPressed: () async {
                final cubit = context.read<InvoiceDetailsCubit>();
                await context.push('/review?invoiceId=${invoice.id}');
                if (!cubit.isClosed) await cubit.load(invoice.id);
              },
              tooltip: l10n.edit,
              icon: const Icon(Icons.edit_outlined),
            ),
          if (persisted)
            IconButton(
              onPressed: () => _delete(context),
              tooltip: l10n.delete,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          _DetailsHero(invoice: invoice),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  invoice.merchant ?? '—',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              _StatusBadge(text: l10n.detailsStoredLocally),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _formatDate(invoice.purchaseDate),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 22),
          _SummaryCard(invoice: invoice),
          const SizedBox(height: 22),
          Text(l10n.products, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          ...invoice.items.map(
            (item) => DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Theme.of(context).dividerColor),
                ),
              ),
              child: _DetailProduct(
                name: item.name,
                meta: item.quantity == null
                    ? '—'
                    : formatQuantity(item.quantity!),
                price: _formatMoney(
                  item.lineTotalMinor ?? item.unitPriceMinor,
                  invoice.currencyCode,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            l10n.invoiceImage,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          _InvoiceImagePreview(invoice: invoice),
          const SizedBox(height: 22),
          PrimaryButton(
            label: l10n.scanAgain,
            icon: Icons.add_a_photo_rounded,
            onPressed: () => context.go('/'),
          ),
        ],
      ),
    );
  }
}

class _DetailsHero extends StatelessWidget {
  const _DetailsHero({required this.invoice});

  final Invoice invoice;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 116,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: SizedBox(
              width: 74,
              height: 80,
              child: _InvoiceFileImage(
                path: invoice.thumbnailPath ?? invoice.imagePath,
                fit: BoxFit.cover,
                fallbackIconSize: 28,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              invoice.invoiceNumber ?? '—',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const Icon(
            Icons.receipt_long_rounded,
            color: AppColors.blue,
            size: 32,
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.invoice});

  final Invoice invoice;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final warranty = _warrantyDisplay(context, l10n, invoice);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          children: [
            _DetailLine(
              label: l10n.total,
              value: _formatMoney(invoice.totalMinor, invoice.currencyCode),
              accent: true,
            ),
            _DetailLine(
              label: l10n.purchaseDate,
              value: _formatDate(invoice.purchaseDate),
            ),
            _DetailLine(
              label: l10n.invoiceNumber,
              value: invoice.invoiceNumber ?? '—',
            ),
            _DetailLine(
              label: l10n.warranty,
              value: warranty.value,
              subtitle: warranty.status,
              subtitleColor: warranty.statusColor,
              last: true,
            ),
          ],
        ),
      ),
    );
  }
}

({String value, String? status, Color? statusColor}) _warrantyDisplay(
  BuildContext context,
  AppLocalizations l10n,
  Invoice invoice,
) {
  final months = invoice.warrantyMonths;
  final endDate = invoice.warrantyEndDate;
  if (months == null && endDate == null) {
    return (value: '—', status: null, statusColor: null);
  }
  if (endDate == null) {
    return (
      value: l10n.warrantyMonthsLabel(months!),
      status: null,
      statusColor: null,
    );
  }
  final formattedEnd = _formatDate(endDate);
  final value = months == null
      ? l10n.warrantyEndsOn(formattedEnd)
      : l10n.warrantyMonthsWithEndDate(months, formattedEnd);
  final daysLeft = warrantyDaysLeft(endDate);
  final isActive = daysLeft >= 0;
  return (
    value: value,
    status: l10n.warrantyAlertStatus(daysLeft),
    statusColor: isActive
        ? AppColors.cyan
        : Theme.of(context).colorScheme.error,
  );
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({
    required this.label,
    required this.value,
    this.subtitle,
    this.subtitleColor,
    this.accent = false,
    this.last = false,
  });

  final String label;
  final String value;
  final String? subtitle;
  final Color? subtitleColor;
  final bool accent;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        border: last
            ? null
            : Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  value,
                  textAlign: TextAlign.end,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: accent ? AppColors.blue : null,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    textAlign: TextAlign.end,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: subtitleColor),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailProduct extends StatelessWidget {
  const _DetailProduct({
    required this.name,
    required this.meta,
    required this.price,
  });

  final String name;
  final String meta;
  final String price;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(meta, style: textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(price, style: textTheme.bodyLarge),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.softMint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: const Color(0xFF167A61),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _InvoiceImagePreview extends StatelessWidget {
  const _InvoiceImagePreview({required this.invoice});

  final Invoice invoice;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 220,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          _InvoiceFileImage(
            path: invoice.imagePath,
            fit: BoxFit.cover,
            fallbackIconSize: 54,
          ),
          Material(
            type: MaterialType.transparency,
            child: InkWell(onTap: () => _openFullImage(context)),
          ),
        ],
      ),
    );
  }

  Future<void> _openFullImage(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _FullScreenImageView(path: invoice.imagePath),
      ),
    );
  }
}

class _FullScreenImageView extends StatelessWidget {
  const _FullScreenImageView({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    final resolved = path.trim();
    final file = resolved.isEmpty ? null : File(resolved);
    final exists = file != null && file.existsSync();

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (exists)
            InteractiveViewer(
              minScale: 1,
              maxScale: 5,
              child: Center(
                child: Image.file(
                  file,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const _MissingFullImage(),
                ),
              ),
            )
          else
            const _MissingFullImage(),
          SafeArea(
            child: Align(
              alignment: AlignmentDirectional.topEnd,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black54,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MissingFullImage extends StatelessWidget {
  const _MissingFullImage();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.broken_image_outlined,
              size: 56,
              color: Colors.white70,
            ),
            const SizedBox(height: 12),
            Text(
              l10n.imageNotAvailable,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}

class _InvoiceFileImage extends StatelessWidget {
  const _InvoiceFileImage({
    required this.path,
    required this.fit,
    required this.fallbackIconSize,
  });

  final String? path;
  final BoxFit fit;
  final double fallbackIconSize;

  @override
  Widget build(BuildContext context) {
    final resolved = path?.trim() ?? '';
    final file = resolved.isEmpty ? null : File(resolved);
    if (file != null && file.existsSync()) {
      return Image.file(
        file,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, _, _) => _Fallback(iconSize: fallbackIconSize),
      );
    }
    return _Fallback(iconSize: fallbackIconSize);
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback({required this.iconSize});

  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: Center(
        child: Icon(
          Icons.receipt_long_rounded,
          size: iconSize,
          color: AppColors.blue,
        ),
      ),
    );
  }
}

String _formatMoney(int? minor, String? currency) {
  if (minor == null) return '—';
  final amount = minor / 100;
  final value = amount == amount.roundToDouble()
      ? amount.toStringAsFixed(0)
      : amount.toStringAsFixed(2);
  return currency == null || currency.isEmpty ? value : '$value $currency';
}

String _formatDate(DateTime? date) {
  if (date == null) return '—';
  return '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
