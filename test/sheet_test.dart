import 'package:eureka/core/theme/ios_theme.dart';
import 'package:eureka/services/ad_filter.dart';
import 'package:eureka/services/article_reader.dart';
import 'package:eureka/services/profile_store.dart';
import 'package:eureka/views/profile/profile_view.dart';
import 'package:eureka/widgets/f1_logo.dart';
import 'package:eureka/widgets/floating_sheet.dart';
import 'package:eureka/widgets/hold_button.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('okuyucu Android ve iOS sonucunu çözer, bozuk yanıtta boş döner', () {
    const plain = '[{"h":true,"t":"Başlık"},{"h":false,"t":" Metin \\"a\\" "}]';
    const wrapped =
        r'"[{\"h\":true,\"t\":\"Başlık\"},{\"h\":false,\"t\":\" Metin \\\"a\\\" \"}]"';
    for (final raw in [plain, wrapped]) {
      expect(ArticleReader.parse(raw),
          [(heading: true, text: 'Başlık'), (heading: false, text: 'Metin "a"')]);
    }
    for (final raw in [null, 'null', '', '[]', '"[]"', 3]) {
      expect(ArticleReader.parse(raw), isEmpty);
    }
  });

  test('reklam ağları ayırt edilir, haber siteleri engellenmez', () {
    expect(AdFilter.isAd('https://securepubads.g.doubleclick.net/x.js'), isTrue);
    expect(AdFilter.isAd('https://cdn.taboola.com/a'), isTrue);
    expect(AdFilter.isAd('https://tr.motorsport.com/f1/?u=doubleclick.net'), isFalse);
    expect(AdFilter.isAd('about:blank'), isFalse);
  });

  group('profil sayfası', () {
    Future<void> open(WidgetTester t) async {
      SharedPreferences.setMockInitialValues({});
      t.view.physicalSize = const Size(360 * 3, 780 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(CupertinoApp(
        theme: AppIosTheme.themeFor(AppThemeMode.light),
        home: const CupertinoPageScaffold(
          child: Center(child: Row(children: [ProfileButton(), F1Logo()])),
        ),
      ));
      await t.tap(find.byType(ProfileButton));
      await t.pumpAndSettle();
      expect(find.byType(ProfileView), findsOneWidget);
      expect(t.takeException(), isNull);
    }

    testWidgets('başlıktan aşağı çekince kapanır, az çekince kapanmaz', (t) async {
      await open(t);
      await t.timedDrag(find.text('Hesap'), const Offset(0, 60),
          const Duration(seconds: 1));
      await t.pumpAndSettle();
      expect(find.byType(ProfileView), findsOneWidget);
      await t.timedDrag(find.text('Hesap'), const Offset(0, 420),
          const Duration(milliseconds: 600));
      await t.pumpAndSettle();
      expect(find.byType(ProfileView), findsNothing);
    });

    testWidgets('parmak basılıyken kapanırsa geri açılmaz', (t) async {
      await open(t);
      final press = await t.startGesture(t.getCenter(find.byType(HoldToConfirmTile)));
      await t.pump(const Duration(milliseconds: 200));
      closeFloatingSheet(t.element(find.byType(ProfileView)));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      await press.up();
      await t.pumpAndSettle();
      expect(find.byType(ProfileView), findsNothing);
    });

    testWidgets('içerikten aşağı çekince ve düğmeyle kapanır', (t) async {
      await open(t);
      await t.drag(find.text('Ayarlar'), const Offset(0, 400));
      await t.pumpAndSettle();
      expect(find.byType(ProfileView), findsNothing);
      await t.tap(find.byType(ProfileButton));
      await t.pumpAndSettle();
      await t.tap(find.text('Bitti'));
      await t.pumpAndSettle();
      expect(find.byType(ProfileView), findsNothing);
    });

    testWidgets('geri tuşu önce alt sayfayı, sonra paneli kapatır', (t) async {
      await open(t);
      await t.tap(find.byType(CupertinoListTile).first); // profil kartı
      await t.pumpAndSettle();
      expect(find.text('Profili Düzenle'), findsOneWidget);
      expect(find.text('Pist'), findsOneWidget); // favoriler burada
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('Profili Düzenle'), findsNothing);
      expect(find.byType(ProfileView), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.byType(ProfileView), findsNothing);
    });
  });
}
