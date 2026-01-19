import 'dart:io';
import 'package:image/image.dart' as img;

Future<File> convertToPng(File input) async {
  final bytes = await input.readAsBytes();
  final image = img.decodeImage(bytes);

  if (image == null) {
    throw Exception("Invalid image");
  }

  final pngBytes = img.encodePng(image);

  final pngFile = File(
    input.path.replaceAll(RegExp(r'\.\w+$'), '.png'),
  );

  await pngFile.writeAsBytes(pngBytes);
  return pngFile;
}
