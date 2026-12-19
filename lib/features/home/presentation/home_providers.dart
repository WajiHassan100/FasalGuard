import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Injectable clock provider for Home greeting, focus selection, and weather scene.
final homeNowProvider = Provider<DateTime Function()>((ref) => DateTime.now);
