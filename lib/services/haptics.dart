import 'dart:async';

import 'package:flutter/services.dart';

/// Tactile haptic patterns tuned for modern linear actuators (e.g. Pixel).
class AppHaptics {
  AppHaptics._();

  /// Crisp tick when crossing the swipe threshold or toggling a filter chip.
  static void tick() {
    unawaited(HapticFeedback.selectionClick());
  }

  /// Light dismissive tap when skipping a restaurant.
  static void skip() {
    unawaited(HapticFeedback.lightImpact());
  }

  /// Two-beat celebratory pulse when choosing a restaurant (swipe right).
  static void confirm() {
    unawaited(_confirmSequence());
  }

  static Future<void> _confirmSequence() async {
    await HapticFeedback.mediumImpact();
    await Future<void>.delayed(const Duration(milliseconds: 55));
    await HapticFeedback.heavyImpact();
  }

  /// Snap-back pulse when undoing a swipe.
  static void undo() {
    unawaited(_undoSequence());
  }

  static Future<void> _undoSequence() async {
    await HapticFeedback.mediumImpact();
    await Future<void>.delayed(const Duration(milliseconds: 40));
    await HapticFeedback.selectionClick();
  }

  /// Medium pulse for pull-to-refresh or applying filters.
  static void impact() {
    unawaited(HapticFeedback.mediumImpact());
  }
}
