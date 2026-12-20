import 'dart:async';

import 'package:flutter/material.dart';
import '../theme/civic_theme.dart';
import 'civic_components.dart';

/// Shared presentation for decisions, failures and transient acknowledgements.
class CivicAlert extends StatelessWidget {
  const CivicAlert._({
    required this.title,
    required this.message,
    required this.action,
    required this.cancel,
    required this.icon,
    required this.destructive,
  });

  final String title, message, action;
  final String? cancel;
  final IconData icon;
  final bool destructive;

  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    required String action,
    String? cancel = 'Annuler',
    IconData icon = Icons.info_outline_rounded,
    bool destructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierColor: Civic.ink.withValues(alpha: .55),
      animationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (_) => CivicAlert._(
        title: title,
        message: message,
        action: action,
        cancel: cancel,
        icon: icon,
        destructive: destructive,
      ),
    );
    return result == true;
  }

  static Future<void> error(BuildContext context, String message) async {
    await show(
      context,
      title: 'Action impossible',
      message: message,
      icon: Icons.error_outline_rounded,
      action: 'Fermer',
      cancel: null,
    );
  }

  // Keep only the most recent acknowledgement, including across route changes.
  static final _receipts = Expando<OverlayEntry>();

  static void success(BuildContext context, String message) {
    final overlay = Overlay.of(context, rootOverlay: true);
    void clear() {
      _receipts[overlay]
        ?..remove()
        ..dispose();
      _receipts[overlay] = null;
    }

    clear();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _Receipt(
        message: message,
        onDone: () {
          if (_receipts[overlay] == entry) clear();
        },
      ),
    );
    _receipts[overlay] = entry;
    overlay.insert(entry);
  }

  @override
  Widget build(BuildContext context) {
    final accent = destructive ? const Color(0xFFB51B32) : Civic.blue;
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      constraints: const BoxConstraints(maxWidth: 390),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Civic.radius),
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const CivicWordmark(size: 23),
                IconButton(
                  tooltip: 'Fermer la fenêtre',
                  onPressed: () => Navigator.pop(context, false),
                  icon: const Icon(Icons.close_rounded, color: Civic.muted),
                ),
              ],
            ),
            SizedBox(
              height: 86,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Positioned.fill(child: CivicHemicycle(fadeEdges: true)),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: CircleAvatar(
                      radius: 25,
                      backgroundColor: accent,
                      child: Icon(
                        destructive ? Icons.warning_amber_rounded : icon,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Semantics(
              header: true,
              namesRoute: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: Civic.heading(24),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                height: 1.5,
                color: Civic.muted,
              ),
            ),
            const SizedBox(height: 22),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 52),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                backgroundColor: accent,
                foregroundColor: Colors.white,
                textStyle: Civic.heading(16),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(action, textAlign: TextAlign.center),
            ),
            if (cancel != null) ...[
              const SizedBox(height: 4),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: Civic.muted,
                  textStyle: Civic.heading(15),
                ),
                onPressed: () => Navigator.pop(context, false),
                child: Text(cancel!, textAlign: TextAlign.center),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Receipt extends StatefulWidget {
  const _Receipt({required this.message, required this.onDone});
  final String message;
  final VoidCallback onDone;

  @override
  State<_Receipt> createState() => _ReceiptState();
}

class _ReceiptState extends State<_Receipt> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 2), widget.onDone);
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: SafeArea(
      minimum: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Material(
            color: Civic.ink,
            elevation: 8,
            borderRadius: BorderRadius.circular(20),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle_rounded, color: Civic.citron),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        widget.message,
                        style: Civic.heading(15, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
