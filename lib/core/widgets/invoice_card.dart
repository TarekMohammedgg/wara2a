import 'dart:io';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'invoice_card_data.dart';

class InvoiceCard extends StatelessWidget {
  const InvoiceCard({required this.invoice, this.onTap, super.key});

  final InvoiceCardData invoice;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              _Thumbnail(invoice: invoice),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      invoice.merchant,
                      style: textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      invoice.date,
                      style: textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    invoice.total,
                    style: textTheme.titleMedium?.copyWith(
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(invoice.currency, style: textTheme.bodySmall),
                ],
              ),
              const SizedBox(width: 2),
              Icon(
                Icons.chevron_left_rounded,
                color: AppColors.muted.withValues(alpha: 0.55),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The invoice photo, cropped to a small square; the receipt icon when the
/// photo is missing or unreadable.
class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.invoice});

  static const _size = 50.0;

  final InvoiceCardData invoice;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: _size,
      height: _size,
      color: Color(invoice.icon),
      child: Icon(Icons.receipt_long_rounded, color: Color(invoice.accent)),
    );
    final path = invoice.imagePath?.trim() ?? '';
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: path.isEmpty
          ? fallback
          : Image.file(
              File(path),
              width: _size,
              height: _size,
              fit: BoxFit.cover,
              // Decode at thumbnail size, not the full camera photo.
              cacheWidth: (_size * MediaQuery.devicePixelRatioOf(context))
                  .round(),
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}
