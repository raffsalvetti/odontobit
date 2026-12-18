import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Adaptador portável para seleção de arquivos de logomarca (`PNG`/`JPEG`) operando
/// exclusivamente sobre [XFile] (`file_selector`, sem `dart:io` `File(path)` nem `dart:html`).
abstract interface class BrandingFilePicker {
  Future<XFile?> pickLogoImage();
}

/// Implementação padrão sobre o plugin oficial `file_selector`.
class FileSelectorBrandingFilePicker implements BrandingFilePicker {
  const FileSelectorBrandingFilePicker();

  @override
  Future<XFile?> pickLogoImage() {
    throw UnimplementedError('pickLogoImage not implemented');
  }
}

/// Provider injetável do seletor de arquivos de logomarca para testes determinísticos (`CA-20`).
final brandingFilePickerProvider = Provider<BrandingFilePicker>(
  (ref) => const FileSelectorBrandingFilePicker(),
);
