import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

import '../../etapas/domain/etapa.dart';
import '../../lotes/domain/lote.dart';
import '../domain/investidor_models.dart';

/// Repositório responsável pelos dados cadastrais, aportes, documentos,
/// arquivos no Storage e marcos de obra do Portal do Investidor.
class InvestidorRepository {
  static const int maxUploadBytes = 10 * 1024 * 1024;
  static const Set<String> allowedContentTypes = {
    'image/jpeg',
    'image/png',
    'image/webp',
    'application/pdf',
  };

  final FirebaseFirestore _firestore;
  final FirebaseStorage? _storageOverride;
  final FirebaseFunctions? _functionsOverride;

  InvestidorRepository(
    this._firestore, {
    FirebaseStorage? storage,
    FirebaseFunctions? functions,
  }) : _storageOverride = storage,
       _functionsOverride = functions;

  FirebaseStorage get _storage => _storageOverride ?? FirebaseStorage.instance;
  FirebaseFunctions get _functions =>
      _functionsOverride ?? FirebaseFunctions.instance;

  CollectionReference<Map<String, dynamic>> get _investidoresRef =>
      _firestore.collection('investidores');

  CollectionReference<Map<String, dynamic>> get _aportesRef =>
      _firestore.collection('aportes');

  CollectionReference<Map<String, dynamic>> get _documentosRef =>
      _firestore.collection('documentos_investidor');

  CollectionReference<Map<String, dynamic>> get _marcosRef =>
      _firestore.collection('marcos_lote');

  static const int maxStoragePathLength = 500;
  static const int maxNomeArquivoLength = 300;
  static const Set<String> allowedSubfolders = {'documentos', 'contratos'};
  static const Uuid _uuid = Uuid();

  static String _requireNonEmpty(String value, String fieldName) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(value, fieldName, '$fieldName é obrigatório.');
    }
    return trimmed;
  }

  static String _requireLengthRange(
    String value,
    String fieldName, {
    int min = 1,
    int? max,
  }) {
    final trimmed = _requireNonEmpty(value, fieldName);
    if (trimmed.length < min || (max != null && trimmed.length > max)) {
      throw ArgumentError.value(
        value,
        fieldName,
        max == null
            ? '$fieldName deve ter no mínimo $min caracteres.'
            : '$fieldName deve ter entre $min e $max caracteres.',
      );
    }
    return trimmed;
  }

  static String _truncatePreservingExtension(String fileName, int maxLength) {
    if (fileName.length <= maxLength) return fileName;
    if (maxLength <= 0) return '';
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex > 0 && dotIndex < fileName.length - 1) {
      final ext = fileName.substring(dotIndex);
      if (ext.length < maxLength) {
        return '${fileName.substring(0, maxLength - ext.length)}$ext';
      }
    }
    return fileName.substring(0, maxLength);
  }

  static DadosBancarios _validateDadosBancarios(DadosBancarios dados) {
    final banco = _requireNonEmpty(dados.banco, 'dadosBancarios.banco');
    final agencia = _requireNonEmpty(dados.agencia, 'dadosBancarios.agencia');
    final conta = _requireNonEmpty(dados.conta, 'dadosBancarios.conta');
    final tipoConta = dados.tipoConta.trim().toLowerCase();
    if (tipoConta != 'corrente' && tipoConta != 'poupanca') {
      throw ArgumentError.value(
        dados.tipoConta,
        'dadosBancarios.tipoConta',
        'Tipo de conta inválido. Use "corrente" ou "poupanca".',
      );
    }
    final titularCpf = _requireLengthRange(
      dados.titularCpf,
      'dadosBancarios.titularCpf',
      min: 11,
      max: 14,
    );
    final chavePix = dados.chavePix?.trim();
    return DadosBancarios(
      banco: banco,
      agencia: agencia,
      conta: conta,
      tipoConta: tipoConta,
      chavePix: (chavePix == null || chavePix.isEmpty) ? null : chavePix,
      titularCpf: titularCpf,
    );
  }

  /// Valida tamanho (`0 < size <= 10 MB`) e MIME type permitido no upload.
  static void validarArquivoUpload({
    required int sizeBytes,
    required String contentType,
  }) {
    if (sizeBytes <= 0 || sizeBytes > maxUploadBytes) {
      throw ArgumentError.value(
        sizeBytes,
        'sizeBytes',
        'O arquivo deve ter entre 1 byte e 10 MB.',
      );
    }
    final normalizedType = contentType.trim().toLowerCase();
    if (!allowedContentTypes.contains(normalizedType)) {
      throw ArgumentError.value(
        contentType,
        'contentType',
        'Formato não permitido. Envie JPG, PNG, WebP ou PDF.',
      );
    }
  }

  /// Gera o caminho sanitizado e único no Firebase Storage dentro de `investidores/{uid}`.
  static String gerarStoragePath({
    required String investidorId,
    required String subfolder,
    required String fileName,
    int? timestampMs,
  }) {
    final cleanUid = _requireNonEmpty(investidorId, 'investidorId')
        .replaceAll('..', '_')
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final cleanSubfolder = _requireNonEmpty(subfolder, 'subfolder').toLowerCase();
    if (!allowedSubfolders.contains(cleanSubfolder)) {
      throw ArgumentError.value(
        subfolder,
        'subfolder',
        'Subpasta inválida. Use "documentos" ou "contratos".',
      );
    }

    final baseName = fileName.split('/').last.split(r'\').last.trim();
    var sanitizedName = baseName
        .replaceAll('..', '_')
        .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    if (sanitizedName.isEmpty) {
      sanitizedName = 'arquivo';
    }
    final ts = timestampMs ?? DateTime.now().millisecondsSinceEpoch;
    final uniqueSuffix = _uuid.v4().split('-').first;
    final filePrefix = '${ts}_${uniqueSuffix}_';
    final pathPrefix = 'investidores/$cleanUid/$cleanSubfolder/$filePrefix';
    final maxFileNameLength = math.min(
      maxNomeArquivoLength - filePrefix.length,
      maxStoragePathLength - pathPrefix.length,
    );
    if (maxFileNameLength <= 0) {
      throw ArgumentError.value(
        investidorId,
        'investidorId',
        'Identificador do investidor excede o tamanho suportado para caminho de arquivo.',
      );
    }
    final truncatedName = _truncatePreservingExtension(
      sanitizedName,
      maxFileNameLength,
    );
    return '$pathPrefix$truncatedName';
  }

  // ---------------------------------------------------------------------------
  // Perfil / Onboarding
  // ---------------------------------------------------------------------------

  static String _traduzirErroAdminCreateInvestidor(
    FirebaseFunctionsException e,
  ) {
    final msg = e.message?.trim();
    final hasMessage = msg != null && msg.isNotEmpty;
    switch (e.code) {
      case 'already-exists':
        return hasMessage
            ? msg
            : 'Já existe uma conta cadastrada com este e-mail.';
      case 'permission-denied':
        return hasMessage
            ? msg
            : 'Você não tem permissão para cadastrar investidor nesta construtora.';
      case 'invalid-argument':
        return hasMessage
            ? msg
            : 'Dados inválidos para o cadastro do investidor.';
      case 'not-found':
        return hasMessage ? msg : 'Construtora não encontrada ou inativa.';
      case 'unauthenticated':
        return 'Sessão expirada. Faça login novamente.';
      case 'unavailable':
        return 'Serviço temporariamente indisponível. Tente novamente.';
      default:
        return hasMessage ? msg : 'Não foi possível cadastrar o investidor.';
    }
  }

  /// Lista construtoras ativas disponíveis para onboarding público de investidores.
  Future<List<ConstrutoraPublica>> listarConstrutorasPublicas() async {
    try {
      final result = await _functions
          .httpsCallable('listPublicConstrutoras')
          .call();
      final rawData = result.data;
      if (rawData is! Map) {
        return const [];
      }
      final data = Map<String, dynamic>.from(rawData);
      final rawList = data['construtoras'];
      if (rawList is! List) {
        return const [];
      }
      final list = rawList
          .whereType<Map>()
          .map(
            (item) => ConstrutoraPublica.fromMap(
              Map<String, dynamic>.from(item),
            ),
          )
          .where((item) => item.id.isNotEmpty)
          .toList();
      list.sort(
        (a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()),
      );
      return list;
    } on FirebaseFunctionsException catch (e) {
      final msg = e.message?.trim();
      throw Exception(
        (msg != null && msg.isNotEmpty)
            ? msg
            : 'Não foi possível carregar as construtoras disponíveis.',
      );
    }
  }

  /// Cadastra diretamente um investidor via Cloud Function administrativa.
  Future<CadastroInvestidorAdminResult> cadastrarInvestidorPeloAdmin({
    required String construtoraId,
    required String nome,
    required String email,
    required String cpf,
    required String telefone,
    StatusAprovacao statusAprovacao = StatusAprovacao.aprovado,
    String? senhaProvisoria,
  }) async {
    final cleanConstrutoraId = _requireLengthRange(
      construtoraId,
      'construtoraId',
      max: 128,
    );
    final cleanNome = _requireLengthRange(nome, 'nome', max: 200);
    final cleanEmail = _requireLengthRange(
      email,
      'email',
      max: 254,
    ).toLowerCase();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(cleanEmail)) {
      throw ArgumentError.value(email, 'email', 'E-mail inválido.');
    }

    final rawCpf = _requireNonEmpty(cpf, 'cpf');
    final cleanCpf = rawCpf.replaceAll(RegExp(r'\D'), '');
    if (cleanCpf.length != 11) {
      throw ArgumentError.value(
        cpf,
        'cpf',
        'CPF deve conter exatamente 11 dígitos.',
      );
    }

    final cleanTelefone = _requireLengthRange(
      telefone,
      'telefone',
      min: 8,
      max: 30,
    );

    if (statusAprovacao != StatusAprovacao.aprovado &&
        statusAprovacao != StatusAprovacao.pendente) {
      throw ArgumentError.value(
        statusAprovacao,
        'statusAprovacao',
        'Status de aprovação deve ser "aprovado" ou "pendente".',
      );
    }

    String? cleanSenha;
    if (senhaProvisoria != null && senhaProvisoria.trim().isNotEmpty) {
      if (senhaProvisoria.length < 8 || senhaProvisoria.length > 128) {
        throw ArgumentError.value(
          senhaProvisoria,
          'senhaProvisoria',
          'A senha provisória deve ter entre 8 e 128 caracteres.',
        );
      }
      cleanSenha = senhaProvisoria;
    }

    try {
      final result = await _functions
          .httpsCallable('adminCreateInvestidor')
          .call(<String, dynamic>{
            'construtoraId': cleanConstrutoraId,
            'nome': cleanNome,
            'email': cleanEmail,
            'cpf': cleanCpf,
            'telefone': cleanTelefone,
            'statusAprovacao': statusAprovacao.wireValue,
            'senhaProvisoria': ?cleanSenha,
          });
      final rawData = result.data;
      if (rawData is! Map) {
        throw StateError('Resposta inválida ao cadastrar investidor.');
      }
      return CadastroInvestidorAdminResult.fromMap(
        Map<String, dynamic>.from(rawData),
      );
    } on FirebaseFunctionsException catch (e) {
      throw Exception(_traduzirErroAdminCreateInvestidor(e));
    }
  }

  Stream<InvestidorProfile?> watchInvestidorProfile(String uid) {
    final cleanUid = uid.trim();
    if (cleanUid.isEmpty) return Stream.value(null);
    return _investidoresRef.doc(cleanUid).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return InvestidorProfile.fromFirestore(doc);
    });
  }

  Future<InvestidorProfile?> getInvestidorProfile(String uid) async {
    final cleanUid = uid.trim();
    if (cleanUid.isEmpty) return null;
    final doc = await _investidoresRef.doc(cleanUid).get();
    if (!doc.exists || doc.data() == null) return null;
    return InvestidorProfile.fromFirestore(doc);
  }

  Stream<List<InvestidorProfile>> watchInvestidoresByConstrutora(
    String construtoraId,
  ) {
    final cleanConstrutoraId = construtoraId.trim();
    if (cleanConstrutoraId.isEmpty) return Stream.value(const []);
    return _investidoresRef
        .where('construtora_id', isEqualTo: cleanConstrutoraId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map(InvestidorProfile.fromFirestore)
              .toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  /// Cria o perfil inicial do investidor de forma atômica, forçando status
  /// `pendente`, `docsPendentesCount = 0` e `lotesVinculados = []`, e evitando
  /// sobrescrever um perfil já existente.
  Future<void> criarPerfilInvestidor(InvestidorProfile profile) async {
    final cleanUid = _requireNonEmpty(profile.uid, 'profile.uid');
    final cleanConstrutoraId = _requireLengthRange(
      profile.construtoraId,
      'profile.construtoraId',
      max: 128,
    );
    final cleanNome = _requireLengthRange(
      profile.nome,
      'profile.nome',
      max: 200,
    );
    final cleanEmail = _requireLengthRange(
      profile.email,
      'profile.email',
      max: 254,
    ).toLowerCase();
    final cleanCpf = _requireLengthRange(
      profile.cpf,
      'profile.cpf',
      min: 11,
      max: 14,
    );
    final cleanTelefone = profile.telefone.trim();

    final sanitized = profile.copyWith(
      uid: cleanUid,
      construtoraId: cleanConstrutoraId,
      nome: cleanNome,
      email: cleanEmail,
      cpf: cleanCpf,
      telefone: cleanTelefone,
      statusAprovacao: StatusAprovacao.pendente,
      docsPendentesCount: 0,
      lotesVinculados: const [],
    );

    final docRef = _investidoresRef.doc(cleanUid);
    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      if (snap.exists) {
        throw StateError('Perfil de investidor já existe: $cleanUid');
      }
      tx.set(docRef, sanitized.toMap());
    });
  }

  Future<void> atualizarDadosBancarios(
    String uid,
    DadosBancarios dadosBancarios,
  ) async {
    final cleanUid = _requireNonEmpty(uid, 'uid');
    final validated = _validateDadosBancarios(dadosBancarios);
    await _investidoresRef.doc(cleanUid).update({
      'dados_bancarios': validated.toMap(),
      'updated_at': Timestamp.fromDate(DateTime.now()),
    });
  }

  Future<void> atualizarPerfilBasico(
    String uid,
    String nome,
    String telefone, {
    DadosBancarios? dadosBancarios,
  }) async {
    final cleanUid = _requireNonEmpty(uid, 'uid');
    final cleanNome = _requireLengthRange(nome, 'nome', max: 200);
    final validatedBank = dadosBancarios != null
        ? _validateDadosBancarios(dadosBancarios)
        : null;
    final updates = <String, dynamic>{
      'nome': cleanNome,
      'telefone': telefone.trim(),
      'updated_at': Timestamp.fromDate(DateTime.now()),
      if (validatedBank != null) 'dados_bancarios': validatedBank.toMap(),
    };
    await _investidoresRef.doc(cleanUid).update(updates);
  }

  Future<void> atualizarStatusAprovacao(
    String uid,
    StatusAprovacao status,
  ) async {
    final cleanUid = _requireNonEmpty(uid, 'uid');
    await _investidoresRef.doc(cleanUid).update({
      'status_aprovacao': status.wireValue,
      'updated_at': Timestamp.fromDate(DateTime.now()),
    });
  }

  // ---------------------------------------------------------------------------
  // Aportes
  // ---------------------------------------------------------------------------

  Stream<List<Aporte>> watchAportesDoInvestidor(String investidorId) {
    final cleanId = investidorId.trim();
    if (cleanId.isEmpty) return Stream.value(const []);
    return _aportesRef
        .where('investidor_id', isEqualTo: cleanId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs.map(Aporte.fromFirestore).toList();
          list.sort((a, b) => a.dataVencimento.compareTo(b.dataVencimento));
          return list;
        });
  }

  Stream<List<Aporte>> watchAportesByConstrutora(String construtoraId) {
    final cleanConstrutoraId = construtoraId.trim();
    if (cleanConstrutoraId.isEmpty) return Stream.value(const []);
    return _aportesRef
        .where('construtora_id', isEqualTo: cleanConstrutoraId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs.map(Aporte.fromFirestore).toList();
          list.sort((a, b) => a.dataVencimento.compareTo(b.dataVencimento));
          return list;
        });
  }

  /// Cria um novo aporte e vincula o lote em `investidores/{uid}.lotes_vinculados`
  /// em um único `WriteBatch` atômico.
  Future<Aporte> criarAporte({
    String? id,
    required String construtoraId,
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
    DateTime? referencia,
  }) async {
    final cleanConstrutoraId = _requireNonEmpty(construtoraId, 'construtoraId');
    final cleanInvestidorId = _requireNonEmpty(investidorId, 'investidorId');
    final cleanInvestidorNome = _requireNonEmpty(
      investidorNome,
      'investidorNome',
    );
    final cleanEmpreendimentoId = _requireNonEmpty(
      empreendimentoId,
      'empreendimentoId',
    );
    final cleanLoteId = _requireNonEmpty(loteId, 'loteId');
    final cleanLoteIdentificacao = _requireNonEmpty(
      loteIdentificacao,
      'loteIdentificacao',
    );

    if (!valorAportado.isFinite ||
        !(valorAportado * 100).isFinite ||
        (valorAportado * 100).round() <= 0) {
      throw ArgumentError.value(
        valorAportado,
        'valorAportado',
        'O valor do aporte deve ser maior que zero.',
      );
    }
    if (prazoMeses <= 0) {
      throw ArgumentError.value(
        prazoMeses,
        'prazoMeses',
        'O prazo em meses deve ser maior que zero.',
      );
    }

    final docRef = (id != null && id.trim().isNotEmpty)
        ? _aportesRef.doc(id.trim())
        : _aportesRef.doc();
    final now = DateTime.now();

    final aporte = Aporte.criar(
      id: docRef.id,
      construtoraId: cleanConstrutoraId,
      investidorId: cleanInvestidorId,
      investidorNome: cleanInvestidorNome,
      empreendimentoId: cleanEmpreendimentoId,
      loteId: cleanLoteId,
      loteIdentificacao: cleanLoteIdentificacao,
      valorAportado: valorAportado,
      taxaRetornoPercentual: taxaRetornoPercentual,
      dataInicio: dataInicio,
      prazoMeses: prazoMeses,
      contratoStoragePath: contratoStoragePath,
      createdAt: now,
      referencia: referencia,
    );

    final batch = _firestore.batch();
    batch.set(docRef, aporte.toMap());
    batch.update(_investidoresRef.doc(cleanInvestidorId), {
      'lotes_vinculados': FieldValue.arrayUnion([cleanLoteId]),
      'updated_at': Timestamp.fromDate(now),
    });
    await batch.commit();

    return aporte;
  }

  Future<void> liquidarAporte(String aporteId) async {
    final cleanId = _requireNonEmpty(aporteId, 'aporteId');
    final docRef = _aportesRef.doc(cleanId);
    await _firestore.runTransaction((tx) async {
      final doc = await tx.get(docRef);
      final data = doc.data();
      if (!doc.exists || data == null) {
        throw StateError('Aporte não encontrado: $cleanId');
      }
      final rawStatus = data['status']?.toString().trim().toLowerCase();
      if (rawStatus != StatusAporte.ativo.wireValue &&
          rawStatus != StatusAporte.vencendo.wireValue) {
        throw StateError(
          'Aporte $cleanId já está ${rawStatus ?? 'em status inválido'}.',
        );
      }
      tx.update(docRef, {'status': StatusAporte.liquidado.wireValue});
    });
  }

  /// Marca o aporte anterior como `renovado`, cria o novo aporte e sincroniza
  /// `lotes_vinculados` em uma única transação atômica.
  Future<Aporte> renovarAporte({
    required String aporteAnteriorId,
    String? novoAporteId,
    double? novoValorAportado,
    double? novaTaxaRetornoPercentual,
    DateTime? novaDataInicio,
    int? novoPrazoMeses,
    String? novoContratoStoragePath,
    DateTime? referencia,
  }) async {
    final cleanAnteriorId = _requireNonEmpty(
      aporteAnteriorId,
      'aporteAnteriorId',
    );
    final novoDocRef = (novoAporteId != null && novoAporteId.trim().isNotEmpty)
        ? _aportesRef.doc(novoAporteId.trim())
        : _aportesRef.doc();
    if (novoDocRef.id == cleanAnteriorId) {
      throw ArgumentError.value(
        novoAporteId,
        'novoAporteId',
        'O novo aporte deve possuir um ID diferente do aporte anterior.',
      );
    }

    final anteriorRef = _aportesRef.doc(cleanAnteriorId);
    return _firestore.runTransaction((tx) async {
      final anteriorDoc = await tx.get(anteriorRef);
      final anteriorData = anteriorDoc.data();
      if (!anteriorDoc.exists || anteriorData == null) {
        throw StateError('Aporte anterior não encontrado: $cleanAnteriorId');
      }

      final rawStatus = anteriorData['status']?.toString().trim().toLowerCase();
      if (rawStatus != StatusAporte.ativo.wireValue &&
          rawStatus != StatusAporte.vencendo.wireValue) {
        throw StateError(
          'Aporte $cleanAnteriorId já está ${rawStatus ?? 'em status inválido'}.',
        );
      }

      final anterior = Aporte.fromFirestore(anteriorDoc);
      final valor = novoValorAportado ?? anterior.valorAportado;
      final taxa = novaTaxaRetornoPercentual ?? anterior.taxaRetornoPercentual;
      final inicio = novaDataInicio ?? DateTime.now();
      final prazo = novoPrazoMeses ?? anterior.prazoMeses;

      if (!valor.isFinite ||
          !(valor * 100).isFinite ||
          (valor * 100).round() <= 0) {
        throw ArgumentError.value(
          valor,
          'novoValorAportado',
          'O novo valor aportado deve ser maior que zero.',
        );
      }
      if (!taxa.isFinite || taxa < 0) {
        throw ArgumentError.value(
          taxa,
          'novaTaxaRetornoPercentual',
          'A taxa de retorno deve ser um número finito não negativo.',
        );
      }
      if (prazo <= 0) {
        throw ArgumentError.value(
          prazo,
          'novoPrazoMeses',
          'O novo prazo em meses deve ser maior que zero.',
        );
      }

      final investidorId = anterior.investidorId.trim();
      final investidorRef = investidorId.isNotEmpty
          ? _investidoresRef.doc(investidorId)
          : null;
      final investidorSnap =
          investidorRef != null ? await tx.get(investidorRef) : null;

      final now = DateTime.now();
      final contratoPath = (novoContratoStoragePath != null &&
              novoContratoStoragePath.trim().isNotEmpty)
          ? novoContratoStoragePath.trim()
          : anterior.contratoStoragePath;

      final novoAporte = Aporte.criar(
        id: novoDocRef.id,
        construtoraId: anterior.construtoraId,
        investidorId: anterior.investidorId,
        investidorNome: anterior.investidorNome,
        empreendimentoId: anterior.empreendimentoId,
        loteId: anterior.loteId,
        loteIdentificacao: anterior.loteIdentificacao,
        valorAportado: valor,
        taxaRetornoPercentual: taxa,
        dataInicio: inicio,
        prazoMeses: prazo,
        contratoStoragePath: contratoPath,
        createdAt: now,
        referencia: referencia,
      );

      tx.update(anteriorRef, {'status': StatusAporte.renovado.wireValue});
      tx.set(novoDocRef, novoAporte.toMap());
      if (investidorRef != null &&
          investidorSnap != null &&
          investidorSnap.exists &&
          anterior.loteId.trim().isNotEmpty) {
        tx.update(investidorRef, {
          'lotes_vinculados': FieldValue.arrayUnion([anterior.loteId]),
          'updated_at': Timestamp.fromDate(now),
        });
      }

      return novoAporte;
    });
  }

  Future<void> atualizarContratoAporte(
    String aporteId,
    String contratoStoragePath,
  ) async {
    final cleanId = _requireNonEmpty(aporteId, 'aporteId');
    final cleanPath = _requireNonEmpty(
      contratoStoragePath,
      'contratoStoragePath',
    );
    await _aportesRef.doc(cleanId).update({
      'contrato_storage_path': cleanPath,
    });
  }

  // ---------------------------------------------------------------------------
  // Documentos & Storage
  // ---------------------------------------------------------------------------

  Stream<List<DocumentoInvestidor>> watchDocumentosDoInvestidor(
    String investidorId,
  ) {
    final cleanId = investidorId.trim();
    if (cleanId.isEmpty) return Stream.value(const []);
    return _documentosRef
        .where('investidor_id', isEqualTo: cleanId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map(DocumentoInvestidor.fromFirestore)
              .toList();
          list.sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
          return list;
        });
  }

  Stream<List<DocumentoInvestidor>> watchDocumentosByConstrutora(
    String construtoraId, {
    StatusDoc? status,
  }) {
    final cleanConstrutoraId = construtoraId.trim();
    if (cleanConstrutoraId.isEmpty) return Stream.value(const []);
    Query<Map<String, dynamic>> query = _documentosRef.where(
      'construtora_id',
      isEqualTo: cleanConstrutoraId,
    );
    if (status != null) {
      query = query.where('status', isEqualTo: status.wireValue);
    }
    return query.snapshots().map((snapshot) {
      final list = snapshot.docs
          .map(DocumentoInvestidor.fromFirestore)
          .toList();
      list.sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
      return list;
    });
  }

  /// Faz upload validado (até 10 MB, JPG/PNG/WebP/PDF) para o Storage do investidor.
  Future<String> uploadArquivoInvestidor({
    required String investidorId,
    required String subfolder,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
  }) async {
    validarArquivoUpload(
      sizeBytes: bytes.lengthInBytes,
      contentType: contentType,
    );
    final storagePath = gerarStoragePath(
      investidorId: investidorId,
      subfolder: subfolder,
      fileName: fileName,
    );
    final normalizedType = contentType.trim().toLowerCase();
    await _storage
        .ref()
        .child(storagePath)
        .putData(bytes, SettableMetadata(contentType: normalizedType));
    return storagePath;
  }

  Future<String> getDownloadUrl(String storagePath) async {
    final cleanPath = _requireNonEmpty(storagePath, 'storagePath');
    return _storage.ref().child(cleanPath).getDownloadURL();
  }

  Future<void> deleteArquivoInvestidor(String storagePath) async {
    final cleanPath = _requireNonEmpty(storagePath, 'storagePath');
    await _storage.ref().child(cleanPath).delete();
  }

  Future<DocumentoInvestidor> registrarDocumentoInvestidor({
    String? id,
    required String construtoraId,
    required String investidorId,
    required TipoDoc tipo,
    required String nomeArquivo,
    required String storagePath,
    StatusDoc status = StatusDoc.emAnalise,
    DateTime? uploadedAt,
  }) async {
    final cleanConstrutoraId = _requireLengthRange(
      construtoraId,
      'construtoraId',
      max: 128,
    );
    final cleanInvestidorId = _requireLengthRange(
      investidorId,
      'investidorId',
      max: 128,
    );
    final cleanNome = _truncatePreservingExtension(
      _requireNonEmpty(nomeArquivo, 'nomeArquivo'),
      maxNomeArquivoLength,
    );
    final cleanPath = _requireLengthRange(
      storagePath,
      'storagePath',
      max: maxStoragePathLength,
    );

    final docRef = (id != null && id.trim().isNotEmpty)
        ? _documentosRef.doc(id.trim())
        : _documentosRef.doc();

    final documento = DocumentoInvestidor(
      id: docRef.id,
      construtoraId: cleanConstrutoraId,
      investidorId: cleanInvestidorId,
      tipo: tipo,
      nomeArquivo: cleanNome,
      storagePath: cleanPath,
      status: status,
      uploadedAt: uploadedAt ?? DateTime.now(),
    );

    await docRef.set(documento.toMap());
    return documento;
  }

  /// Audita um documento, exigindo `StatusDoc.aprovado` ou
  /// `StatusDoc.rejeitado`, `motivoRejeicao` ao rejeitar e limpando o campo
  /// ao aprovar.
  Future<void> revisarDocumento(
    String documentoId,
    StatusDoc novoStatus,
    String reviewerUid, {
    String? motivoRejeicao,
  }) async {
    final cleanDocId = _requireNonEmpty(documentoId, 'documentoId');
    final cleanReviewer = _requireNonEmpty(reviewerUid, 'reviewerUid');

    if (novoStatus != StatusDoc.aprovado && novoStatus != StatusDoc.rejeitado) {
      throw ArgumentError.value(
        novoStatus,
        'novoStatus',
        'A revisão deve definir o status como aprovado ou rejeitado.',
      );
    }

    if (novoStatus == StatusDoc.rejeitado &&
        (motivoRejeicao == null || motivoRejeicao.trim().isEmpty)) {
      throw ArgumentError.value(
        motivoRejeicao,
        'motivoRejeicao',
        'Informe o motivo da rejeição do documento.',
      );
    }

    final updates = <String, dynamic>{
      'status': novoStatus.wireValue,
      'reviewed_by': cleanReviewer,
      if (novoStatus == StatusDoc.rejeitado)
        'motivo_rejeicao': motivoRejeicao!.trim()
      else
        'motivo_rejeicao': FieldValue.delete(),
    };

    await _documentosRef.doc(cleanDocId).update(updates);
  }

  // ---------------------------------------------------------------------------
  // Obra & Marcos
  // ---------------------------------------------------------------------------

  Stream<List<MarcoLoteInvestidor>> watchMarcosDoLote(
    String construtoraId,
    String loteId, {
    bool apenasVisiveisInvestidor = true,
  }) {
    final cleanConstrutoraId = construtoraId.trim();
    final cleanLoteId = loteId.trim();
    if (cleanConstrutoraId.isEmpty || cleanLoteId.isEmpty) {
      return Stream.value(const []);
    }

    Query<Map<String, dynamic>> query = _marcosRef
        .where('construtora_id', isEqualTo: cleanConstrutoraId)
        .where('lote_id', isEqualTo: cleanLoteId);
    if (apenasVisiveisInvestidor) {
      query = query.where('visivel_investidor', isEqualTo: true);
    }

    return query.snapshots().map((snapshot) {
      final list = snapshot.docs
          .map(MarcoLoteInvestidor.fromFirestore)
          .toList();
      list.sort((a, b) => b.dataEvento.compareTo(a.dataEvento));
      return list;
    });
  }

  Future<MarcoLoteInvestidor> publicarMarcoLote({
    String? id,
    required String construtoraId,
    required String loteId,
    required String titulo,
    required String descricao,
    required String categoria,
    bool visivelInvestidor = true,
    required DateTime dataEvento,
    required String autorId,
  }) async {
    final cleanConstrutoraId = _requireNonEmpty(construtoraId, 'construtoraId');
    final cleanLoteId = _requireNonEmpty(loteId, 'loteId');
    final cleanTitulo = _requireNonEmpty(titulo, 'titulo');
    final cleanAutorId = _requireNonEmpty(autorId, 'autorId');
    if (!MarcoLoteInvestidor.categoriasValidas.contains(categoria)) {
      throw ArgumentError.value(
        categoria,
        'categoria',
        'Categoria inválida. Use: ${MarcoLoteInvestidor.categoriasValidas.join(', ')}.',
      );
    }

    final docRef = (id != null && id.trim().isNotEmpty)
        ? _marcosRef.doc(id.trim())
        : _marcosRef.doc();

    final marco = MarcoLoteInvestidor(
      id: docRef.id,
      construtoraId: cleanConstrutoraId,
      loteId: cleanLoteId,
      titulo: cleanTitulo,
      descricao: descricao.trim(),
      categoria: categoria,
      visivelInvestidor: visivelInvestidor,
      dataEvento: dataEvento,
      autorId: cleanAutorId,
    );

    await docRef.set(marco.toMap());
    return marco;
  }

  Stream<Lote?> watchLoteParaInvestidor(String loteId) {
    final cleanLoteId = loteId.trim();
    if (cleanLoteId.isEmpty) return Stream.value(null);
    return _firestore.collection('lotes').doc(cleanLoteId).snapshots().map((
      doc,
    ) {
      final raw = doc.data();
      if (!doc.exists || raw == null) return null;
      final data = Map<String, dynamic>.from(raw);
      data['id'] ??= doc.id;
      return Lote.fromJson(data).copyWith(id: doc.id);
    });
  }

  Stream<List<Etapa>> watchEtapasDoLoteParaInvestidor(
    String construtoraId,
    String loteId,
  ) {
    final cleanConstrutoraId = construtoraId.trim();
    final cleanLoteId = loteId.trim();
    if (cleanConstrutoraId.isEmpty || cleanLoteId.isEmpty) {
      return Stream.value(const []);
    }
    return _firestore
        .collection('etapas')
        .where('construtoraId', isEqualTo: cleanConstrutoraId)
        .where('loteId', isEqualTo: cleanLoteId)
        .snapshots()
        .map((snapshot) {
          final etapas = snapshot.docs
              .map((doc) {
                final data = Map<String, dynamic>.from(doc.data());
                data['id'] ??= doc.id;
                return Etapa.fromJson(data).copyWith(id: doc.id);
              })
              .toList();
          etapas.sort((a, b) => a.ordem.compareTo(b.ordem));
          return etapas;
        });
  }
}
