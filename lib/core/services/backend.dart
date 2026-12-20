import 'package:supabase_flutter/supabase_flutter.dart';

/// Whether the Supabase backend was configured at build time and initialised.
abstract final class Backend {
  static bool ready = false;

  static User? get user => ready ? Supabase.instance.client.auth.currentUser : null;
  static bool get signedIn => user != null;
}
