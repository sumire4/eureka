import 'package:eureka/core/theme/ios_theme.dart';
import 'package:eureka/models/news_model.dart';
import 'package:eureka/services/ai_settings.dart';
import 'package:eureka/services/profile_store.dart';
import 'package:eureka/views/news/news_detail_view.dart';
import 'package:eureka/views/profile/ai_key_view.dart';
import 'package:eureka/views/profile/edit_profile_view.dart';
import 'package:eureka/views/profile/profile_view.dart';
import 'package:eureka/views/profile/settings_view.dart';
import 'package:eureka/views/profile/transfer_view.dart';
import 'package:eureka/widgets/ios27_switch.dart';
import 'package:eureka/widgets/liquid_bottom_bar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget app(Widget home, {AppThemeMode mode = AppThemeMode.light}) =>
    CupertinoApp(theme: AppIosTheme.themeFor(mode), home: home);

void phone(WidgetTester t) {
  t.view.physicalSize = const Size(390 * 3, 844 * 3);
  t.view.devicePixelRatio = 3;
  t.view.padding = const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
  addTearDown(t.view.reset);
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'settings.autoUpdateCheck': false});
    FlutterSecureStorage.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
        appName: 'Eureka', packageName: 'x', version: '1.1.1',
        buildNumber: '2', buildSignature: '');
    await AiSettings.instance.load();
  });

  final item = NewsItem(
      title: 'Haber başlığı',
      description: 'Metin ' * 60,
      link: 'https://tr.motorsport.com/x',
      pubDate: '31 Ara 2026');

  testWidgets('haber görseli üst barın altında kalmaz', (t) async {
    phone(t);
    await t.pumpWidget(app(NewsDetailView(allNews: [item], initialIndex: 0)));
    final bar = t.getBottomLeft(find.byType(CupertinoNavigationBar)).dy;
    final image = t.getTopLeft(find.byIcon(CupertinoIcons.photo)).dy;
    expect(bar, greaterThan(59));
    // Yer tutucu 230 yüksekliğinde, simge ortada.
    expect(image - (230 - 54) / 2, greaterThanOrEqualTo(bar));
  });

  testWidgets('haber detayı koyu modu izler ve düğmeyle değişir', (t) async {
    phone(t);
    await t.pumpWidget(app(NewsDetailView(allNews: [item], initialIndex: 0),
        mode: AppThemeMode.dark));
    Color titleColor() => t.widget<Text>(find.text('Haber başlığı')).style!.color!;
    expect(titleColor(), CupertinoColors.white);
    await t.tap(find.byIcon(CupertinoIcons.sun_max_fill));
    await t.pump();
    expect(titleColor(), CupertinoColors.black);
  });

  testWidgets('Gemini varsayılan kapalı; switch anahtar ister', (t) async {
    phone(t);
    expect(AiSettings.instance.active, isFalse);
    await t.pumpWidget(app(const SettingsView()));
    await t.pump();
    await t.scrollUntilVisible(find.text('Gemini Analizleri'), 200,
        scrollable: find.byType(Scrollable).first);
    await t.pump();
    final row = find.ancestor(
        of: find.text('Gemini Analizleri'), matching: find.byType(CupertinoListTile));
    final sw = find.descendant(of: row, matching: find.byType(Ios27Switch));
    expect(t.widget<Ios27Switch>(sw).value, isFalse);
    await t.tap(sw);
    await t.pumpAndSettle();
    expect(find.byType(AiKeyView), findsOneWidget);
    expect(AiSettings.instance.active, isFalse);
  });

  test('anahtar girilince açılır, silinince kapanır', () async {
    final ai = AiSettings.instance;
    await ai.saveKey('AIzaTest1234');
    expect(ai.active, isTrue);
    expect(ai.maskedKey, '••••1234');
    await ai.setEnabled(false);
    expect(ai.active, isFalse);
    await ai.load(); // yeniden başlatma: anahtar durur, özellik kapalı
    expect(ai.hasKey, isTrue);
    expect(ai.active, isFalse);
    await ai.removeKey();
    expect(ai.hasKey, isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().any((k) => '${prefs.get(k)}'.contains('AIza')), isFalse);
  });

  testWidgets('favori pilot aramayla seçilir', (t) async {
    phone(t);
    await t.pumpWidget(app(const EditProfileView()));
    await t.tap(find.text('Pilot'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(CupertinoSearchTextField), 'hakkinen');
    await t.pumpAndSettle();
    await t.tap(find.text('Mika Häkkinen'));
    await t.pumpAndSettle();
    expect(ProfileStore.instance.favoriteDriver, 'Mika Häkkinen');
    expect(find.text('Mika Häkkinen'), findsOneWidget);
  });

  for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
    testWidgets('profil, ayarlar ve aktarma taşmadan çizilir (${mode.name})',
        (t) async {
      phone(t);
      for (final page in const [ProfileView(), SettingsView(), TransferView()]) {
        await t.pumpWidget(app(page, mode: mode));
        await t.pump(const Duration(milliseconds: 300));
        expect(t.takeException(), isNull);
      }
    });
  }

  testWidgets('alt bar yalnızca ikon gösterir, küçülürken taşmaz', (t) async {
    phone(t);
    Widget bar(bool compact) => app(Align(
          alignment: Alignment.bottomCenter,
          child: LiquidPillBottomBar(
            currentIndex: 0,
            isCompact: compact,
            onTap: (_) {},
            items: [
              for (final l in ['Haberler', 'Sıralama', 'Eureka YZ'])
                LiquidBottomBarItem(
                    icon: CupertinoIcons.news,
                    activeIcon: CupertinoIcons.news_solid,
                    label: l),
            ],
          ),
        ));
    await t.pumpWidget(bar(false));
    expect(find.text('Haberler'), findsNothing);
    double height() => t
        .getSize(find
            .descendant(
                of: find.byType(LiquidPillBottomBar),
                matching: find.byType(AnimatedContainer))
            .first)
        .height;
    expect(height(), 62);
    await t.pumpWidget(bar(true));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 30));
      expect(t.takeException(), isNull);
    }
    expect(height(), 52);
  });
}
