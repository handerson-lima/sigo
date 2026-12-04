/// Converte uma string numérica nos formatos pt-BR (`10.000,50`, `10.000`) ou
/// en-US (`1,000.50`, `1000.50`) em `double`, retornando `null` se inválida.
double? parseDecimalPtBr(String raw) {
  var cleaned = raw
      .replaceAll('R\$', '')
      .replaceAll('\u00A0', '')
      .replaceAll(' ', '')
      .trim();
  if (cleaned.isEmpty) return null;

  final hasComma = cleaned.contains(',');
  final hasDot = cleaned.contains('.');

  if (hasComma && hasDot) {
    final lastComma = cleaned.lastIndexOf(',');
    final lastDot = cleaned.lastIndexOf('.');
    if (lastComma > lastDot) {
      // Formato pt-BR: 10.000,50
      cleaned = cleaned.replaceAll('.', '').replaceAll(',', '.');
    } else {
      // Formato en-US: 1,000.50
      cleaned = cleaned.replaceAll(',', '');
    }
  } else if (hasComma) {
    final firstComma = cleaned.indexOf(',');
    final lastComma = cleaned.lastIndexOf(',');
    if (firstComma != lastComma) {
      // Múltiplas vírgulas usadas como separador de milhar
      cleaned = cleaned.replaceAll(',', '');
    } else {
      cleaned = cleaned.replaceAll(',', '.');
    }
  } else if (hasDot) {
    final ptBrThousands = RegExp(r'^[+-]?[1-9]\d{0,2}(\.\d{3})+$');
    if (ptBrThousands.hasMatch(cleaned)) {
      cleaned = cleaned.replaceAll('.', '');
    }
  }

  final value = double.tryParse(cleaned);
  if (value == null || !value.isFinite) return null;
  return value;
}
