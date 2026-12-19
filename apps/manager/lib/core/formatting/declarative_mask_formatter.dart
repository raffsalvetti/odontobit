import 'package:flutter/services.dart';

/// [TextInputFormatter] agnóstico de país dirigido por máscaras declarativas
/// vindas de `ClientLocalizationMetadata` (`ADR-0006`, `ADR-0008`, `RF-LOC-003`).
///
/// Tokens suportados na máscara:
/// - `#` ou `9`: dígito (`0-9`)
/// - `A`: letra (`A-Z`, `a-z`)
/// - `*`: alfanumérico (`0-9`, `A-Z`, `a-z`)
/// - demais caracteres: literais inseridos automaticamente (`.`, `-`, `/`, etc.)
class DeclarativeMaskFormatter extends TextInputFormatter {
  const DeclarativeMaskFormatter(this.mask);

  final String mask;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final trimmedMask = mask.trim();
    if (trimmedMask.isEmpty) {
      return newValue;
    }

    final isDeleting = newValue.text.length < oldValue.text.length;
    final formatted = applyDeclarativeMask(
      newValue.text,
      trimmedMask,
      includeTrailingLiterals: !isDeleting,
    );

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Aplica uma máscara declarativa (`#`/`9` dígito, `A` letra, `*` alfanumérico)
/// ao texto informado, descartando caracteres incompatíveis e respeitando o tamanho máximo da máscara.
String applyDeclarativeMask(
  String rawText,
  String mask, {
  bool includeTrailingLiterals = false,
}) {
  final trimmedMask = mask.trim();
  if (trimmedMask.isEmpty || rawText.isEmpty) {
    return rawText;
  }

  final rawChars = rawText.split('');
  final result = StringBuffer();
  var rawIndex = 0;

  for (var maskIndex = 0; maskIndex < trimmedMask.length; maskIndex++) {
    final token = trimmedMask[maskIndex];
    if (_isMaskPlaceholder(token)) {
      String? matched;
      while (rawIndex < rawChars.length) {
        final candidate = rawChars[rawIndex];
        rawIndex++;
        if (_matchesPlaceholder(token, candidate)) {
          matched = candidate;
          break;
        }
      }
      if (matched == null) {
        break;
      }
      result.write(matched);
    } else {
      // Pula literal idêntico se o usuário digitou ou colou o separador já presente.
      if (rawIndex < rawChars.length && rawChars[rawIndex] == token) {
        rawIndex++;
      }
      final hasMoreEligible = _hasRemainingMatchingInput(
        rawChars,
        rawIndex,
        trimmedMask,
        maskIndex + 1,
      );
      if (hasMoreEligible || (includeTrailingLiterals && result.isNotEmpty)) {
        // Só inclui literal à frente se houver próximo placeholder na máscara.
        if (_hasPlaceholderAhead(trimmedMask, maskIndex + 1)) {
          result.write(token);
        }
      } else {
        break;
      }
    }
  }

  return result.toString();
}

/// Retorna apenas os caracteres úteis (dígitos/letras) quando o pattern do pacote
/// esperar entrada normalizada (ex.: `^\d{14}$`), removendo literais da máscara.
String stripMaskLiterals(String value, String? mask) {
  final trimmed = value.trim();
  if (mask == null || mask.trim().isEmpty) {
    return trimmed;
  }
  final literals = <String>{};
  for (final ch in mask.split('')) {
    if (!_isMaskPlaceholder(ch)) {
      literals.add(ch);
    }
  }
  final buffer = StringBuffer();
  for (final ch in trimmed.split('')) {
    if (!literals.contains(ch)) {
      buffer.write(ch);
    }
  }
  return buffer.toString();
}

/// Conta quantos placeholders existem na máscara declarativa.
int countMaskPlaceholders(String mask) {
  var count = 0;
  for (final ch in mask.split('')) {
    if (_isMaskPlaceholder(ch)) {
      count++;
    }
  }
  return count;
}

bool _isMaskPlaceholder(String ch) =>
    ch == '#' || ch == '9' || ch == 'A' || ch == '*';

bool _matchesPlaceholder(String token, String candidate) {
  if (candidate.isEmpty) {
    return false;
  }
  final code = candidate.codeUnitAt(0);
  final isDigit = code >= 0x30 && code <= 0x39;
  final isUpper = code >= 0x41 && code <= 0x5A;
  final isLower = code >= 0x61 && code <= 0x7A;
  final isLetter = isUpper || isLower;

  return switch (token) {
    '#' || '9' => isDigit,
    'A' => isLetter,
    '*' => isDigit || isLetter,
    _ => false,
  };
}

bool _hasPlaceholderAhead(String mask, int startIndex) {
  for (var i = startIndex; i < mask.length; i++) {
    if (_isMaskPlaceholder(mask[i])) {
      return true;
    }
  }
  return false;
}

bool _hasRemainingMatchingInput(
  List<String> rawChars,
  int startRawIndex,
  String mask,
  int startMaskIndex,
) {
  String? nextPlaceholder;
  for (var i = startMaskIndex; i < mask.length; i++) {
    if (_isMaskPlaceholder(mask[i])) {
      nextPlaceholder = mask[i];
      break;
    }
  }
  if (nextPlaceholder == null) {
    return false;
  }
  for (var i = startRawIndex; i < rawChars.length; i++) {
    if (_matchesPlaceholder(nextPlaceholder, rawChars[i])) {
      return true;
    }
  }
  return false;
}
