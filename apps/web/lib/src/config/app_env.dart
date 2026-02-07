class AppEnv {
  const AppEnv._();

  static const firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY', defaultValue: 'dev-api-key');
  static const firebaseAppId = String.fromEnvironment('FIREBASE_APP_ID', defaultValue: '1:000000000000:web:dev');
  static const firebaseSenderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID', defaultValue: '000000000000');
  static const firebaseProjectId = String.fromEnvironment('FIREBASE_PROJECT_ID', defaultValue: 'uniffiti-dev');
  static const firebaseStorageBucket =
      String.fromEnvironment('FIREBASE_STORAGE_BUCKET', defaultValue: 'uniffiti-dev.appspot.com');
  static const firebaseAuthDomain =
      String.fromEnvironment('FIREBASE_AUTH_DOMAIN', defaultValue: 'uniffiti-dev.firebaseapp.com');

  static const mobileAppLink =
      String.fromEnvironment('MOBILE_APP_LINK', defaultValue: 'https://uniffiti.page.link/report');
}
