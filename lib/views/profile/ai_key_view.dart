import 'package:flutter/cupertino.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/ai_settings.dart';
import '../../services/gemini_service.dart';
import '../../widgets/ios_glass_dialog.dart';
import '../../widgets/liquid_glass_list.dart';
import '../../core/lang.dart';

/// Kullanıcının kendi Gemini anahtarını girdiği ekran.
class AiKeyView extends StatefulWidget {
  const AiKeyView({super.key});

  @override
  State<AiKeyView> createState() => _AiKeyViewState();
}

class _AiKeyViewState extends State<AiKeyView> {
  final _ctrl = TextEditingController();
  bool _checking = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(() => setState(() => _error = null));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final key = _ctrl.text.trim();
    if (key.isEmpty || _checking) return;
    final nav = Navigator.of(context);
    setState(() {
      _checking = true;
      _error = null;
    });

    String? error;
    switch (await GeminiService.verifyKey(key)) {
      case KeyCheck.valid:
        try {
          await AiSettings.instance.saveKey(key);
        } catch (_) {
          error = tx('Anahtar cihazın güvenli deposuna yazılamadı.',
              'Could not save the key to the device\'s secure storage.');
        }
      case KeyCheck.invalid:
        error = tx('Bu anahtar geçerli değil. Eksiksiz kopyaladığınızdan emin olun.',
            'This key is not valid. Make sure you copied all of it.');
      case KeyCheck.unreachable:
        error = tx('Gemini\'ye ulaşılamadı. İnternet bağlantınızı kontrol edin.',
            'Could not reach Gemini. Check your internet connection.');
    }

    if (!mounted) return;
    if (error == null) {
      nav.pop();
    } else {
      setState(() {
        _checking = false;
        _error = error;
      });
    }
  }

  void _remove() {
    final nav = Navigator.of(context);
    showIosGlassDialog(
      context: context,
      title: tx('Anahtar Silinsin mi?', 'Delete Key?'),
      message: tx('Gemini analizleri kapanır. Anahtarı istediğinizde yeniden girebilirsiniz.',
          'Gemini analysis will turn off. You can enter the key again at any time.'),
      confirmText: tx('Sil', 'Delete'),
      isDestructive: true,
      onConfirm: () async {
        await AiSettings.instance.removeKey();
        if (mounted) nav.pop();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ai = AiSettings.instance;
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(tx('Gemini API Anahtarı', 'Gemini API Key')),
        previousPageTitle: tx('Ayarlar', 'Settings'),
        trailing: _checking
            ? const CupertinoActivityIndicator()
            : CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: _ctrl.text.trim().isEmpty ? null : _save,
                child: Text(tx('Kaydet', 'Save'),
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(top: 12, bottom: 40),
          children: [
            IosGlassSection(
              header: ai.hasKey ? tx('Kayıtlı: ${ai.maskedKey}', 'Saved: ${ai.maskedKey}') : tx('Anahtarınız', 'Your Key'),
              footer: _error ??
                  tx('Anahtar yalnızca bu cihazın güvenli deposunda saklanır ve yalnızca '
                      'Google\'a gönderilir. Yedek dosyasına eklenmez. Kullanım, kendi '
                      'Google hesabınızın kotasından düşer.',
                      'The key is kept only in this device\'s secure storage and sent only to Google. It is not added to backups. Usage counts towards your own Google account\'s quota.'),
              children: [
                CupertinoTextField(
                  controller: _ctrl,
                  placeholder: ai.hasKey ? tx('Yeni anahtar girin', 'Enter a new key') : 'AIza…',
                  autofocus: !ai.hasKey,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _save(),
                  clearButtonMode: OverlayVisibilityMode.editing,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: null,
                  style: TextStyle(
                    fontSize: 17,
                    color: CupertinoColors.label.resolveFrom(context),
                  ),
                ),
              ],
            ),
            IosGlassSection(
              children: [
                IosGlassTile(
                  title: tx('Anahtar Al', 'Get a Key'),
                  subtitle: tx('Google AI Studio\'yu açar', 'Opens Google AI Studio'),
                  onTap: () => launchUrl(
                    Uri.parse('https://aistudio.google.com/apikey'),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
                if (ai.hasKey)
                  IosGlassTile(
                    title: tx('Anahtarı Sil', 'Delete Key'),
                    onTap: _remove,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
