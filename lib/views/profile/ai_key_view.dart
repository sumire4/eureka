import 'package:flutter/cupertino.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/ai_settings.dart';
import '../../services/gemini_service.dart';
import '../../widgets/ios_glass_dialog.dart';
import '../../widgets/liquid_glass_list.dart';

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
          error = 'Anahtar cihazın güvenli deposuna yazılamadı.';
        }
      case KeyCheck.invalid:
        error = 'Bu anahtar geçerli değil. Eksiksiz kopyaladığınızdan emin olun.';
      case KeyCheck.unreachable:
        error = 'Gemini\'ye ulaşılamadı. İnternet bağlantınızı kontrol edin.';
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
      title: 'Anahtar Silinsin mi?',
      message: 'Gemini analizleri kapanır. Anahtarı istediğinizde yeniden girebilirsiniz.',
      confirmText: 'Sil',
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
        middle: const Text('Gemini API Anahtarı'),
        previousPageTitle: 'Ayarlar',
        trailing: _checking
            ? const CupertinoActivityIndicator()
            : CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: _ctrl.text.trim().isEmpty ? null : _save,
                child: const Text('Kaydet',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(top: 12, bottom: 40),
          children: [
            IosGlassSection(
              header: ai.hasKey ? 'Kayıtlı: ${ai.maskedKey}' : 'Anahtarınız',
              footer: _error ??
                  'Anahtar yalnızca bu cihazın güvenli deposunda saklanır ve yalnızca '
                      'Google\'a gönderilir. Yedek dosyasına eklenmez. Kullanım, kendi '
                      'Google hesabınızın kotasından düşer.',
              children: [
                CupertinoTextField(
                  controller: _ctrl,
                  placeholder: ai.hasKey ? 'Yeni anahtar girin' : 'AIza…',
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
                  icon: CupertinoIcons.link,
                  iconColor: CupertinoColors.systemBlue,
                  title: 'Anahtar Al',
                  subtitle: 'Google AI Studio\'yu açar',
                  onTap: () => launchUrl(
                    Uri.parse('https://aistudio.google.com/apikey'),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
                if (ai.hasKey)
                  IosGlassTile(
                    icon: CupertinoIcons.trash_fill,
                    iconColor: CupertinoColors.destructiveRed,
                    title: 'Anahtarı Sil',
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
