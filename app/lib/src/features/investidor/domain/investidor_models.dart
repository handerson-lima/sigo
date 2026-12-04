import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../core/contracts.dart';

/// Status de aprovação cadastral do investidor no portal.
enum StatusAprovacao {
  pendente('pendente', 'Pendente'),
  aprovado('aprovado', 'Aprovado'),
  bloqueado('bloqueado', 'Bloqueado');

  final String wireValue;
  final String label;

  const StatusAprovacao(this.wireValue, this.label);

  /// Converte uma string snake_case ou nome do enum para [StatusAprovacao].
  static StatusAprovacao fromString(String? value) {
    final normalized = value?.trim().toLowerCase();
    for (final item in values) {
      if (item.wireValue == normalized ||
          item.name.toLowerCase() == normalized) {
        return item;
      }
    }
    return StatusAprovacao.pendente;
  }
}

/// Status do ciclo de vida de um aporte financeiro.
enum StatusAporte {
  ativo('ativo', 'Ativo'),
  vencendo('vencendo', 'Vencendo'),
  liquidado('liquidado', 'Liquidado'),
  renovado('renovado', 'Renovado');

  final String wireValue;
  final String label;

  const StatusAporte(this.wireValue, this.label);

  /// Converte uma string snake_case ou nome do enum para [StatusAporte].
  static StatusAporte fromString(String? value) {
    final normalized = value?.trim().toLowerCase();
    for (final item in values) {
      if (item.wireValue == normalized ||
          item.name.toLowerCase() == normalized) {
        return item;
      }
    }
    return StatusAporte.ativo;
  }
}

/// Tipos de documento aceitos no cofre documental do investidor.
enum TipoDoc {
  cnh('cnh', 'CNH'),
  cpf('cpf', 'CPF'),
  certidaoCasamento('certidao_casamento', 'Certidão de Casamento'),
  contratoAssinado('contrato_assinado', 'Contrato Assinado');

  final String wireValue;
  final String label;

  const TipoDoc(this.wireValue, this.label);

  /// Converte uma string snake_case ou nome do enum para [TipoDoc].
  static TipoDoc fromString(String? value) {
    final normalized = value?.trim().toLowerCase();
    for (final item in values) {
      if (item.wireValue == normalized ||
          item.name.toLowerCase() == normalized) {
        return item;
      }
    }
    return TipoDoc.cnh;
  }
}

/// Status de auditoria de um documento enviado pelo investidor.
enum StatusDoc {
  pendente('pendente', 'Pendente'),
  emAnalise('em_analise', 'Em Análise'),
  aprovado('aprovado', 'Aprovado'),
  rejeitado('rejeitado', 'Rejeitado');

  final String wireValue;
  final String label;

  const StatusDoc(this.wireValue, this.label);

  /// Converte uma string snake_case ou nome do enum para [StatusDoc].
  static StatusDoc fromString(String? value) {
    final normalized = value?.trim().toLowerCase();
    for (final item in values) {
      if (item.wireValue == normalized ||
          item.name.toLowerCase() == normalized) {
        return item;
      }
    }
    return StatusDoc.pendente;
  }
}

DateTime _readDateSafe(dynamic value, {DateTime? fallback}) {
  if (value == null) {
    if (fallback != null) return fallback;
    throw const FormatException('Data ausente');
  }
  if (value is String && value.trim().isEmpty) {
    if (fallback != null) return fallback;
    throw const FormatException('Data inválida');
  }
  try {
    return readDate(value);
  } on FormatException {
    if (fallback != null) return fallback;
    rethrow;
  }
}

int _readIntSafe(dynamic value, {int fallback = 0}) {
  if (value is num && value.isFinite) return value.toInt();
  return fallback;
}

double _readDoubleSafe(dynamic value, {double fallback = 0.0}) {
  if (value is num && value.isFinite) return value.toDouble();
  return fallback;
}

double _round2(double value) {
  final scaled = value * 100;
  if (!scaled.isFinite) {
    throw RangeError('Valor monetário excede o limite suportado.');
  }
  final rounded = scaled.roundToDouble() / 100;
  return rounded == 0 ? 0.0 : rounded;
}

int _diasCivisEntre(DateTime inicio, DateTime fim) {
  final a = inicio.toLocal();
  final b = fim.toLocal();
  final inicioDia = DateTime.utc(a.year, a.month, a.day);
  final fimDia = DateTime.utc(b.year, b.month, b.day);
  return fimDia.difference(inicioDia).inDays;
}

List<String> _readStringList(dynamic raw) {
  if (raw is! List) return const [];
  return List<String>.unmodifiable(
    raw.whereType<String>().where((item) => item.isNotEmpty),
  );
}

String? _readOptionalString(dynamic value) {
  if (value == null) return null;
  final text = value.toString();
  return text.isEmpty ? null : text;
}

/// Dados bancários e chave PIX do investidor para recebimentos.
@immutable
class DadosBancarios {
  final String banco;
  final String agencia;
  final String conta;
  final String tipoConta;
  final String? chavePix;
  final String titularCpf;

  const DadosBancarios({
    required this.banco,
    required this.agencia,
    required this.conta,
    required this.tipoConta,
    this.chavePix,
    required this.titularCpf,
  });

  factory DadosBancarios.fromMap(Map<String, dynamic> map) {
    return DadosBancarios(
      banco: map['banco']?.toString() ?? '',
      agencia: map['agencia']?.toString() ?? '',
      conta: map['conta']?.toString() ?? '',
      tipoConta: map['tipo_conta']?.toString() ?? 'corrente',
      chavePix: _readOptionalString(map['chave_pix']),
      titularCpf: map['titular_cpf']?.toString() ?? '',
    );
  }

  factory DadosBancarios.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return DadosBancarios.fromMap(doc.data() ?? const <String, dynamic>{});
  }

  Map<String, dynamic> toMap() => {
        'banco': banco,
        'agencia': agencia,
        'conta': conta,
        'tipo_conta': tipoConta,
        'chave_pix': chavePix,
        'titular_cpf': titularCpf,
      };

  DadosBancarios copyWith({
    String? banco,
    String? agencia,
    String? conta,
    String? tipoConta,
    String? chavePix,
    bool clearChavePix = false,
    String? titularCpf,
  }) {
    return DadosBancarios(
      banco: banco ?? this.banco,
      agencia: agencia ?? this.agencia,
      conta: conta ?? this.conta,
      tipoConta: tipoConta ?? this.tipoConta,
      chavePix: clearChavePix ? null : (chavePix ?? this.chavePix),
      titularCpf: titularCpf ?? this.titularCpf,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DadosBancarios &&
          runtimeType == other.runtimeType &&
          banco == other.banco &&
          agencia == other.agencia &&
          conta == other.conta &&
          tipoConta == other.tipoConta &&
          chavePix == other.chavePix &&
          titularCpf == other.titularCpf;

  @override
  int get hashCode =>
      Object.hash(banco, agencia, conta, tipoConta, chavePix, titularCpf);
}

/// Perfil cadastral do investidor armazenado em `investidores/{uid}`.
@immutable
class InvestidorProfile {
  final String uid;
  final String nome;
  final String email;
  final String cpf;
  final String telefone;
  final StatusAprovacao statusAprovacao;
  final DadosBancarios? dadosBancarios;
  final int docsPendentesCount;
  final String construtoraId;
  final List<String> lotesVinculados;
  final DateTime createdAt;
  final DateTime updatedAt;

  const InvestidorProfile({
    required this.uid,
    required this.nome,
    required this.email,
    required this.cpf,
    required this.telefone,
    required this.statusAprovacao,
    this.dadosBancarios,
    this.docsPendentesCount = 0,
    this.construtoraId = '',
    this.lotesVinculados = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  factory InvestidorProfile.fromMap(Map<String, dynamic> map, {String? id}) {
    final epoch = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    final docId = id?.trim() ?? '';
    final rawUid = map['uid']?.toString().trim() ?? '';
    final rawBanco = map['dados_bancarios'];
    return InvestidorProfile(
      uid: docId.isNotEmpty ? docId : rawUid,
      nome: map['nome']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      cpf: map['cpf']?.toString() ?? '',
      telefone: map['telefone']?.toString() ?? '',
      statusAprovacao: StatusAprovacao.fromString(
        map['status_aprovacao']?.toString(),
      ),
      dadosBancarios: rawBanco is Map
          ? DadosBancarios.fromMap(Map<String, dynamic>.from(rawBanco))
          : null,
      docsPendentesCount: _readIntSafe(map['docs_pendentes_count']),
      construtoraId: map['construtora_id']?.toString() ?? '',
      lotesVinculados: _readStringList(map['lotes_vinculados']),
      createdAt: _readDateSafe(map['created_at'], fallback: epoch),
      updatedAt: _readDateSafe(map['updated_at'], fallback: epoch),
    );
  }

  factory InvestidorProfile.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return InvestidorProfile.fromMap(
      doc.data() ?? const <String, dynamic>{},
      id: doc.id,
    );
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'nome': nome,
        'email': email,
        'cpf': cpf,
        'telefone': telefone,
        'status_aprovacao': statusAprovacao.wireValue,
        if (dadosBancarios != null) 'dados_bancarios': dadosBancarios!.toMap(),
        'docs_pendentes_count': docsPendentesCount,
        'construtora_id': construtoraId,
        'lotes_vinculados': lotesVinculados,
        'created_at': Timestamp.fromDate(createdAt),
        'updated_at': Timestamp.fromDate(updatedAt),
      };

  InvestidorProfile copyWith({
    String? uid,
    String? nome,
    String? email,
    String? cpf,
    String? telefone,
    StatusAprovacao? statusAprovacao,
    DadosBancarios? dadosBancarios,
    bool clearDadosBancarios = false,
    int? docsPendentesCount,
    String? construtoraId,
    List<String>? lotesVinculados,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return InvestidorProfile(
      uid: uid ?? this.uid,
      nome: nome ?? this.nome,
      email: email ?? this.email,
      cpf: cpf ?? this.cpf,
      telefone: telefone ?? this.telefone,
      statusAprovacao: statusAprovacao ?? this.statusAprovacao,
      dadosBancarios: clearDadosBancarios
          ? null
          : (dadosBancarios ?? this.dadosBancarios),
      docsPendentesCount: docsPendentesCount ?? this.docsPendentesCount,
      construtoraId: construtoraId ?? this.construtoraId,
      lotesVinculados: lotesVinculados ?? this.lotesVinculados,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvestidorProfile &&
          runtimeType == other.runtimeType &&
          uid == other.uid &&
          nome == other.nome &&
          email == other.email &&
          cpf == other.cpf &&
          telefone == other.telefone &&
          statusAprovacao == other.statusAprovacao &&
          dadosBancarios == other.dadosBancarios &&
          docsPendentesCount == other.docsPendentesCount &&
          construtoraId == other.construtoraId &&
          listEquals(lotesVinculados, other.lotesVinculados) &&
          createdAt.microsecondsSinceEpoch ==
              other.createdAt.microsecondsSinceEpoch &&
          updatedAt.microsecondsSinceEpoch ==
              other.updatedAt.microsecondsSinceEpoch;

  @override
  int get hashCode => Object.hash(
        uid,
        nome,
        email,
        cpf,
        telefone,
        statusAprovacao,
        dadosBancarios,
        docsPendentesCount,
        construtoraId,
        Object.hashAll(lotesVinculados),
        createdAt.microsecondsSinceEpoch,
        updatedAt.microsecondsSinceEpoch,
      );
}

/// Aporte financeiro vinculado a um lote, armazenado em `aportes/{id}`.
@immutable
class Aporte {
  final String id;
  final String construtoraId;
  final String investidorId;
  final String investidorNome;
  final String empreendimentoId;
  final String loteId;
  final String loteIdentificacao;
  final double valorAportado;
  final double taxaRetornoPercentual;
  final double lucroEstimado;
  final double valorTotalReceber;
  final DateTime dataInicio;
  final int prazoMeses;
  final DateTime dataVencimento;
  final StatusAporte status;
  final String? contratoStoragePath;
  final DateTime createdAt;

  const Aporte({
    required this.id,
    this.construtoraId = '',
    required this.investidorId,
    required this.investidorNome,
    required this.empreendimentoId,
    required this.loteId,
    required this.loteIdentificacao,
    required this.valorAportado,
    required this.taxaRetornoPercentual,
    required this.lucroEstimado,
    required this.valorTotalReceber,
    required this.dataInicio,
    required this.prazoMeses,
    required this.dataVencimento,
    required this.status,
    this.contratoStoragePath,
    required this.createdAt,
  });

  /// Calcula o lucro estimado com arredondamento para 2 casas decimais.
  static double calcularLucroEstimado(
    double valorAportado,
    double taxaRetornoPercentual,
  ) {
    if (!valorAportado.isFinite || valorAportado < 0) {
      throw ArgumentError.value(
        valorAportado,
        'valorAportado',
        'O valor aportado deve ser um número finito não negativo.',
      );
    }
    if (!taxaRetornoPercentual.isFinite || taxaRetornoPercentual < 0) {
      throw ArgumentError.value(
        taxaRetornoPercentual,
        'taxaRetornoPercentual',
        'A taxa de retorno deve ser um número finito não negativo.',
      );
    }
    return _round2(valorAportado * (taxaRetornoPercentual / 100.0));
  }

  /// Calcula o montante total a receber arredondado para 2 casas decimais.
  static double calcularValorTotalReceber(
    double valorAportado,
    double lucroEstimado,
  ) {
    if (!valorAportado.isFinite || valorAportado < 0) {
      throw ArgumentError.value(
        valorAportado,
        'valorAportado',
        'O valor aportado deve ser um número finito não negativo.',
      );
    }
    if (!lucroEstimado.isFinite || lucroEstimado < 0) {
      throw ArgumentError.value(
        lucroEstimado,
        'lucroEstimado',
        'O lucro estimado deve ser um número finito não negativo.',
      );
    }
    return _round2(valorAportado + lucroEstimado);
  }

  /// Calcula a data de vencimento preservando fim de mês em anos comuns e bissextos.
  static DateTime calcularDataVencimento(DateTime dataInicio, int prazoMeses) {
    if (prazoMeses < 0) {
      throw ArgumentError.value(
        prazoMeses,
        'prazoMeses',
        'O prazo em meses não pode ser negativo.',
      );
    }
    final totalMeses = (dataInicio.year * 12) + (dataInicio.month - 1) + prazoMeses;
    final anoDestino = totalMeses ~/ 12;
    final mesDestino = (totalMeses % 12) + 1;
    final ultimoDiaMes = dataInicio.isUtc
        ? DateTime.utc(anoDestino, mesDestino + 1, 0).day
        : DateTime(anoDestino, mesDestino + 1, 0).day;
    final diaDestino = dataInicio.day <= ultimoDiaMes ? dataInicio.day : ultimoDiaMes;

    if (dataInicio.isUtc) {
      return DateTime.utc(
        anoDestino,
        mesDestino,
        diaDestino,
        dataInicio.hour,
        dataInicio.minute,
        dataInicio.second,
        dataInicio.millisecond,
        dataInicio.microsecond,
      );
    }
    return DateTime(
      anoDestino,
      mesDestino,
      diaDestino,
      dataInicio.hour,
      dataInicio.minute,
      dataInicio.second,
      dataInicio.millisecond,
      dataInicio.microsecond,
    );
  }

  /// Cria um [Aporte] calculando lucro, total a receber, vencimento e status inicial.
  factory Aporte.criar({
    required String id,
    String construtoraId = '',
    required String investidorId,
    required String investidorNome,
    required String empreendimentoId,
    required String loteId,
    required String loteIdentificacao,
    required double valorAportado,
    required double taxaRetornoPercentual,
    required DateTime dataInicio,
    required int prazoMeses,
    String? contratoStoragePath,
    DateTime? createdAt,
    DateTime? referencia,
  }) {
    if (!valorAportado.isFinite) {
      throw ArgumentError.value(
        valorAportado,
        'valorAportado',
        'O valor aportado deve ser um número finito positivo.',
      );
    }
    final valor = _round2(valorAportado);
    if (valor <= 0) {
      throw ArgumentError.value(
        valorAportado,
        'valorAportado',
        'O valor aportado deve ser maior que zero.',
      );
    }
    if (!taxaRetornoPercentual.isFinite || taxaRetornoPercentual < 0) {
      throw ArgumentError.value(
        taxaRetornoPercentual,
        'taxaRetornoPercentual',
        'A taxa de retorno deve ser um número finito não negativo.',
      );
    }
    if (prazoMeses <= 0) {
      throw ArgumentError.value(
        prazoMeses,
        'prazoMeses',
        'O prazo em meses deve ser maior que zero.',
      );
    }

    final lucro = calcularLucroEstimado(valor, taxaRetornoPercentual);
    final total = calcularValorTotalReceber(valor, lucro);
    final vencimento = calcularDataVencimento(dataInicio, prazoMeses);
    final criadoEm = createdAt ?? DateTime.now();
    final ref = referencia ?? criadoEm;
    final dias = _diasCivisEntre(ref, vencimento);
    final statusInicial =
        dias <= 30 ? StatusAporte.vencendo : StatusAporte.ativo;

    return Aporte(
      id: id,
      construtoraId: construtoraId,
      investidorId: investidorId,
      investidorNome: investidorNome,
      empreendimentoId: empreendimentoId,
      loteId: loteId,
      loteIdentificacao: loteIdentificacao,
      valorAportado: valor,
      taxaRetornoPercentual: taxaRetornoPercentual,
      lucroEstimado: lucro,
      valorTotalReceber: total,
      dataInicio: dataInicio,
      prazoMeses: prazoMeses,
      dataVencimento: vencimento,
      status: statusInicial,
      contratoStoragePath: _readOptionalString(contratoStoragePath),
      createdAt: criadoEm,
    );
  }

  /// Dias corridos restantes até o vencimento em relação a [referencia].
  int diasRestantes({DateTime? referencia}) {
    return _diasCivisEntre(referencia ?? DateTime.now(), dataVencimento);
  }

  /// Indica se um aporte ativo/vencendo atinge a janela de alerta (`<= 30 dias`).
  bool isVencendoEm30Dias({DateTime? referencia}) {
    if (status == StatusAporte.liquidado || status == StatusAporte.renovado) {
      return false;
    }
    return diasRestantes(referencia: referencia) <= 30;
  }

  factory Aporte.fromMap(Map<String, dynamic> map, {String? id}) {
    final epoch = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    final docId = id?.trim() ?? '';
    final rawId = map['id']?.toString().trim() ?? '';
    return Aporte(
      id: docId.isNotEmpty ? docId : rawId,
      construtoraId: map['construtora_id']?.toString() ?? '',
      investidorId: map['investidor_id']?.toString() ?? '',
      investidorNome: map['investidor_nome']?.toString() ?? '',
      empreendimentoId: map['empreendimento_id']?.toString() ?? '',
      loteId: map['lote_id']?.toString() ?? '',
      loteIdentificacao: map['lote_identificacao']?.toString() ?? '',
      valorAportado: _readDoubleSafe(map['valor_aportado']),
      taxaRetornoPercentual: _readDoubleSafe(map['taxa_retorno_percentual']),
      lucroEstimado: _readDoubleSafe(map['lucro_estimado']),
      valorTotalReceber: _readDoubleSafe(map['valor_total_receber']),
      dataInicio: _readDateSafe(map['data_inicio'], fallback: epoch),
      prazoMeses: _readIntSafe(map['prazo_meses']),
      dataVencimento: _readDateSafe(map['data_vencimento'], fallback: epoch),
      status: StatusAporte.fromString(map['status']?.toString()),
      contratoStoragePath: _readOptionalString(map['contrato_storage_path']),
      createdAt: _readDateSafe(map['created_at'], fallback: epoch),
    );
  }

  factory Aporte.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    return Aporte.fromMap(
      doc.data() ?? const <String, dynamic>{},
      id: doc.id,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'construtora_id': construtoraId,
        'investidor_id': investidorId,
        'investidor_nome': investidorNome,
        'empreendimento_id': empreendimentoId,
        'lote_id': loteId,
        'lote_identificacao': loteIdentificacao,
        'valor_aportado': valorAportado,
        'taxa_retorno_percentual': taxaRetornoPercentual,
        'lucro_estimado': lucroEstimado,
        'valor_total_receber': valorTotalReceber,
        'data_inicio': Timestamp.fromDate(dataInicio),
        'prazo_meses': prazoMeses,
        'data_vencimento': Timestamp.fromDate(dataVencimento),
        'status': status.wireValue,
        if (contratoStoragePath != null)
          'contrato_storage_path': contratoStoragePath,
        'created_at': Timestamp.fromDate(createdAt),
      };

  Aporte copyWith({
    String? id,
    String? construtoraId,
    String? investidorId,
    String? investidorNome,
    String? empreendimentoId,
    String? loteId,
    String? loteIdentificacao,
    double? valorAportado,
    double? taxaRetornoPercentual,
    double? lucroEstimado,
    double? valorTotalReceber,
    DateTime? dataInicio,
    int? prazoMeses,
    DateTime? dataVencimento,
    StatusAporte? status,
    String? contratoStoragePath,
    bool clearContratoStoragePath = false,
    DateTime? createdAt,
  }) {
    return Aporte(
      id: id ?? this.id,
      construtoraId: construtoraId ?? this.construtoraId,
      investidorId: investidorId ?? this.investidorId,
      investidorNome: investidorNome ?? this.investidorNome,
      empreendimentoId: empreendimentoId ?? this.empreendimentoId,
      loteId: loteId ?? this.loteId,
      loteIdentificacao: loteIdentificacao ?? this.loteIdentificacao,
      valorAportado: valorAportado ?? this.valorAportado,
      taxaRetornoPercentual:
          taxaRetornoPercentual ?? this.taxaRetornoPercentual,
      lucroEstimado: lucroEstimado ?? this.lucroEstimado,
      valorTotalReceber: valorTotalReceber ?? this.valorTotalReceber,
      dataInicio: dataInicio ?? this.dataInicio,
      prazoMeses: prazoMeses ?? this.prazoMeses,
      dataVencimento: dataVencimento ?? this.dataVencimento,
      status: status ?? this.status,
      contratoStoragePath: clearContratoStoragePath
          ? null
          : (contratoStoragePath ?? this.contratoStoragePath),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Aporte &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          construtoraId == other.construtoraId &&
          investidorId == other.investidorId &&
          investidorNome == other.investidorNome &&
          empreendimentoId == other.empreendimentoId &&
          loteId == other.loteId &&
          loteIdentificacao == other.loteIdentificacao &&
          valorAportado == other.valorAportado &&
          taxaRetornoPercentual == other.taxaRetornoPercentual &&
          lucroEstimado == other.lucroEstimado &&
          valorTotalReceber == other.valorTotalReceber &&
          dataInicio.microsecondsSinceEpoch ==
              other.dataInicio.microsecondsSinceEpoch &&
          prazoMeses == other.prazoMeses &&
          dataVencimento.microsecondsSinceEpoch ==
              other.dataVencimento.microsecondsSinceEpoch &&
          status == other.status &&
          contratoStoragePath == other.contratoStoragePath &&
          createdAt.microsecondsSinceEpoch ==
              other.createdAt.microsecondsSinceEpoch;

  @override
  int get hashCode => Object.hash(
        id,
        construtoraId,
        investidorId,
        investidorNome,
        empreendimentoId,
        loteId,
        loteIdentificacao,
        valorAportado,
        taxaRetornoPercentual,
        lucroEstimado,
        valorTotalReceber,
        dataInicio.microsecondsSinceEpoch,
        prazoMeses,
        dataVencimento.microsecondsSinceEpoch,
        status,
        contratoStoragePath,
        createdAt.microsecondsSinceEpoch,
      );
}

/// Documento KYC/contratual enviado pelo investidor em `documentos_investidor/{id}`.
@immutable
class DocumentoInvestidor {
  final String id;
  final String construtoraId;
  final String investidorId;
  final TipoDoc tipo;
  final String nomeArquivo;
  final String storagePath;
  final StatusDoc status;
  final String? motivoRejeicao;
  final DateTime uploadedAt;
  final String? reviewedBy;

  const DocumentoInvestidor({
    required this.id,
    this.construtoraId = '',
    required this.investidorId,
    required this.tipo,
    required this.nomeArquivo,
    required this.storagePath,
    required this.status,
    this.motivoRejeicao,
    required this.uploadedAt,
    this.reviewedBy,
  });

  factory DocumentoInvestidor.fromMap(Map<String, dynamic> map, {String? id}) {
    final epoch = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    final docId = id?.trim() ?? '';
    final rawId = map['id']?.toString().trim() ?? '';
    return DocumentoInvestidor(
      id: docId.isNotEmpty ? docId : rawId,
      construtoraId: map['construtora_id']?.toString() ?? '',
      investidorId: map['investidor_id']?.toString() ?? '',
      tipo: TipoDoc.fromString(map['tipo']?.toString()),
      nomeArquivo: map['nome_arquivo']?.toString() ?? '',
      storagePath: map['storage_path']?.toString() ?? '',
      status: StatusDoc.fromString(map['status']?.toString()),
      motivoRejeicao: _readOptionalString(map['motivo_rejeicao']),
      uploadedAt: _readDateSafe(map['uploaded_at'], fallback: epoch),
      reviewedBy: _readOptionalString(map['reviewed_by']),
    );
  }

  factory DocumentoInvestidor.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return DocumentoInvestidor.fromMap(
      doc.data() ?? const <String, dynamic>{},
      id: doc.id,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'construtora_id': construtoraId,
        'investidor_id': investidorId,
        'tipo': tipo.wireValue,
        'nome_arquivo': nomeArquivo,
        'storage_path': storagePath,
        'status': status.wireValue,
        if (motivoRejeicao != null) 'motivo_rejeicao': motivoRejeicao,
        'uploaded_at': Timestamp.fromDate(uploadedAt),
        if (reviewedBy != null) 'reviewed_by': reviewedBy,
      };

  DocumentoInvestidor copyWith({
    String? id,
    String? construtoraId,
    String? investidorId,
    TipoDoc? tipo,
    String? nomeArquivo,
    String? storagePath,
    StatusDoc? status,
    String? motivoRejeicao,
    bool clearMotivoRejeicao = false,
    DateTime? uploadedAt,
    String? reviewedBy,
    bool clearReviewedBy = false,
  }) {
    return DocumentoInvestidor(
      id: id ?? this.id,
      construtoraId: construtoraId ?? this.construtoraId,
      investidorId: investidorId ?? this.investidorId,
      tipo: tipo ?? this.tipo,
      nomeArquivo: nomeArquivo ?? this.nomeArquivo,
      storagePath: storagePath ?? this.storagePath,
      status: status ?? this.status,
      motivoRejeicao: clearMotivoRejeicao
          ? null
          : (motivoRejeicao ?? this.motivoRejeicao),
      uploadedAt: uploadedAt ?? this.uploadedAt,
      reviewedBy: clearReviewedBy ? null : (reviewedBy ?? this.reviewedBy),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DocumentoInvestidor &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          construtoraId == other.construtoraId &&
          investidorId == other.investidorId &&
          tipo == other.tipo &&
          nomeArquivo == other.nomeArquivo &&
          storagePath == other.storagePath &&
          status == other.status &&
          motivoRejeicao == other.motivoRejeicao &&
          uploadedAt.microsecondsSinceEpoch ==
              other.uploadedAt.microsecondsSinceEpoch &&
          reviewedBy == other.reviewedBy;

  @override
  int get hashCode => Object.hash(
        id,
        construtoraId,
        investidorId,
        tipo,
        nomeArquivo,
        storagePath,
        status,
        motivoRejeicao,
        uploadedAt.microsecondsSinceEpoch,
        reviewedBy,
      );
}

/// Marco de andamento do lote publicado na timeline em `marcos_lote/{id}`.
@immutable
class MarcoLoteInvestidor {
  static const List<String> categoriasValidas = [
    'obra',
    'burocratico',
    'comercial',
  ];

  final String id;
  final String construtoraId;
  final String loteId;
  final String titulo;
  final String descricao;
  final String categoria;
  final bool visivelInvestidor;
  final DateTime dataEvento;
  final String autorId;

  const MarcoLoteInvestidor({
    required this.id,
    this.construtoraId = '',
    required this.loteId,
    required this.titulo,
    required this.descricao,
    required this.categoria,
    required this.visivelInvestidor,
    required this.dataEvento,
    required this.autorId,
  });

  factory MarcoLoteInvestidor.fromMap(Map<String, dynamic> map, {String? id}) {
    final epoch = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    final docId = id?.trim() ?? '';
    final rawId = map['id']?.toString().trim() ?? '';
    final rawCat = map['categoria']?.toString() ?? 'obra';
    return MarcoLoteInvestidor(
      id: docId.isNotEmpty ? docId : rawId,
      construtoraId: map['construtora_id']?.toString() ?? '',
      loteId: map['lote_id']?.toString() ?? '',
      titulo: map['titulo']?.toString() ?? '',
      descricao: map['descricao']?.toString() ?? '',
      categoria: categoriasValidas.contains(rawCat) ? rawCat : 'obra',
      visivelInvestidor: map['visivel_investidor'] == true,
      dataEvento: _readDateSafe(map['data_evento'], fallback: epoch),
      autorId: map['autor_id']?.toString() ?? '',
    );
  }

  factory MarcoLoteInvestidor.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return MarcoLoteInvestidor.fromMap(
      doc.data() ?? const <String, dynamic>{},
      id: doc.id,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'construtora_id': construtoraId,
        'lote_id': loteId,
        'titulo': titulo,
        'descricao': descricao,
        'categoria': categoria,
        'visivel_investidor': visivelInvestidor,
        'data_evento': Timestamp.fromDate(dataEvento),
        'autor_id': autorId,
      };

  MarcoLoteInvestidor copyWith({
    String? id,
    String? construtoraId,
    String? loteId,
    String? titulo,
    String? descricao,
    String? categoria,
    bool? visivelInvestidor,
    DateTime? dataEvento,
    String? autorId,
  }) {
    return MarcoLoteInvestidor(
      id: id ?? this.id,
      construtoraId: construtoraId ?? this.construtoraId,
      loteId: loteId ?? this.loteId,
      titulo: titulo ?? this.titulo,
      descricao: descricao ?? this.descricao,
      categoria: categoria ?? this.categoria,
      visivelInvestidor: visivelInvestidor ?? this.visivelInvestidor,
      dataEvento: dataEvento ?? this.dataEvento,
      autorId: autorId ?? this.autorId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MarcoLoteInvestidor &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          construtoraId == other.construtoraId &&
          loteId == other.loteId &&
          titulo == other.titulo &&
          descricao == other.descricao &&
          categoria == other.categoria &&
          visivelInvestidor == other.visivelInvestidor &&
          dataEvento.microsecondsSinceEpoch ==
              other.dataEvento.microsecondsSinceEpoch &&
          autorId == other.autorId;

  @override
  int get hashCode => Object.hash(
        id,
        construtoraId,
        loteId,
        titulo,
        descricao,
        categoria,
        visivelInvestidor,
        dataEvento.microsecondsSinceEpoch,
        autorId,
      );
}

/// Indicadores consolidados do Portal do Investidor para a visão administrativa.
@immutable
class AdminInvestidorKpis {
  final double totalCaptado;
  final double totalAPagar;
  final int investidoresAtivosCount;
  final int investidoresPendentesCount;
  final int docsEmAnaliseCount;
  final int aportesVencendo30dCount;

  const AdminInvestidorKpis({
    this.totalCaptado = 0,
    this.totalAPagar = 0,
    this.investidoresAtivosCount = 0,
    this.investidoresPendentesCount = 0,
    this.docsEmAnaliseCount = 0,
    this.aportesVencendo30dCount = 0,
  });

  AdminInvestidorKpis copyWith({
    double? totalCaptado,
    double? totalAPagar,
    int? investidoresAtivosCount,
    int? investidoresPendentesCount,
    int? docsEmAnaliseCount,
    int? aportesVencendo30dCount,
  }) {
    return AdminInvestidorKpis(
      totalCaptado: totalCaptado ?? this.totalCaptado,
      totalAPagar: totalAPagar ?? this.totalAPagar,
      investidoresAtivosCount:
          investidoresAtivosCount ?? this.investidoresAtivosCount,
      investidoresPendentesCount:
          investidoresPendentesCount ?? this.investidoresPendentesCount,
      docsEmAnaliseCount: docsEmAnaliseCount ?? this.docsEmAnaliseCount,
      aportesVencendo30dCount:
          aportesVencendo30dCount ?? this.aportesVencendo30dCount,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AdminInvestidorKpis &&
          runtimeType == other.runtimeType &&
          totalCaptado == other.totalCaptado &&
          totalAPagar == other.totalAPagar &&
          investidoresAtivosCount == other.investidoresAtivosCount &&
          investidoresPendentesCount == other.investidoresPendentesCount &&
          docsEmAnaliseCount == other.docsEmAnaliseCount &&
          aportesVencendo30dCount == other.aportesVencendo30dCount;

  @override
  int get hashCode => Object.hash(
        totalCaptado,
        totalAPagar,
        investidoresAtivosCount,
        investidoresPendentesCount,
        docsEmAnaliseCount,
        aportesVencendo30dCount,
      );
}

/// Resumo financeiro consolidado da carteira do investidor autenticado.
@immutable
class InvestidorResumoFinanceiro {
  final double totalAportadoAtivo;
  final double lucroEstimadoTotal;
  final double totalAReceber;
  final int aportesAtivosCount;
  final int aportesVencendo30dCount;
  final DateTime? proximoVencimento;

  const InvestidorResumoFinanceiro({
    this.totalAportadoAtivo = 0,
    this.lucroEstimadoTotal = 0,
    this.totalAReceber = 0,
    this.aportesAtivosCount = 0,
    this.aportesVencendo30dCount = 0,
    this.proximoVencimento,
  });

  InvestidorResumoFinanceiro copyWith({
    double? totalAportadoAtivo,
    double? lucroEstimadoTotal,
    double? totalAReceber,
    int? aportesAtivosCount,
    int? aportesVencendo30dCount,
    DateTime? proximoVencimento,
    bool clearProximoVencimento = false,
  }) {
    return InvestidorResumoFinanceiro(
      totalAportadoAtivo: totalAportadoAtivo ?? this.totalAportadoAtivo,
      lucroEstimadoTotal: lucroEstimadoTotal ?? this.lucroEstimadoTotal,
      totalAReceber: totalAReceber ?? this.totalAReceber,
      aportesAtivosCount: aportesAtivosCount ?? this.aportesAtivosCount,
      aportesVencendo30dCount:
          aportesVencendo30dCount ?? this.aportesVencendo30dCount,
      proximoVencimento: clearProximoVencimento
          ? null
          : (proximoVencimento ?? this.proximoVencimento),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvestidorResumoFinanceiro &&
          runtimeType == other.runtimeType &&
          totalAportadoAtivo == other.totalAportadoAtivo &&
          lucroEstimadoTotal == other.lucroEstimadoTotal &&
          totalAReceber == other.totalAReceber &&
          aportesAtivosCount == other.aportesAtivosCount &&
          aportesVencendo30dCount == other.aportesVencendo30dCount &&
          proximoVencimento?.microsecondsSinceEpoch ==
              other.proximoVencimento?.microsecondsSinceEpoch;

  @override
  int get hashCode => Object.hash(
        totalAportadoAtivo,
        lucroEstimadoTotal,
        totalAReceber,
        aportesAtivosCount,
        aportesVencendo30dCount,
        proximoVencimento?.microsecondsSinceEpoch,
      );
}

/// Construtora ativa listada publicamente para onboarding do investidor.
@immutable
class ConstrutoraPublica {
  final String id;
  final String nome;

  const ConstrutoraPublica({
    required this.id,
    required this.nome,
  });

  factory ConstrutoraPublica.fromMap(Map<String, dynamic> map) {
    final id = map['id']?.toString().trim() ?? '';
    final rawNome = map['nome']?.toString().trim();
    final rawName = map['name']?.toString().trim();
    final nome = (rawNome != null && rawNome.isNotEmpty)
        ? rawNome
        : ((rawName != null && rawName.isNotEmpty) ? rawName : id);
    return ConstrutoraPublica(
      id: id,
      nome: nome,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConstrutoraPublica &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          nome == other.nome;

  @override
  int get hashCode => Object.hash(id, nome);
}

/// Resultado do cadastro direto de investidor realizado pelo admin/gestor.
@immutable
class CadastroInvestidorAdminResult {
  final String uid;
  final String email;
  final String nome;
  final StatusAprovacao statusAprovacao;
  final String senhaProvisoria;

  const CadastroInvestidorAdminResult({
    required this.uid,
    required this.email,
    required this.nome,
    required this.statusAprovacao,
    required this.senhaProvisoria,
  });

  factory CadastroInvestidorAdminResult.fromMap(Map<String, dynamic> map) {
    return CadastroInvestidorAdminResult(
      uid: map['uid']?.toString().trim() ?? '',
      email: map['email']?.toString().trim() ?? '',
      nome: map['nome']?.toString().trim() ?? '',
      statusAprovacao: StatusAprovacao.fromString(
        map['statusAprovacao']?.toString() ?? 'aprovado',
      ),
      senhaProvisoria: map['senhaProvisoria']?.toString() ?? '',
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CadastroInvestidorAdminResult &&
          runtimeType == other.runtimeType &&
          uid == other.uid &&
          email == other.email &&
          nome == other.nome &&
          statusAprovacao == other.statusAprovacao &&
          senhaProvisoria == other.senhaProvisoria;

  @override
  int get hashCode =>
      Object.hash(uid, email, nome, statusAprovacao, senhaProvisoria);
}
