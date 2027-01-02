/// Google Play sürümü mü? `--dart-define=STORE=play` ile derlenince true olur;
/// android/app/build.gradle.kts de aynı anahtarı okur.
///
/// Play kurallarına uymayan özellikler (güncelleme denetimi, tam metin okuyucu,
/// reklam engelleme, resmî F1 görselleri) bu sürümde kapalıdır.
const isPlayEdition = String.fromEnvironment('STORE') == 'play';

/// F-Droid sürümü mü? (`STORE=fdroid`) Güncellemeyi F-Droid haber verdiği için
/// GitHub denetimi kapalı başlar; isteyen ayarlardan açar.
const isFdroidEdition = String.fromEnvironment('STORE') == 'fdroid';

const playStoreUrl =
    'https://play.google.com/store/apps/details?id=io.github.sumire4.eureka';
