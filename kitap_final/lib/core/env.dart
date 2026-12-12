class Env {
  static const useFakes = bool.fromEnvironment('USE_FAKES');
  static const host = String.fromEnvironment(
    'API_HOST',
    defaultValue: 'http://127.0.0.1:8765',
  );
  static const name = useFakes ? 'fake' : 'local mock';
}
