import 'package:flutter/material.dart';

AppBar kitapPageBar(BuildContext context, String title) {
  final color = Theme.of(context).colorScheme.onSurface;
  return AppBar(
    automaticallyImplyLeading: false,
    toolbarHeight: 76,
    leadingWidth: 72,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: true,
    leading: Padding(
      padding: const EdgeInsets.only(left: 24),
      child: Center(
        child: SizedBox.square(
          dimension: 48,
          child: IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => Navigator.of(context).maybePop(),
            style: IconButton.styleFrom(
              foregroundColor: color,
              backgroundColor: color.withValues(alpha: .055),
              shape: CircleBorder(
                side: BorderSide(color: color.withValues(alpha: .10)),
              ),
              padding: EdgeInsets.zero,
            ),
            icon: const Icon(Icons.chevron_left_rounded, size: 28),
          ),
        ),
      ),
    ),
    actions: const [SizedBox(width: 72)],
    title: Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: color,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -.5,
      ),
    ),
  );
}
