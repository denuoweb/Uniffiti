class AppEnv {
  const AppEnv._();

  static const firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY', defaultValue: 'dev-api-key');
  static const firebaseAppId = String.fromEnvironment('FIREBASE_APP_ID', defaultValue: '1:000000000000:android:dev');
  static const firebaseSenderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID', defaultValue: '000000000000');
  static const firebaseProjectId = String.fromEnvironment('FIREBASE_PROJECT_ID', defaultValue: 'uniffiti-dev');
  static const firebaseStorageBucket =
      String.fromEnvironment('FIREBASE_STORAGE_BUCKET', defaultValue: 'uniffiti-dev.appspot.com');

  static const mobileEmailLinkUrl =
      String.fromEnvironment('MOBILE_EMAIL_LINK_URL', defaultValue: 'https://uniffiti.page.link/verify');
  static const androidApplicationId =
      String.fromEnvironment('ANDROID_APPLICATION_ID', defaultValue: 'com.uniffiti.mobile');
  static const iosBundleId = String.fromEnvironment('IOS_BUNDLE_ID', defaultValue: 'com.uniffiti.mobile');

  static const defaultUniversityId = String.fromEnvironment('DEFAULT_UNIVERSITY_ID', defaultValue: 'demo-u');
}
