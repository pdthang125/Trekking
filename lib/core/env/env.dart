/// Environment configuration
/// 
/// In production/development, use `--dart-define-from-file=.env`.
/// Never commit real keys to git.
class Env {
  Env._();

  // ─── Supabase ─────────────────────────────────────────────────────
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://YOUR_PROJECT_ID.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'your_supabase_anon_key_here',
  );

  // Optional key for development. Release builds accept session keys in chat.
  static const String groqApiKey = bool.fromEnvironment('dart.vm.product')
      ? ''
      : String.fromEnvironment('GROQ_API_KEY');
  static const String groqModel = String.fromEnvironment(
    'GROQ_MODEL',
    defaultValue: 'openai/gpt-oss-120b',
  );

  // ─── FastAPI Backend ──────────────────────────────────────────────
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000',
  );

  // ─── Feature Flags ────────────────────────────────────────────────
  static const bool enableOfflineMode = true;
  static const bool enableSpeech = true;
}
