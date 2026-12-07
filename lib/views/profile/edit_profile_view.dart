import 'package:flutter/cupertino.dart';

import '../../data/f1_grid.dart';
import '../../services/profile_store.dart';
import '../../widgets/ios_glass_dialog.dart';
import '../../widgets/liquid_glass_list.dart';
import 'profile_view.dart' show ProfileAvatar, ValueTrailing;

/// iOS Kişiler "Düzenle" ekranı tarzı modal: Vazgeç / Bitti.
class EditProfileView extends StatefulWidget {
  const EditProfileView({super.key});

  @override
  State<EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<EditProfileView> {
  final _store = ProfileStore.instance;
  late final TextEditingController _nameCtrl;
  late String _team;
  late String _driver;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: _store.name)
      ..addListener(() => setState(() {}));
    _team = _store.favoriteTeam;
    _driver = _store.favoriteDriver;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  bool get _isDirty =>
      _nameCtrl.text.trim() != _store.name ||
          _team != _store.favoriteTeam ||
          _driver != _store.favoriteDriver;

  bool get _canSave => _nameCtrl.text.trim().isNotEmpty && _isDirty;

  String get _previewInitial {
    final t = _nameCtrl.text.trim();
    if (t.isEmpty) return '?';
    final f = t.substring(0, 1);
    if (f == 'i') return 'İ';
    if (f == 'ı') return 'I';
    return f.toUpperCase();
  }

  Future<void> _save() async {
    await _store.updateProfile(
      name: _nameCtrl.text,
      team: _team,
      driver: _driver,
    );
    if (mounted) Navigator.of(context).pop();
  }

  void _cancel() {
    if (!_isDirty) {
      Navigator.of(context).pop();
      return;
    }
    final nav = Navigator.of(context);
    showIosGlassDialog(
      context: context,
      title: 'Değişiklikler kaydedilmesin mi?',
      message: 'Yaptığınız değişiklikler kaybolacak.',
      cancelText: 'Düzenlemeye Devam Et',
      confirmText: 'Değişiklikleri At',
      isDestructive: true,
      // showIosGlassDialog'un diyaloğu kendisi kapattığı varsayılıyor;
      // burada yalnızca düzenleme ekranı kapatılır.
      onConfirm: () => nav.pop(),
    );
  }

  Future<void> _pickTeam() async {
    final picked = await Navigator.of(context).push<String>(
      CupertinoPageRoute(
        builder: (_) => _TeamPickerView(selected: _team),
      ),
    );
    if (picked != null) setState(() => _team = picked);
  }

  Future<void> _pickDriver() async {
    final picked = await Navigator.of(context).push<String>(
      CupertinoPageRoute(
        builder: (_) => _DriverPickerView(selected: _driver, highlightTeam: _team),
      ),
    );
    if (picked != null) setState(() => _driver = picked);
  }

  @override
  Widget build(BuildContext context) {
    final accent = teamColor(_team);

    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(
          leading: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: _cancel,
            child: const Text('Vazgeç'),
          ),
          middle: const Text('Profili Düzenle'),
          trailing: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: _canSave ? _save : null,
            child: const Text(
              'Bitti',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
        child: SafeArea(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            children: [
              const SizedBox(height: 20),
              Center(
                child: ProfileAvatar(
                  initial: _previewInitial,
                  accent: accent,
                  size: 88,
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Avatar rengi favori takımına göre belirlenir',
                  style: TextStyle(
                    fontSize: 12,
                    color: CupertinoDynamicColor.resolve(
                        CupertinoColors.secondaryLabel, context),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              IosGlassSection(
                header: 'Kullanıcı Adı',
                children: [
                  CupertinoTextField(
                    controller: _nameCtrl,
                    placeholder: 'Adınız',
                    maxLength: 32,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    clearButtonMode: OverlayVisibilityMode.editing,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: null,
                    style: TextStyle(
                      fontSize: 17,
                      color: CupertinoDynamicColor.resolve(
                          CupertinoColors.label, context),
                    ),
                  ),
                ],
              ),

              IosGlassSection(
                header: 'Favoriler',
                children: [
                  IosGlassTile(
                    icon: CupertinoIcons.flag_fill,
                    iconColor: accent,
                    title: 'Favori Takım',
                    trailing: ValueTrailing(_team),
                    onTap: _pickTeam,
                  ),
                  IosGlassTile(
                    icon: CupertinoIcons.person_fill,
                    iconColor: teamColor(teamOfDriver(_driver) ?? ''),
                    title: 'Favori Pilot',
                    trailing: ValueTrailing(_driver),
                    onTap: _pickDriver,
                  ),
                ],
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Seçim ekranları (iOS Ayarlar'daki onay işaretli liste)
// ---------------------------------------------------------------------------

class _TeamPickerView extends StatelessWidget {
  final String selected;
  const _TeamPickerView({required this.selected});

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Favori Takım'),
        previousPageTitle: 'Geri',
      ),
      child: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          children: [
            IosGlassSection(
              header: 'Takımlar',
              children: [
                for (final t in kF1Teams)
                  _CheckRow(
                    dotColor: t.color,
                    title: t.name,
                    subtitle: t.drivers.join(' · '),
                    checked: t.name == selected,
                    onTap: () => Navigator.of(context).pop(t.name),
                  ),
              ],
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _DriverPickerView extends StatelessWidget {
  final String selected;
  final String highlightTeam;
  const _DriverPickerView({required this.selected, required this.highlightTeam});

  @override
  Widget build(BuildContext context) {
    // Favori takım listenin en üstünde gösterilir.
    final teams = [...kF1Teams]..sort((a, b) {
      if (a.name == highlightTeam) return -1;
      if (b.name == highlightTeam) return 1;
      return 0;
    });

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Favori Pilot'),
        previousPageTitle: 'Geri',
      ),
      child: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          children: [
            for (final t in teams)
              IosGlassSection(
                header: t.name,
                children: [
                  for (final d in t.drivers)
                    _CheckRow(
                      dotColor: t.color,
                      title: d,
                      checked: d == selected,
                      onTap: () => Navigator.of(context).pop(d),
                    ),
                ],
              ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  final Color dotColor;
  final String title;
  final String? subtitle;
  final bool checked;
  final VoidCallback onTap;

  const _CheckRow({
    required this.dotColor,
    required this.title,
    this.subtitle,
    required this.checked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return CupertinoListTile(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      leadingSize: 14,
      leading: Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          color: dotColor,
          shape: BoxShape.circle,
          border: Border.all(
            color: CupertinoColors.separator.resolveFrom(context),
            width: 0.5,
          ),
        ),
      ),
      title: Text(title),
      subtitle: subtitle == null
          ? null
          : Text(
        subtitle!,
        style: TextStyle(
          fontSize: 13,
          color: CupertinoColors.secondaryLabel.resolveFrom(context),
        ),
      ),
      trailing: checked
          ? Icon(
        CupertinoIcons.checkmark_alt,
        color: CupertinoTheme.of(context).primaryColor,
        size: 22,
      )
          : null,
      onTap: onTap,
    );
  }
}
