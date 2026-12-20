import 'package:material_ui/material_ui.dart';

/// FluentMe design tokens, taken from the product mockups.
abstract final class AppColors {
  static const navy = Color(0xFF0E2A5E);
  static const navyLight = Color(0xFF1B3F86);
  static const blue = Color(0xFF1E6FF2);
  static const amber = Color(0xFFF5A623);

  // Academies
  static const english = Color(0xFF1F9D57);
  static const chinese = Color(0xFFE0442B);

  // Skills
  static const speaking = Color(0xFF22A55B);
  static const listening = Color(0xFF2F80ED);
  static const reading = Color(0xFF8E5BE8);
  static const writing = Color(0xFF7B4FE0);
  static const vocabulary = Color(0xFFF2A516);

  // Feedback
  static const success = Color(0xFF1F9D57);
  static const error = Color(0xFFD93A3A);

  // Surfaces
  static const bgLight = Color(0xFFF3F7FD);
  static const bgDark = Color(0xFF0A1222);
  static const cardDark = Color(0xFF142039);

  // Score provenance
  static const objective = Color(0xFF2F80ED);
  static const aiEstimate = Color(0xFF7B4FE0);
  static const official = Color(0xFFB7791F);
}
