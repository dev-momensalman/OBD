/// Application asset paths actually referenced in production UI.
class AppAssets {
  AppAssets._();

  static const String _imagesPath = 'assets/images';
  static const String _soundsPath = 'assets/sounds';

  // Audio / Sound FX
  static const String carStartupSound = '$_soundsPath/car_startup.mp3';

  // Brand & Auth
  static const String appLogoMark = '$_imagesPath/app_logo_mark.png';
  static const String signinIllustration = '$_imagesPath/signin_raw1.png';
  static const String authHeaderAuraSvg = 'assets/icons/signin_icon_3.svg';

  // Onboarding Illustrations
  static const String onboarding1Illustration =
      '$_imagesPath/onboarding_1_illustration.png';
  static const String onboarding2Illustration =
      '$_imagesPath/onboarding_2_illustration.png';
  static const String onboarding3Illustration =
      '$_imagesPath/onboarding_3_illustration.png';

  // Cockpit Digital Instrument Cluster Skins
  static const String cockpitClusterSkin =
      '$_imagesPath/cockpit_cluster_skin.png';
  static const String cockpitClusterSkinLight =
      '$_imagesPath/cockpit_cluster_skin_light.png';
}
