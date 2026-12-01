import 'package:flutter/material.dart';

import '../constants/app_images.dart';
import '../../l10n/app_localizations.dart';

class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final name = AppLocalizations.of(context).appName;
    final theme = Theme.of(context);
    return Semantics(
      label: name,
      image: true,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            AppImages.wara2aLogo,
            height: compact ? 30 : 40,
            filterQuality: FilterQuality.high,
          ),
          const SizedBox(width: 8),
          Text(
            name,
            style:
                (compact
                        ? theme.textTheme.titleLarge
                        : theme.textTheme.headlineSmall)
                    ?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.primary,
                    ),
          ),
        ],
      ),
    );
  }
}
