/// The base URL of the API this build talks to, given at build time with
/// `--dart-define=API_BASE_URL=https://…` (ADR-001, SEC-MOB-02): the only
/// value of the API the APK carries, and it is not a secret. It is empty
/// when the build defines none.
///
/// `DioApiClient` only accepts an absolute `https` URL (SEC-MOB-03).
const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
