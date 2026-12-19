import 'package:flutter_test/flutter_test.dart';
import 'package:odontobit/core/formatting/declarative_mask_formatter.dart';

void main() {
  group('DeclarativeMaskFormatter', () {
    test('aplica máscara de CNPJ (##.###.###/####-##) automaticamente', () {
      const formatter = DeclarativeMaskFormatter('##.###.###/####-##');
      final result = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '11222333000181'),
      );
      expect(result.text, '11.222.333/0001-81');
      expect(result.selection.baseOffset, result.text.length);
    });

    test(
      'aplica máscara de CPF (###.###.###-##) e descarta caracteres inválidos',
      () {
        const formatter = DeclarativeMaskFormatter('###.###.###-##');
        final result = formatter.formatEditUpdate(
          TextEditingValue.empty,
          const TextEditingValue(text: '529a982b24725999'),
        );
        expect(result.text, '529.982.247-25');
      },
    );

    test(
      'aplica máscara de CEP (#####-###) e permite apagar sem travar no hífen',
      () {
        const formatter = DeclarativeMaskFormatter('#####-###');
        final typed = formatter.formatEditUpdate(
          TextEditingValue.empty,
          const TextEditingValue(text: '01310100'),
        );
        expect(typed.text, '01310-100');

        final deleting = formatter.formatEditUpdate(
          const TextEditingValue(text: '01310-'),
          const TextEditingValue(text: '01310'),
        );
        expect(deleting.text, '01310');
      },
    );

    test(
      'stripMaskLiterals e countMaskPlaceholders funcionam para máscaras arbitrárias',
      () {
        expect(
          stripMaskLiterals('11.222.333/0001-81', '##.###.###/####-##'),
          '11222333000181',
        );
        expect(stripMaskLiterals('01310-100', '#####-###'), '01310100');
        expect(countMaskPlaceholders('#####-###'), 8);
        expect(countMaskPlaceholders('#######'), 7);
      },
    );
  });
}
