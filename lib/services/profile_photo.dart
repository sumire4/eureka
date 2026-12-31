import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';

/// Galeriden seçilen fotoğrafı ortasından kare kırpıp küçültür. Küçük olduğu
/// için ayarlarla birlikte saklanır ve yedeğe de girer.
class ProfilePhoto {
  static const size = 256;

  /// Yedekten gelen fotoğraf için üst sınır.
  static const maxBytes = 512 * 1024;

  /// Vazgeçilirse null.
  static Future<Uint8List?> pick() async {
    final file = await FilePicker.pickFile(type: FileType.image);
    return file == null ? null : square(await file.readAsBytes());
  }

  static Future<Uint8List> square(Uint8List bytes) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    // Büyük fotoğraflar belleğe tam boy açılmaz.
    final codec = await ui.instantiateImageCodecWithSize(buffer,
        getTargetSize: (w, h) => w < h
            ? ui.TargetImageSize(width: size)
            : ui.TargetImageSize(height: size));
    final image = (await codec.getNextFrame()).image;
    codec.dispose();
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawImage(
        image,
        ui.Offset((size - image.width) / 2, (size - image.height) / 2),
        ui.Paint());
    final picture = recorder.endRecording();
    final out = await picture.toImage(size, size);
    image.dispose();
    picture.dispose();
    final data = await out.toByteData(format: ui.ImageByteFormat.png);
    out.dispose();
    return data!.buffer.asUint8List();
  }
}
