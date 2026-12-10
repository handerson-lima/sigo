import 'validacao_vistoria.dart';

/// Status consolidado de qualidade de um lote a partir de suas vistorias.
enum LoteQualidadeStatus {
  reprovado,
  reaberto,
  pendente,
  aprovado,
  semVistorias;

  String get label {
    switch (this) {
      case LoteQualidadeStatus.reprovado:
        return 'Reprovado';
      case LoteQualidadeStatus.reaberto:
        return 'Reaberto';
      case LoteQualidadeStatus.pendente:
        return 'Pendente';
      case LoteQualidadeStatus.aprovado:
        return 'Aprovado';
      case LoteQualidadeStatus.semVistorias:
        return 'Sem vistorias';
    }
  }

  /// Ordem determinística de criticidade (menor valor = maior urgência).
  int get criticidadeOrdem {
    switch (this) {
      case LoteQualidadeStatus.reprovado:
        return 0;
      case LoteQualidadeStatus.reaberto:
        return 1;
      case LoteQualidadeStatus.pendente:
        return 2;
      case LoteQualidadeStatus.aprovado:
        return 3;
      case LoteQualidadeStatus.semVistorias:
        return 4;
    }
  }
}

/// Resumo agregado de qualidade de um lote.
class LoteQualidadeResumo {
  final LoteQualidadeStatus status;
  final int totalVistorias;
  final int reprovadasCount;
  final int reabertasCount;
  final int pendentesCount;
  final int aprovadasCount;
  final int naoConformidadesAtivasCount;
  final ValidacaoVistoria? ultimaVistoria;

  const LoteQualidadeResumo({
    required this.status,
    required this.totalVistorias,
    required this.reprovadasCount,
    required this.reabertasCount,
    required this.pendentesCount,
    required this.aprovadasCount,
    required this.naoConformidadesAtivasCount,
    this.ultimaVistoria,
  });

  static const LoteQualidadeResumo vazio = LoteQualidadeResumo(
    status: LoteQualidadeStatus.semVistorias,
    totalVistorias: 0,
    reprovadasCount: 0,
    reabertasCount: 0,
    pendentesCount: 0,
    aprovadasCount: 0,
    naoConformidadesAtivasCount: 0,
  );

  bool get temAlerta =>
      status == LoteQualidadeStatus.reprovado ||
      status == LoteQualidadeStatus.reaberto;
}

/// Calcula o resumo consolidado de qualidade de um lote.
///
/// Precedência de status:
/// `reprovado > reaberto > pendente > aprovado > semVistorias`.
LoteQualidadeResumo calcularResumoQualidadeLote(
  Iterable<ValidacaoVistoria> vistorias,
) {
  final lista = vistorias.toList();
  if (lista.isEmpty) {
    return LoteQualidadeResumo.vazio;
  }

  var reprovadas = 0;
  var reabertas = 0;
  var pendentes = 0;
  var aprovadas = 0;
  var naoConformidadesAtivas = 0;
  ValidacaoVistoria? ultima;

  for (final v in lista) {
    if (ultima == null || v.dataVistoria.isAfter(ultima.dataVistoria)) {
      ultima = v;
    }
    switch (v.status) {
      case ValidacaoStatus.reprovado:
        reprovadas++;
        naoConformidadesAtivas +=
            v.totalNaoConformes > 0 ? v.totalNaoConformes : 1;
        break;
      case ValidacaoStatus.reaberto:
        reabertas++;
        break;
      case ValidacaoStatus.pendente:
        pendentes++;
        break;
      case ValidacaoStatus.aprovado:
        aprovadas++;
        break;
    }
  }

  final LoteQualidadeStatus status;
  if (reprovadas > 0) {
    status = LoteQualidadeStatus.reprovado;
  } else if (reabertas > 0) {
    status = LoteQualidadeStatus.reaberto;
  } else if (pendentes > 0) {
    status = LoteQualidadeStatus.pendente;
  } else {
    status = LoteQualidadeStatus.aprovado;
  }

  return LoteQualidadeResumo(
    status: status,
    totalVistorias: lista.length,
    reprovadasCount: reprovadas,
    reabertasCount: reabertas,
    pendentesCount: pendentes,
    aprovadasCount: aprovadas,
    naoConformidadesAtivasCount: naoConformidadesAtivas,
    ultimaVistoria: ultima,
  );
}

/// Agrupa uma coleção de vistorias por `loteId` e calcula o resumo de cada lote.
Map<String, LoteQualidadeResumo> agruparResumoQualidadePorLote(
  Iterable<ValidacaoVistoria> vistorias,
) {
  final porLote = <String, List<ValidacaoVistoria>>{};
  for (final v in vistorias) {
    final key = v.loteId.trim();
    if (key.isEmpty) continue;
    (porLote[key] ??= <ValidacaoVistoria>[]).add(v);
  }
  return {
    for (final entry in porLote.entries)
      entry.key: calcularResumoQualidadeLote(entry.value),
  };
}
