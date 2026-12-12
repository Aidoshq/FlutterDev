import 'package:flutter/material.dart';

class KitapStartup extends StatefulWidget {
  const KitapStartup({super.key, required this.theme, required this.child});
  final ThemeData theme;
  final Widget child;

  @override
  State<KitapStartup> createState() => _KitapStartupState();
}

class _KitapStartupState extends State<KitapStartup> {
  late final Future<void> _opening;

  @override
  void initState() {
    super.initState();
    _opening = Future<void>.delayed(const Duration(milliseconds: 1400));
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _opening,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.done) {
        return widget.child;
      }
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: widget.theme,
        home: const Scaffold(
          backgroundColor: Color(0xFFFBFAF6),
          body: SafeArea(
            child: KitapRefreshLoading(message: 'A little more reading.'),
          ),
        ),
      );
    },
  );
}

class KitapRefreshLoading extends StatelessWidget {
  const KitapRefreshLoading({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: .86, end: 1),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
            builder: (context, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                color: const Color(0xFFB4CCC0),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                Icons.menu_book_rounded,
                size: 45,
                color: Color(0xFF151713),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'kitap.',
            style: TextStyle(
              fontSize: 42,
              fontWeight: FontWeight.w900,
              letterSpacing: -2,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 18),
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: Color(0xFF73947A),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    ),
  );
}

class KitapPhotoPreview extends StatelessWidget {
  const KitapPhotoPreview({super.key, required this.busy, required this.child});
  final bool busy;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      child,
      if (busy)
        Container(
          width: 88,
          height: 88,
          decoration: const BoxDecoration(
            color: Color(0x88000000),
            shape: BoxShape.circle,
          ),
          child: const Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Colors.white,
              ),
            ),
          ),
        ),
    ],
  );
}
