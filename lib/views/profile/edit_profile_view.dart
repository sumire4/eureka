import 'package:flutter/cupertino.dart';

import '../../data/f1_grid.dart';
import '../../services/profile_photo.dart';
import '../../services/profile_store.dart';
import '../../widgets/ios_glass_dialog.dart';
import '../../widgets/liquid_glass_list.dart';
import 'favorites_view.dart';
import 'profile_view.dart' show ProfileAvatar;
import '../../core/lang.dart';

/// iOS Kişiler "Düzenle" ekranı tarzı modal: Vazgeç / Bitti.
class EditProfileView extends StatefulWidget {
  const EditProfileView({super.key});

  @override
  State<EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<EditProfileView> {
  final _store = ProfileStore.instance;
  late final TextEditingController _nameCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: _store.name)
      ..addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  bool get _isDirty => _nameCtrl.text.trim() != _store.name;
  bool get _canSave => _nameCtrl.text.trim().isNotEmpty;

  bool _picking = false;

  Future<void> _pickPhoto() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final photo = await ProfilePhoto.pick();
      if (photo != null) await _store.setPhoto(photo);
    } catch (_) {
      if (mounted) {
        showCupertinoDialog<void>(
          context: context,
          builder: (dialog) => CupertinoAlertDialog(
            title: Text(tx('Fotoğraf Açılamadı', 'Could Not Open Photo')),
            content: Text(tx('Lütfen başka bir fotoğraf seçin.',
                'Please choose another photo.')),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.of(dialog).pop(),
                child: Text(tx('Tamam', 'OK')),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _save() {
    final nav = Navigator.of(context);
    _store.setName(_nameCtrl.text);
    nav.pop();
  }

  void _cancel() {
    final nav = Navigator.of(context);
    if (!_isDirty) {
      nav.pop();
      return;
    }
    showIosGlassDialog(
      context: context,
      title: tx('Değişiklikler kaydedilmesin mi?', 'Discard changes?'),
      message: tx('Adınızda yaptığınız değişiklik kaybolacak.',
          'The change to your name will be lost.'),
      cancelText: tx('Düzenle', 'Keep Editing'),
      confirmText: tx('At', 'Discard'),
      isDestructive: true,
      onConfirm: nav.pop,
    );
  }

  @override
  Widget build(BuildContext context) {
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
            child: Text(tx('Vazgeç', 'Cancel')),
          ),
          middle: Text(tx('Profili Düzenle', 'Edit Profile')),
          trailing: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: _canSave ? _save : null,
            child: Text(
              tx('Bitti', 'Done'),
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
        child: SafeArea(
          child: ListenableBuilder(
            listenable: _store,
            builder: (context, _) => ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.only(top: 20, bottom: 40),
              children: [
                Center(
                  child: ProfileAvatar(
                    initial: ProfileStore.initialOf(_nameCtrl.text),
                    photo: _store.photo,
                    accent: teamColor(_store.favoriteTeam),
                    size: 88,
                  ),
                ),
                const SizedBox(height: 12),
                IosGlassSection(
                  header: tx('Kullanıcı Adı', 'Username'),
                  children: [
                    CupertinoTextField(
                      controller: _nameCtrl,
                      placeholder: tx('Adınız', 'Your name'),
                      maxLength: 32,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.done,
                      clearButtonMode: OverlayVisibilityMode.editing,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      decoration: null,
                      style: TextStyle(
                        fontSize: 17,
                        color: CupertinoColors.label.resolveFrom(context),
                      ),
                    ),
                  ],
                ),
                const FavoritesSection(),
                IosGlassSection(
                  header: tx('Profil Fotoğrafı', 'Profile Photo'),
                  children: [
                    IosGlassTile(
                      title: tx('Galeriden Seç', 'Choose from Gallery'),
                      trailing: _picking
                          ? const CupertinoActivityIndicator()
                          : null,
                      onTap: _pickPhoto,
                    ),
                    if (_store.photo != null)
                      CupertinoListTile(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 11),
                        title: Text(tx('Fotoğrafı Kaldır', 'Remove Photo'),
                            style: TextStyle(
                                fontSize: 17,
                                letterSpacing: -0.4,
                                color: CupertinoColors.destructiveRed
                                    .resolveFrom(context))),
                        onTap: () => _store.setPhoto(null),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
