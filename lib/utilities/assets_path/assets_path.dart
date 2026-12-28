class ImagePath {
  ImagePath._();

  /// 600 px PNG – small & decodes instantly (the original 1312 px webp was
  /// slow to decode on the 3-second splash). Original kept as [logoHiRes].
  static const String logo = "assets/images/sipup_logo.png";
  static const String logoHiRes = "assets/images/sipup_logo.webp";
}
