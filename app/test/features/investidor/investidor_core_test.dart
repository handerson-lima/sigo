// ignore_for_file: subtype_of_sealed_class
import 'dart:async';
import 'dart:typed_data';

import 'package:app/src/features/authentication/data/auth_repository.dart';
import 'package:app/src/features/etapas/domain/etapa.dart';
import 'package:app/src/features/investidor/application/investidor_providers.dart';
import 'package:app/src/features/investidor/data/investidor_repository.dart';
import 'package:app/src/features/investidor/domain/investidor_models.dart';
import 'package:app/src/features/lotes/domain/lote.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthUser implements User {
  @override
  final String uid;

  @override
  final String? email;

  _FakeAuthUser(this.uid) : email = '$uid@teste.com';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeTaskSnapshot extends Fake implements TaskSnapshot {}

class _RecordingUploadTask extends Fake implements UploadTask {
  @override
  Future<T> then<T>(
    FutureOr<T> Function(TaskSnapshot) onValue, {
    Function? onError,
  }) => Future<T>.value(onValue(_FakeTaskSnapshot()));
}

class _RecordedUpload {
  final String path;
  final Uint8List bytes;
  final SettableMetadata? metadata;

  _RecordedUpload({
    required this.path,
    required this.bytes,
    required this.metadata,
  });
}

class _RecordingReference extends Fake implements Reference {
  final String _path;
  final _RecordingFirebaseStorage _storage;

  _RecordingReference(this._path, this._storage);

  @override
  Reference child(String path) {
    final nextPath = _path.isEmpty ? path : '$_path/$path';
    return _RecordingReference(nextPath, _storage);
  }

  @override
  UploadTask putData(Uint8List data, [SettableMetadata? metadata]) {
    _storage.uploads.add(
      _RecordedUpload(path: _path, bytes: data, metadata: metadata),
    );
    return _RecordingUploadTask();
  }

  @override
  Future<String> getDownloadURL() async {
    _storage.downloadUrlQueries.add(_path);
    return 'https://storage.sigo.test/$_path';
  }

  @override
  Future<void> delete() async {
    if (_storage.deleteError != null) {
      throw _storage.deleteError!;
    }
    _storage.deletes.add(_path);
  }
}

class _RecordingFirebaseStorage extends Fake implements FirebaseStorage {
  final List<_RecordedUpload> uploads = [];
  final List<String> deletes = [];
  final List<String> downloadUrlQueries = [];
  Object? deleteError;

  @override
  Reference ref([String? path]) => _RecordingReference(path ?? '', this);
}

class _FailingRegistrarInvestidorRepository extends InvestidorRepository {
  _FailingRegistrarInvestidorRepository(super.firestore, {super.storage});

  @override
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
    throw StateError('Falha simulada ao persistir documento no Firestore');
  }
}

void main() {
  group('Enums e serialização snake_case', () {
    test('StatusAprovacao serializa e desserializa com fallback seguro', () {
      expect(StatusAprovacao.pendente.wireValue, 'pendente');
      expect(StatusAprovacao.aprovado.wireValue, 'aprovado');
      expect(StatusAprovacao.bloqueado.wireValue, 'bloqueado');

      expect(StatusAprovacao.pendente.label, 'Pendente');
      expect(StatusAprovacao.aprovado.label, 'Aprovado');
      expect(StatusAprovacao.bloqueado.label, 'Bloqueado');

      expect(StatusAprovacao.fromString('aprovado'), StatusAprovacao.aprovado);
      expect(StatusAprovacao.fromString('BLOQUEADO'), StatusAprovacao.bloqueado);
      expect(StatusAprovacao.fromString('desconhecido'), StatusAprovacao.pendente);
      expect(StatusAprovacao.fromString(null), StatusAprovacao.pendente);
    });

    test('StatusAporte serializa e desserializa corretamente', () {
      expect(StatusAporte.ativo.wireValue, 'ativo');
      expect(StatusAporte.vencendo.wireValue, 'vencendo');
      expect(StatusAporte.liquidado.wireValue, 'liquidado');
      expect(StatusAporte.renovado.wireValue, 'renovado');

      expect(StatusAporte.fromString('vencendo'), StatusAporte.vencendo);
      expect(StatusAporte.fromString('liquidado'), StatusAporte.liquidado);
      expect(StatusAporte.fromString('renovado'), StatusAporte.renovado);
      expect(StatusAporte.fromString(null), StatusAporte.ativo);
    });

    test('TipoDoc mapeia snake_case corretamente', () {
      expect(TipoDoc.cnh.wireValue, 'cnh');
      expect(TipoDoc.cpf.wireValue, 'cpf');
      expect(TipoDoc.certidaoCasamento.wireValue, 'certidao_casamento');
      expect(TipoDoc.contratoAssinado.wireValue, 'contrato_assinado');

      expect(TipoDoc.certidaoCasamento.label, 'Certidão de Casamento');
      expect(TipoDoc.contratoAssinado.label, 'Contrato Assinado');

      expect(
        TipoDoc.fromString('certidao_casamento'),
        TipoDoc.certidaoCasamento,
      );
      expect(
        TipoDoc.fromString('contrato_assinado'),
        TipoDoc.contratoAssinado,
      );
      expect(TipoDoc.fromString('cpf'), TipoDoc.cpf);
    });

    test('StatusDoc mapeia em_analise corretamente', () {
      expect(StatusDoc.pendente.wireValue, 'pendente');
      expect(StatusDoc.emAnalise.wireValue, 'em_analise');
      expect(StatusDoc.aprovado.wireValue, 'aprovado');
      expect(StatusDoc.rejeitado.wireValue, 'rejeitado');

      expect(StatusDoc.emAnalise.label, 'Em Análise');
      expect(StatusDoc.fromString('em_analise'), StatusDoc.emAnalise);
      expect(StatusDoc.fromString('rejeitado'), StatusDoc.rejeitado);
    });
  });

  group('Models, datas (Timestamp e ISO String) e igualdade', () {
    test('InvestidorProfile roundtrip com Timestamp e String ISO-8601', () {
      final createdAt = DateTime.utc(2026, 3, 1, 10, 30);
      final updatedAt = DateTime.utc(2026, 3, 2, 15, 45);
      final profile = InvestidorProfile(
        uid: 'inv_1',
        nome: 'Carlos Silva',
        email: 'carlos@exemplo.com',
        cpf: '123.456.789-00',
        telefone: '(11) 99999-0000',
        statusAprovacao: StatusAprovacao.aprovado,
        dadosBancarios: const DadosBancarios(
          banco: 'Itaú',
          agencia: '1234',
          conta: '56789-0',
          tipoConta: 'corrente',
          chavePix: 'carlos@exemplo.com',
          titularCpf: '123.456.789-00',
        ),
        docsPendentesCount: 2,
        construtoraId: 'c1',
        lotesVinculados: const ['lote_1', 'lote_2'],
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

      final map = profile.toMap();
      expect(map['created_at'], isA<Timestamp>());
      expect(map['updated_at'], isA<Timestamp>());
      expect(map['status_aprovacao'], 'aprovado');
      expect(map['construtora_id'], 'c1');
      expect(map['lotes_vinculados'], ['lote_1', 'lote_2']);

      final fromTimestamp = InvestidorProfile.fromMap(map);
      expect(fromTimestamp, profile);

      final isoMap = Map<String, dynamic>.from(map)
        ..['created_at'] = createdAt.toIso8601String()
        ..['updated_at'] = updatedAt.toIso8601String();
      final fromIso = InvestidorProfile.fromMap(isoMap);
      expect(fromIso, profile);
    });

    test('DocumentoInvestidor e MarcoLoteInvestidor roundtrip', () {
      final uploadedAt = DateTime.utc(2026, 4, 10, 9);
      final doc = DocumentoInvestidor(
        id: 'doc_1',
        construtoraId: 'c1',
        investidorId: 'inv_1',
        tipo: TipoDoc.certidaoCasamento,
        nomeArquivo: 'certidao.pdf',
        storagePath: 'investidores/inv_1/docs/certidao.pdf',
        status: StatusDoc.emAnalise,
        uploadedAt: uploadedAt,
      );

      final docMap = doc.toMap();
      expect(docMap['tipo'], 'certidao_casamento');
      expect(docMap['status'], 'em_analise');
      expect(docMap['uploaded_at'], isA<Timestamp>());
      expect(DocumentoInvestidor.fromMap(docMap), doc);

      final dataEvento = DateTime.utc(2026, 5, 1);
      final marco = MarcoLoteInvestidor(
        id: 'm_1',
        construtoraId: 'c1',
        loteId: 'lote_1',
        titulo: 'Fundação concluída',
        descricao: 'Concretagem finalizada com sucesso.',
        categoria: 'obra',
        visivelInvestidor: true,
        dataEvento: dataEvento,
        autorId: 'admin_1',
      );
      expect(MarcoLoteInvestidor.categoriasValidas, [
        'obra',
        'burocratico',
        'comercial',
      ]);
      expect(MarcoLoteInvestidor.fromMap(marco.toMap()), marco);

      final aporte = Aporte.criar(
        id: 'ap_rt',
        construtoraId: 'c1',
        investidorId: 'inv_1',
        investidorNome: 'Carlos Silva',
        empreendimentoId: 'emp_1',
        loteId: 'lote_1',
        loteIdentificacao: 'Q1-L01',
        valorAportado: 25000,
        taxaRetornoPercentual: 12,
        dataInicio: DateTime.utc(2026, 2, 1),
        prazoMeses: 6,
        createdAt: DateTime.utc(2026, 2, 1, 8),
        referencia: DateTime.utc(2026, 2, 1),
      );
      final aporteMap = aporte.toMap();
      expect(Aporte.fromMap(aporteMap), aporte);
      final aporteIsoMap = Map<String, dynamic>.from(aporteMap)
        ..['data_inicio'] = aporte.dataInicio.toIso8601String()
        ..['data_vencimento'] = aporte.dataVencimento.toIso8601String()
        ..['created_at'] = aporte.createdAt.toIso8601String();
      expect(Aporte.fromMap(aporteIsoMap), aporte);
    });

    test('_readDateSafe aplica fallback para datas malformadas e fromMap ignora NaN/Infinity',
        () {
      final epoch = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

      final profile = InvestidorProfile.fromMap({
        'uid': 'inv_bad',
        'docs_pendentes_count': double.nan,
        'created_at': 'data-invalida',
        'updated_at': 12345,
      });
      expect(profile.createdAt, epoch);
      expect(profile.updatedAt, epoch);
      expect(profile.docsPendentesCount, 0);

      final aporte = Aporte.fromMap({
        'id': 'ap_bad',
        'valor_aportado': double.infinity,
        'taxa_retorno_percentual': double.nan,
        'lucro_estimado': double.negativeInfinity,
        'valor_total_receber': '100',
        'prazo_meses': double.nan,
        'data_inicio': 'invalida',
        'data_vencimento': '',
        'created_at': null,
      });
      expect(aporte.valorAportado, 0.0);
      expect(aporte.taxaRetornoPercentual, 0.0);
      expect(aporte.lucroEstimado, 0.0);
      expect(aporte.valorTotalReceber, 0.0);
      expect(aporte.prazoMeses, 0);
      expect(aporte.dataInicio, epoch);
      expect(aporte.dataVencimento, epoch);
      expect(aporte.createdAt, epoch);

      final doc = DocumentoInvestidor.fromMap({
        'id': 'doc_bad',
        'uploaded_at': 'nao-e-iso',
      });
      expect(doc.uploadedAt, epoch);

      final marco = MarcoLoteInvestidor.fromMap({
        'id': 'm_bad',
        'data_evento': false,
      });
      expect(marco.dataEvento, epoch);
    });

    test('fromFirestore prioriza doc.id sobre uid/id divergente no payload',
        () async {
      final firestore = FakeFirebaseFirestore();
      final now = DateTime.utc(2026, 4, 1);

      await firestore.collection('investidores').doc('uid_real').set({
        'uid': 'uid_adulterado',
        'nome': 'Investidor',
        'email': 'inv@teste.com',
        'cpf': '12345678901',
        'telefone': '11999999999',
        'status_aprovacao': 'aprovado',
        'construtora_id': 'c1',
        'created_at': Timestamp.fromDate(now),
        'updated_at': Timestamp.fromDate(now),
      });
      await firestore.collection('aportes').doc('ap_real').set({
        'id': 'ap_adulterado',
        'construtora_id': 'c1',
        'investidor_id': 'uid_real',
        'investidor_nome': 'Investidor',
        'empreendimento_id': 'emp_1',
        'lote_id': 'l1',
        'lote_identificacao': 'L1',
        'valor_aportado': 1000,
        'taxa_retorno_percentual': 10,
        'lucro_estimado': 100,
        'valor_total_receber': 1100,
        'data_inicio': Timestamp.fromDate(now),
        'prazo_meses': 6,
        'data_vencimento': Timestamp.fromDate(now),
        'status': 'ativo',
        'created_at': Timestamp.fromDate(now),
      });
      await firestore.collection('documentos_investidor').doc('doc_real').set({
        'id': 'doc_adulterado',
        'construtora_id': 'c1',
        'investidor_id': 'uid_real',
        'tipo': 'cnh',
        'nome_arquivo': 'cnh.pdf',
        'storage_path': 'investidores/uid_real/documentos/cnh.pdf',
        'status': 'em_analise',
        'uploaded_at': Timestamp.fromDate(now),
      });
      await firestore.collection('marcos_lote').doc('marco_real').set({
        'id': 'marco_adulterado',
        'construtora_id': 'c1',
        'lote_id': 'l1',
        'titulo': 'Marco',
        'descricao': 'Desc',
        'categoria': 'obra',
        'visivel_investidor': true,
        'data_evento': Timestamp.fromDate(now),
        'autor_id': 'admin_1',
      });

      final invDoc =
          await firestore.collection('investidores').doc('uid_real').get();
      final apDoc = await firestore.collection('aportes').doc('ap_real').get();
      final docDoc = await firestore
          .collection('documentos_investidor')
          .doc('doc_real')
          .get();
      final marcoDoc =
          await firestore.collection('marcos_lote').doc('marco_real').get();

      expect(InvestidorProfile.fromFirestore(invDoc).uid, 'uid_real');
      expect(Aporte.fromFirestore(apDoc).id, 'ap_real');
      expect(DocumentoInvestidor.fromFirestore(docDoc).id, 'doc_real');
      expect(MarcoLoteInvestidor.fromFirestore(marcoDoc).id, 'marco_real');
    });
  });

  group('Cálculos financeiros e de vencimento de Aporte', () {
    test('calcula lucro estimado e valor total arredondados para 2 casas', () {
      final lucro = Aporte.calcularLucroEstimado(100000.0, 14.5);
      expect(lucro, 14500.0);
      expect(Aporte.calcularValorTotalReceber(100000.0, lucro), 114500.0);

      final lucroQuebrado = Aporte.calcularLucroEstimado(1234.56, 12.34);
      // 1234.56 * 0.1234 = 152.344704 -> 152.34
      expect(lucroQuebrado, 152.34);
      expect(
        Aporte.calcularValorTotalReceber(1234.56, lucroQuebrado),
        1386.90,
      );
    });

    test('clamp de fim de mês em ano comum e ano bissexto', () {
      // 31/01/2025 + 1 mês = 28/02/2025 (ano comum)
      expect(
        Aporte.calcularDataVencimento(DateTime.utc(2025, 1, 31, 12), 1),
        DateTime.utc(2025, 2, 28, 12),
      );

      // 31/01/2024 + 1 mês = 29/02/2024 (ano bissexto)
      expect(
        Aporte.calcularDataVencimento(DateTime.utc(2024, 1, 31, 12), 1),
        DateTime.utc(2024, 2, 29, 12),
      );

      // 31/01/2025 + 3 meses = 30/04/2025
      expect(
        Aporte.calcularDataVencimento(DateTime.utc(2025, 1, 31), 3),
        DateTime.utc(2025, 4, 30),
      );

      // 31/10/2025 + 14 meses = 31/12/2026
      expect(
        Aporte.calcularDataVencimento(DateTime.utc(2025, 10, 31), 14),
        DateTime.utc(2026, 12, 31),
      );
    });

    test('Aporte.criar define status vencendo <= 30 dias e ativo > 30 dias', () {
      final vencendo = Aporte.criar(
        id: 'ap_1',
        construtoraId: 'c1',
        investidorId: 'inv_1',
        investidorNome: 'Carlos',
        empreendimentoId: 'emp_1',
        loteId: 'lote_1',
        loteIdentificacao: 'Q1-L05',
        valorAportado: 50000,
        taxaRetornoPercentual: 10,
        dataInicio: DateTime.utc(2026, 1, 1),
        prazoMeses: 1, // vence 2026-02-01 (31 dias a partir de 01/01)
        createdAt: DateTime.utc(2026, 1, 15),
        referencia: DateTime.utc(2026, 1, 15), // faltam 17 dias <= 30
      );
      expect(vencendo.status, StatusAporte.vencendo);
      expect(vencendo.lucroEstimado, 5000.0);
      expect(vencendo.valorTotalReceber, 55000.0);
      expect(
        vencendo.diasRestantes(referencia: DateTime.utc(2026, 1, 15)),
        17,
      );
      expect(
        vencendo.isVencendoEm30Dias(referencia: DateTime.utc(2026, 1, 15)),
        isTrue,
      );

      final ativo = Aporte.criar(
        id: 'ap_2',
        construtoraId: 'c1',
        investidorId: 'inv_1',
        investidorNome: 'Carlos',
        empreendimentoId: 'emp_1',
        loteId: 'lote_1',
        loteIdentificacao: 'Q1-L05',
        valorAportado: 50000,
        taxaRetornoPercentual: 12,
        dataInicio: DateTime.utc(2026, 1, 1),
        prazoMeses: 6, // vence 2026-07-01
        createdAt: DateTime.utc(2026, 1, 1),
        referencia: DateTime.utc(2026, 1, 1),
      );
      expect(ativo.status, StatusAporte.ativo);
      expect(
        ativo.isVencendoEm30Dias(referencia: DateTime.utc(2026, 1, 1)),
        isFalse,
      );
      // Exatamente 30 dias antes do vencimento (01/06/2026) -> alerta true
      expect(
        ativo.isVencendoEm30Dias(referencia: DateTime.utc(2026, 6, 1)),
        isTrue,
      );
      // 31 dias antes (31/05/2026) -> alerta false
      expect(
        ativo.isVencendoEm30Dias(referencia: DateTime.utc(2026, 5, 31)),
        isFalse,
      );
    });

    test('aportes liquidados ou renovados não disparam alerta de vencimento', () {
      final base = Aporte.criar(
        id: 'ap_3',
        construtoraId: 'c1',
        investidorId: 'inv_1',
        investidorNome: 'Carlos',
        empreendimentoId: 'emp_1',
        loteId: 'lote_1',
        loteIdentificacao: 'Q1-L05',
        valorAportado: 10000,
        taxaRetornoPercentual: 10,
        dataInicio: DateTime.utc(2026, 1, 1),
        prazoMeses: 1,
        referencia: DateTime.utc(2026, 1, 20),
      );

      final liquidado = base.copyWith(status: StatusAporte.liquidado);
      final renovado = base.copyWith(status: StatusAporte.renovado);

      expect(
        liquidado.isVencendoEm30Dias(referencia: DateTime.utc(2026, 1, 20)),
        isFalse,
      );
      expect(
        renovado.isVencendoEm30Dias(referencia: DateTime.utc(2026, 1, 20)),
        isFalse,
      );
    });

    test('Aporte.criar rejeita valor 0.004, entradas inválidas e calcula lucro sobre valor arredondado',
        () {
      expect(
        () => Aporte.criar(
          id: 'ap_subcentavo',
          construtoraId: 'c1',
          investidorId: 'inv_1',
          investidorNome: 'Carlos',
          empreendimentoId: 'emp_1',
          loteId: 'l1',
          loteIdentificacao: 'L1',
          valorAportado: 0.004,
          taxaRetornoPercentual: 10,
          dataInicio: DateTime.utc(2026, 1, 1),
          prazoMeses: 6,
        ),
        throwsArgumentError,
      );
      expect(
        () => Aporte.criar(
          id: 'ap_nan',
          construtoraId: 'c1',
          investidorId: 'inv_1',
          investidorNome: 'Carlos',
          empreendimentoId: 'emp_1',
          loteId: 'l1',
          loteIdentificacao: 'L1',
          valorAportado: double.nan,
          taxaRetornoPercentual: 10,
          dataInicio: DateTime.utc(2026, 1, 1),
          prazoMeses: 6,
        ),
        throwsArgumentError,
      );
      expect(
        () => Aporte.criar(
          id: 'ap_prazo_zero',
          construtoraId: 'c1',
          investidorId: 'inv_1',
          investidorNome: 'Carlos',
          empreendimentoId: 'emp_1',
          loteId: 'l1',
          loteIdentificacao: 'L1',
          valorAportado: 1000,
          taxaRetornoPercentual: 10,
          dataInicio: DateTime.utc(2026, 1, 1),
          prazoMeses: 0,
        ),
        throwsArgumentError,
      );

      final arredondado = Aporte.criar(
        id: 'ap_round',
        construtoraId: 'c1',
        investidorId: 'inv_1',
        investidorNome: 'Carlos',
        empreendimentoId: 'emp_1',
        loteId: 'l1',
        loteIdentificacao: 'L1',
        valorAportado: 100.006,
        taxaRetornoPercentual: 10,
        dataInicio: DateTime.utc(2026, 1, 1),
        prazoMeses: 6,
      );
      expect(arredondado.valorAportado, 100.01);
      expect(arredondado.lucroEstimado, 10.0);
      expect(arredondado.valorTotalReceber, 110.01);
    });
  });

  group('InvestidorRepository com FakeFirebaseFirestore', () {
    late FakeFirebaseFirestore firestore;
    late InvestidorRepository repo;

    setUp(() {
      firestore = FakeFirebaseFirestore();
      repo = InvestidorRepository(firestore);
    });

    test('criarPerfilInvestidor força pendente, 0 pendencias e lotes vazios, normaliza e bloqueia duplicado',
        () async {
      final now = DateTime.utc(2026, 4, 1);
      final input = InvestidorProfile(
        uid: 'inv_1',
        nome: '  Ana Paula  ',
        email: '  ANA@EXEMPLO.COM  ',
        cpf: '111.222.333-44',
        telefone: '  11988887777  ',
        statusAprovacao: StatusAprovacao.aprovado, // tentativa de burla
        docsPendentesCount: 99,
        construtoraId: 'c1',
        lotesVinculados: const ['lote_hacker'],
        createdAt: now,
        updatedAt: now,
      );

      await repo.criarPerfilInvestidor(input);
      final saved = await repo.getInvestidorProfile('inv_1');

      expect(saved, isNotNull);
      expect(saved!.nome, 'Ana Paula');
      expect(saved.email, 'ana@exemplo.com');
      expect(saved.telefone, '11988887777');
      expect(saved.statusAprovacao, StatusAprovacao.pendente);
      expect(saved.docsPendentesCount, 0);
      expect(saved.lotesVinculados, isEmpty);
      expect(saved.construtoraId, 'c1');

      // Rejeita sobrescrita destrutiva de perfil existente
      await expectLater(
        () => repo.criarPerfilInvestidor(input),
        throwsStateError,
      );

      // Valida construtoraId obrigatório e tamanho do CPF (11..14)
      await expectLater(
        () => repo.criarPerfilInvestidor(
          input.copyWith(uid: 'inv_sem_c', construtoraId: '  '),
        ),
        throwsArgumentError,
      );
      await expectLater(
        () => repo.criarPerfilInvestidor(
          input.copyWith(uid: 'inv_cpf_curto', cpf: '111'),
        ),
        throwsArgumentError,
      );
    });

    test('atualizarPerfilBasico, atualizarDadosBancarios e atualizarStatusAprovacao',
        () async {
      final now = DateTime.utc(2026, 4, 1);
      await repo.criarPerfilInvestidor(
        InvestidorProfile(
          uid: 'inv_1',
          nome: 'Ana',
          email: 'ana@exemplo.com',
          cpf: '111.222.333-44',
          telefone: '111',
          statusAprovacao: StatusAprovacao.pendente,
          construtoraId: 'c1',
          createdAt: now,
          updatedAt: now,
        ),
      );

      const bank = DadosBancarios(
        banco: 'Nubank',
        agencia: '0001',
        conta: '12345-6',
        tipoConta: 'corrente',
        chavePix: '11122233344',
        titularCpf: '111.222.333-44',
      );

      await repo.atualizarPerfilBasico(
        'inv_1',
        'Ana Paula Souza',
        '11977776666',
        dadosBancarios: bank,
      );
      await repo.atualizarStatusAprovacao('inv_1', StatusAprovacao.aprovado);

      var updated = await repo.getInvestidorProfile('inv_1');
      expect(updated!.nome, 'Ana Paula Souza');
      expect(updated.telefone, '11977776666');
      expect(updated.dadosBancarios, bank);
      expect(updated.statusAprovacao, StatusAprovacao.aprovado);

      // Chamada direta a atualizarDadosBancarios + validações
      const bankPoupanca = DadosBancarios(
        banco: 'Caixa',
        agencia: '0123',
        conta: '99887-1',
        tipoConta: 'poupanca',
        titularCpf: '11122233344',
      );
      await repo.atualizarDadosBancarios('inv_1', bankPoupanca);
      updated = await repo.getInvestidorProfile('inv_1');
      expect(updated!.dadosBancarios, bankPoupanca);

      await expectLater(
        () => repo.atualizarDadosBancarios(
          'inv_1',
          bankPoupanca.copyWith(tipoConta: 'salario'),
        ),
        throwsArgumentError,
      );
      await expectLater(
        () => repo.atualizarDadosBancarios(
          'inv_1',
          bankPoupanca.copyWith(banco: '   '),
        ),
        throwsArgumentError,
      );
      await expectLater(
        () => repo.atualizarDadosBancarios(
          'inv_1',
          bankPoupanca.copyWith(titularCpf: '123'),
        ),
        throwsArgumentError,
      );
    });

    test('criarAporte grava aporte e vincula lote atomicamente via WriteBatch',
        () async {
      final now = DateTime.utc(2026, 4, 1);
      await repo.criarPerfilInvestidor(
        InvestidorProfile(
          uid: 'inv_1',
          nome: 'Ana Paula',
          email: 'ana@exemplo.com',
          cpf: '111.222.333-44',
          telefone: '111',
          statusAprovacao: StatusAprovacao.pendente,
          construtoraId: 'c1',
          createdAt: now,
          updatedAt: now,
        ),
      );

      await expectLater(
        () => repo.criarAporte(
          construtoraId: 'c1',
          investidorId: 'inv_1',
          investidorNome: 'Ana Paula',
          empreendimentoId: 'emp_1',
          loteId: 'lote_10',
          loteIdentificacao: 'Q2-L10',
          valorAportado: 0.004,
          taxaRetornoPercentual: 15,
          dataInicio: DateTime.utc(2026, 4, 1),
          prazoMeses: 12,
        ),
        throwsArgumentError,
      );

      final aporte = await repo.criarAporte(
        id: 'ap_1',
        construtoraId: 'c1',
        investidorId: 'inv_1',
        investidorNome: 'Ana Paula',
        empreendimentoId: 'emp_1',
        loteId: 'lote_10',
        loteIdentificacao: 'Q2-L10',
        valorAportado: 80000,
        taxaRetornoPercentual: 15,
        dataInicio: DateTime.utc(2026, 4, 1),
        prazoMeses: 12,
        referencia: DateTime.utc(2026, 4, 1),
      );

      expect(aporte.lucroEstimado, 12000.0);
      expect(aporte.valorTotalReceber, 92000.0);
      expect(aporte.status, StatusAporte.ativo);

      final profile = await repo.getInvestidorProfile('inv_1');
      expect(profile!.lotesVinculados, contains('lote_10'));

      final aportes = await repo.watchAportesDoInvestidor('inv_1').first;
      expect(aportes, hasLength(1));
      expect(aportes.first.id, 'ap_1');
    });

    test('renovarAporte marca anterior como renovado, preserva contrato, sincroniza lotes e valida estado',
        () async {
      final now = DateTime.utc(2026, 4, 1);
      await repo.criarPerfilInvestidor(
        InvestidorProfile(
          uid: 'inv_1',
          nome: 'Ana Paula',
          email: 'ana@exemplo.com',
          cpf: '111.222.333-44',
          telefone: '111',
          statusAprovacao: StatusAprovacao.pendente,
          construtoraId: 'c1',
          createdAt: now,
          updatedAt: now,
        ),
      );

      await repo.criarAporte(
        id: 'ap_old',
        construtoraId: 'c1',
        investidorId: 'inv_1',
        investidorNome: 'Ana Paula',
        empreendimentoId: 'emp_1',
        loteId: 'lote_10',
        loteIdentificacao: 'Q2-L10',
        valorAportado: 50000,
        taxaRetornoPercentual: 10,
        dataInicio: DateTime.utc(2026, 1, 1),
        prazoMeses: 3,
        contratoStoragePath: 'investidores/inv_1/contratos/contrato_old.pdf',
        referencia: DateTime.utc(2026, 3, 25),
      );

      // Simula lotes_vinculados dessincronizado para verificar sincronização na renovação
      await firestore.collection('investidores').doc('inv_1').update({
        'lotes_vinculados': <String>[],
      });

      // Rejeita novoAporteId igual ao aporteAnteriorId
      await expectLater(
        () => repo.renovarAporte(
          aporteAnteriorId: 'ap_old',
          novoAporteId: 'ap_old',
        ),
        throwsArgumentError,
      );

      // Rejeita aporte inexistente
      await expectLater(
        () => repo.renovarAporte(aporteAnteriorId: 'ap_inexistente'),
        throwsStateError,
      );

      final novo = await repo.renovarAporte(
        aporteAnteriorId: 'ap_old',
        novoAporteId: 'ap_new',
        novoValorAportado: 55000,
        novaTaxaRetornoPercentual: 12,
        novaDataInicio: DateTime.utc(2026, 4, 1),
        novoPrazoMeses: 6,
        referencia: DateTime.utc(2026, 4, 1),
      );

      expect(novo.id, 'ap_new');
      expect(novo.valorAportado, 55000);
      expect(novo.lucroEstimado, 6600.0);
      expect(novo.status, StatusAporte.ativo);
      expect(
        novo.contratoStoragePath,
        'investidores/inv_1/contratos/contrato_old.pdf',
      );

      final anteriorSnap =
          await firestore.collection('aportes').doc('ap_old').get();
      expect(anteriorSnap.data()!['status'], StatusAporte.renovado.wireValue);

      final invAtualizado = await repo.getInvestidorProfile('inv_1');
      expect(invAtualizado!.lotesVinculados, contains('lote_10'));

      // Rejeita nova renovação sobre aporte já renovado
      await expectLater(
        () => repo.renovarAporte(aporteAnteriorId: 'ap_old'),
        throwsStateError,
      );

      // Liquida o novo aporte e rejeita renovação sobre aporte liquidado
      await repo.liquidarAporte('ap_new');
      await expectLater(
        () => repo.renovarAporte(aporteAnteriorId: 'ap_new'),
        throwsStateError,
      );
    });

    test('liquidarAporte e atualizarContratoAporte atualizam e validam transição de estado',
        () async {
      final now = DateTime.utc(2026, 4, 1);
      await repo.criarPerfilInvestidor(
        InvestidorProfile(
          uid: 'inv_1',
          nome: 'Ana',
          email: 'ana@exemplo.com',
          cpf: '111.222.333-44',
          telefone: '111',
          statusAprovacao: StatusAprovacao.pendente,
          construtoraId: 'c1',
          createdAt: now,
          updatedAt: now,
        ),
      );
      await repo.criarAporte(
        id: 'ap_1',
        construtoraId: 'c1',
        investidorId: 'inv_1',
        investidorNome: 'Ana',
        empreendimentoId: 'emp_1',
        loteId: 'l1',
        loteIdentificacao: 'L1',
        valorAportado: 10000,
        taxaRetornoPercentual: 10,
        dataInicio: now,
        prazoMeses: 6,
      );

      await repo.atualizarContratoAporte(
        'ap_1',
        'investidores/inv_1/contratos/contrato.pdf',
      );
      await repo.liquidarAporte('ap_1');

      final snap = await firestore.collection('aportes').doc('ap_1').get();
      expect(
        snap.data()!['contrato_storage_path'],
        'investidores/inv_1/contratos/contrato.pdf',
      );
      expect(snap.data()!['status'], StatusAporte.liquidado.wireValue);

      // Rejeita liquidar aporte inexistente, já liquidado ou renovado
      await expectLater(
        () => repo.liquidarAporte('ap_nao_existe'),
        throwsStateError,
      );
      await expectLater(
        () => repo.liquidarAporte('ap_1'),
        throwsStateError,
      );

      await repo.criarAporte(
        id: 'ap_2',
        construtoraId: 'c1',
        investidorId: 'inv_1',
        investidorNome: 'Ana',
        empreendimentoId: 'emp_1',
        loteId: 'l1',
        loteIdentificacao: 'L1',
        valorAportado: 5000,
        taxaRetornoPercentual: 10,
        dataInicio: now,
        prazoMeses: 6,
      );
      await repo.renovarAporte(aporteAnteriorId: 'ap_2', novoAporteId: 'ap_3');
      await expectLater(
        () => repo.liquidarAporte('ap_2'),
        throwsStateError,
      );
    });

    test('revisarDocumento exige motivo na rejeicao e limpa na aprovacao',
        () async {
      final doc = await repo.registrarDocumentoInvestidor(
        id: 'doc_1',
        construtoraId: 'c1',
        investidorId: 'inv_1',
        tipo: TipoDoc.cnh,
        nomeArquivo: 'cnh.png',
        storagePath: 'investidores/inv_1/docs/cnh.png',
      );
      expect(doc.status, StatusDoc.emAnalise);

      await expectLater(
        () => repo.revisarDocumento(
          'doc_1',
          StatusDoc.rejeitado,
          'admin_1',
          motivoRejeicao: '   ',
        ),
        throwsArgumentError,
      );

      await repo.revisarDocumento(
        'doc_1',
        StatusDoc.rejeitado,
        'admin_1',
        motivoRejeicao: 'Imagem ilegível',
      );
      var snap =
          await firestore.collection('documentos_investidor').doc('doc_1').get();
      expect(snap.data()!['status'], 'rejeitado');
      expect(snap.data()!['motivo_rejeicao'], 'Imagem ilegível');
      expect(snap.data()!['reviewed_by'], 'admin_1');

      await repo.revisarDocumento(
        'doc_1',
        StatusDoc.aprovado,
        'admin_2',
      );
      snap =
          await firestore.collection('documentos_investidor').doc('doc_1').get();
      expect(snap.data()!['status'], 'aprovado');
      expect(snap.data()!.containsKey('motivo_rejeicao'), isFalse);
      expect(snap.data()!['reviewed_by'], 'admin_2');

      await expectLater(
        () => repo.revisarDocumento('doc_1', StatusDoc.pendente, 'admin_2'),
        throwsArgumentError,
      );
      await expectLater(
        () => repo.revisarDocumento('doc_1', StatusDoc.emAnalise, 'admin_2'),
        throwsArgumentError,
      );
    });

    test('validarArquivoUpload, gerarStoragePath, uploadArquivoInvestidor, getDownloadUrl e deleteArquivoInvestidor',
        () async {
      expect(
        () => InvestidorRepository.validarArquivoUpload(
          sizeBytes: 0,
          contentType: 'application/pdf',
        ),
        throwsArgumentError,
      );
      expect(
        () => InvestidorRepository.validarArquivoUpload(
          sizeBytes: InvestidorRepository.maxUploadBytes + 1,
          contentType: 'image/jpeg',
        ),
        throwsArgumentError,
      );
      expect(
        () => InvestidorRepository.validarArquivoUpload(
          sizeBytes: 1024,
          contentType: 'application/x-msdownload',
        ),
        throwsArgumentError,
      );
      expect(
        () => InvestidorRepository.validarArquivoUpload(
          sizeBytes: 1024,
          contentType: 'image/webp',
        ),
        returnsNormally,
      );
      expect(
        () => InvestidorRepository.validarArquivoUpload(
          sizeBytes: InvestidorRepository.maxUploadBytes,
          contentType: 'application/pdf',
        ),
        returnsNormally,
      );

      final path = InvestidorRepository.gerarStoragePath(
        investidorId: 'inv_1',
        subfolder: 'documentos',
        fileName: '../meu contrato (1).pdf',
        timestampMs: 1700000000000,
      );
      expect(
        path,
        matches(
          RegExp(
            r'^investidores/inv_1/documentos/1700000000000_[0-9a-f]+_meu_contrato__1_\.pdf$',
          ),
        ),
      );

      // Gera sufixo único mesmo no mesmo milissegundo
      final path2 = InvestidorRepository.gerarStoragePath(
        investidorId: 'inv_1',
        subfolder: 'documentos',
        fileName: '../meu contrato (1).pdf',
        timestampMs: 1700000000000,
      );
      expect(path2, isNot(path));

      // Rejeita subpasta não permitida e sanitiza travessia em investidorId
      expect(
        () => InvestidorRepository.gerarStoragePath(
          investidorId: 'inv_1',
          subfolder: 'outros',
          fileName: 'cnh.pdf',
        ),
        throwsArgumentError,
      );
      final sanitizedUidPath = InvestidorRepository.gerarStoragePath(
        investidorId: '../inv.1',
        subfolder: 'contratos',
        fileName: 'contrato.pdf',
        timestampMs: 1700000000000,
      );
      expect(
        sanitizedUidPath,
        startsWith('investidores/__inv_1/contratos/1700000000000_'),
      );

      // Trunca nomes extensos preservando extensão e respeitando limites 500/300
      final longName = '${'a' * 520}.pdf';
      final truncatedPath = InvestidorRepository.gerarStoragePath(
        investidorId: 'inv_1',
        subfolder: 'documentos',
        fileName: longName,
        timestampMs: 1700000000000,
      );
      expect(truncatedPath.length, lessThanOrEqualTo(500));
      expect(truncatedPath.split('/').last.length, lessThanOrEqualTo(300));
      expect(truncatedPath, endsWith('.pdf'));

      final docLongName = await repo.registrarDocumentoInvestidor(
        construtoraId: 'c1',
        investidorId: 'inv_1',
        tipo: TipoDoc.cnh,
        nomeArquivo: longName,
        storagePath: truncatedPath,
      );
      expect(docLongName.nomeArquivo.length, lessThanOrEqualTo(300));
      expect(docLongName.nomeArquivo, endsWith('.pdf'));

      // Deve rejeitar antes de tocar em FirebaseStorage.instance
      await expectLater(
        () => repo.uploadArquivoInvestidor(
          investidorId: 'inv_1',
          subfolder: 'documentos',
          fileName: 'virus.exe',
          bytes: Uint8List.fromList([1, 2, 3]),
          contentType: 'application/x-msdownload',
        ),
        throwsArgumentError,
      );

      // Upload, downloadUrl e delete com _RecordingFirebaseStorage
      final storage = _RecordingFirebaseStorage();
      final repoWithStorage = InvestidorRepository(firestore, storage: storage);
      final payload = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]);

      final uploadedPath = await repoWithStorage.uploadArquivoInvestidor(
        investidorId: 'inv_1',
        subfolder: 'documentos',
        fileName: 'cnh_frente.jpg',
        bytes: payload,
        contentType: '  IMAGE/JPEG ',
      );
      expect(storage.uploads, hasLength(1));
      expect(storage.uploads.first.path, uploadedPath);
      expect(storage.uploads.first.bytes, payload);
      expect(storage.uploads.first.metadata?.contentType, 'image/jpeg');

      final url = await repoWithStorage.getDownloadUrl(uploadedPath);
      expect(url, 'https://storage.sigo.test/$uploadedPath');
      expect(storage.downloadUrlQueries, [uploadedPath]);

      await expectLater(
        () => repoWithStorage.getDownloadUrl('   '),
        throwsArgumentError,
      );

      await repoWithStorage.deleteArquivoInvestidor(uploadedPath);
      expect(storage.deletes, [uploadedPath]);
    });

    test('watch por construtora e validação de categoria em publicarMarcoLote',
        () async {
      final now = DateTime.utc(2026, 4, 1);
      await repo.criarPerfilInvestidor(
        InvestidorProfile(
          uid: 'inv_1',
          nome: 'Ana',
          email: 'ana@exemplo.com',
          cpf: '111.222.333-44',
          telefone: '111',
          statusAprovacao: StatusAprovacao.pendente,
          construtoraId: 'c1',
          createdAt: now,
          updatedAt: now,
        ),
      );
      await repo.criarAporte(
        id: 'ap_c1',
        construtoraId: 'c1',
        investidorId: 'inv_1',
        investidorNome: 'Ana',
        empreendimentoId: 'emp_1',
        loteId: 'l1',
        loteIdentificacao: 'L1',
        valorAportado: 15000,
        taxaRetornoPercentual: 10,
        dataInicio: now,
        prazoMeses: 6,
      );
      await repo.registrarDocumentoInvestidor(
        id: 'doc_a',
        construtoraId: 'c1',
        investidorId: 'inv_1',
        tipo: TipoDoc.cnh,
        nomeArquivo: 'cnh.png',
        storagePath: 'investidores/inv_1/docs/cnh.png',
      );
      await repo.registrarDocumentoInvestidor(
        id: 'doc_b',
        construtoraId: 'c1',
        investidorId: 'inv_1',
        tipo: TipoDoc.cpf,
        nomeArquivo: 'cpf.png',
        storagePath: 'investidores/inv_1/docs/cpf.png',
        status: StatusDoc.aprovado,
      );

      final invs = await repo.watchInvestidoresByConstrutora('c1').first;
      expect(invs.map((e) => e.uid).toList(), ['inv_1']);

      final aportes = await repo.watchAportesByConstrutora('c1').first;
      expect(aportes.map((e) => e.id).toList(), ['ap_c1']);

      final todosDocs = await repo.watchDocumentosByConstrutora('c1').first;
      expect(todosDocs, hasLength(2));

      final apenasEmAnalise = await repo
          .watchDocumentosByConstrutora('c1', status: StatusDoc.emAnalise)
          .first;
      expect(apenasEmAnalise.map((d) => d.id).toList(), ['doc_a']);

      await expectLater(
        () => repo.publicarMarcoLote(
          construtoraId: 'c1',
          loteId: 'l1',
          titulo: 'Inválido',
          descricao: 'Desc',
          categoria: 'desconhecida',
          dataEvento: now,
          autorId: 'admin_1',
        ),
        throwsArgumentError,
      );
    });

    test('watchMarcosDoLote filtra visibilidade e watchLote/Etapas leem obra',
        () async {
      await repo.publicarMarcoLote(
        id: 'm1',
        construtoraId: 'c1',
        loteId: 'lote_1',
        titulo: 'Aprovação na prefeitura',
        descricao: 'Alvará emitido',
        categoria: 'burocratico',
        visivelInvestidor: true,
        dataEvento: DateTime.utc(2026, 4, 1),
        autorId: 'admin_1',
      );
      await repo.publicarMarcoLote(
        id: 'm2',
        construtoraId: 'c1',
        loteId: 'lote_1',
        titulo: 'Nota interna',
        descricao: 'Pendência interna',
        categoria: 'obra',
        visivelInvestidor: false,
        dataEvento: DateTime.utc(2026, 4, 2),
        autorId: 'admin_1',
      );

      final visiveis = await repo.watchMarcosDoLote('c1', 'lote_1').first;
      expect(visiveis.map((m) => m.id).toList(), ['m1']);

      final todos = await repo
          .watchMarcosDoLote('c1', 'lote_1', apenasVisiveisInvestidor: false)
          .first;
      expect(todos.map((m) => m.id).toList(), ['m2', 'm1']);

      final lote = Lote(
        id: 'lote_1',
        construtoraId: 'c1',
        loteamentoId: 'lot_1',
        quadraId: 'q_1',
        name: 'Lote 01',
        progressoPercentual: 60,
        etapasConcluidasCount: 3,
        etapasTotalCount: 5,
        createdAt: DateTime.utc(2026, 1, 1),
        updatedAt: DateTime.utc(2026, 4, 1),
      );
      await firestore.collection('lotes').doc('lote_1').set(lote.toJson());

      await firestore.collection('etapas').doc('e2').set(
            Etapa(
              id: 'e2',
              construtoraId: 'c1',
              loteamentoId: 'lot_1',
              quadraId: 'q_1',
              loteId: 'lote_1',
              nome: 'Cinza/1ª',
              ordem: 2,
              status: EtapaStatus.emAndamento,
              percentual: 50,
              createdAt: DateTime.utc(2026, 1, 1),
              updatedAt: DateTime.utc(2026, 4, 1),
            ).toJson(),
          );
      await firestore.collection('etapas').doc('e1').set(
            Etapa(
              id: 'e1',
              construtoraId: 'c1',
              loteamentoId: 'lot_1',
              quadraId: 'q_1',
              loteId: 'lote_1',
              nome: 'Muro',
              ordem: 1,
              status: EtapaStatus.concluida,
              percentual: 100,
              createdAt: DateTime.utc(2026, 1, 1),
              updatedAt: DateTime.utc(2026, 4, 1),
            ).toJson(),
          );

      final loteLido = await repo.watchLoteParaInvestidor('lote_1').first;
      expect(loteLido, isNotNull);
      expect(loteLido!.progressoPercentual, 60);

      final etapasLidas =
          await repo.watchEtapasDoLoteParaInvestidor('c1', 'lote_1').first;
      expect(etapasLidas.map((e) => e.ordem).toList(), [1, 2]);
    });
  });

  group('Providers Riverpod do Portal do Investidor', () {
    test('resumo financeiro, KPIs admin e action controller funcionam via container',
        () async {
      final firestore = FakeFirebaseFirestore();
      final repo = InvestidorRepository(firestore);
      final now = DateTime.now().toUtc();

      await repo.criarPerfilInvestidor(
        InvestidorProfile(
          uid: 'inv_1',
          nome: 'Carlos',
          email: 'carlos@exemplo.com',
          cpf: '111.222.333-44',
          telefone: '111',
          statusAprovacao: StatusAprovacao.pendente,
          construtoraId: 'c1',
          createdAt: now,
          updatedAt: now,
        ),
      );
      await repo.atualizarStatusAprovacao('inv_1', StatusAprovacao.aprovado);

      await repo.criarPerfilInvestidor(
        InvestidorProfile(
          uid: 'inv_2',
          nome: 'Maria',
          email: 'maria@exemplo.com',
          cpf: '222.333.444-55',
          telefone: '222',
          statusAprovacao: StatusAprovacao.pendente,
          construtoraId: 'c1',
          createdAt: now,
          updatedAt: now,
        ),
      );

      // Aporte ativo (> 30 dias)
      await repo.criarAporte(
        id: 'ap_1',
        construtoraId: 'c1',
        investidorId: 'inv_1',
        investidorNome: 'Carlos',
        empreendimentoId: 'emp_1',
        loteId: 'l1',
        loteIdentificacao: 'L1',
        valorAportado: 100000,
        taxaRetornoPercentual: 10,
        dataInicio: now,
        prazoMeses: 6,
        referencia: now,
      );

      // Aporte vencendo em <= 30 dias (usando prazoMeses 1 em data passada recente)
      final inicioVencendo = now.subtract(const Duration(days: 15));
      await repo.criarAporte(
        id: 'ap_2',
        construtoraId: 'c1',
        investidorId: 'inv_1',
        investidorNome: 'Carlos',
        empreendimentoId: 'emp_1',
        loteId: 'l2',
        loteIdentificacao: 'L2',
        valorAportado: 50000,
        taxaRetornoPercentual: 10,
        dataInicio: inicioVencendo,
        prazoMeses: 1,
        referencia: now,
      );

      await repo.registrarDocumentoInvestidor(
        id: 'doc_1',
        construtoraId: 'c1',
        investidorId: 'inv_1',
        tipo: TipoDoc.cpf,
        nomeArquivo: 'cpf.pdf',
        storagePath: 'investidores/inv_1/docs/cpf.pdf',
      );

      final container = ProviderContainer(
        overrides: [
          investidorRepositoryProvider.overrideWithValue(repo),
          authStateChangesProvider.overrideWith(
            (ref) => Stream.value(_FakeAuthUser('inv_1')),
          ),
        ],
      );
      addTearDown(container.dispose);

      final profileSub = container.listen(
        currentInvestidorProfileProvider,
        (_, _) {},
      );
      final aportesSub = container.listen(meusAportesProvider, (_, _) {});
      final docsSub = container.listen(
        meusDocumentosInvestidorProvider,
        (_, _) {},
      );
      final adminInvSub = container.listen(
        adminInvestidoresProvider('c1'),
        (_, _) {},
      );
      final adminAportesSub = container.listen(
        adminAportesProvider('c1'),
        (_, _) {},
      );
      final adminDocsSub = container.listen(
        adminDocumentosEmAnaliseProvider('c1'),
        (_, _) {},
      );
      addTearDown(profileSub.close);
      addTearDown(aportesSub.close);
      addTearDown(docsSub.close);
      addTearDown(adminInvSub.close);
      addTearDown(adminAportesSub.close);
      addTearDown(adminDocsSub.close);

      await container.read(authStateChangesProvider.future);
      // Aguarda streams emitirem
      final profile =
          await container.read(currentInvestidorProfileProvider.future);
      expect(profile?.uid, 'inv_1');

      final aportes = await container.read(meusAportesProvider.future);
      expect(aportes, hasLength(2));

      final meusDocs =
          await container.read(meusDocumentosInvestidorProvider.future);
      expect(meusDocs, hasLength(1));

      final resumo = container.read(investidorResumoFinanceiroProvider);
      expect(resumo.totalAportadoAtivo, 150000.0);
      expect(resumo.lucroEstimadoTotal, 15000.0);
      expect(resumo.totalAReceber, 165000.0);
      expect(resumo.aportesAtivosCount, 2);
      expect(resumo.aportesVencendo30dCount, 1);
      expect(resumo.proximoVencimento, isNotNull);

      await container.read(adminInvestidoresProvider('c1').future);
      await container.read(adminAportesProvider('c1').future);
      await container.read(adminDocumentosEmAnaliseProvider('c1').future);

      final kpis = container.read(adminInvestidorKpisProvider('c1'));
      expect(kpis.totalCaptado, 150000.0);
      expect(kpis.totalAPagar, 165000.0);
      expect(kpis.investidoresAtivosCount, 1);
      expect(kpis.investidoresPendentesCount, 1);
      expect(kpis.docsEmAnaliseCount, 1);
      expect(kpis.aportesVencendo30dCount, 1);

      // Action controller test (revisão de documento)
      final ok = await container
          .read(investidorActionControllerProvider.notifier)
          .revisarDocumento(
            documentoId: 'doc_1',
            novoStatus: StatusDoc.aprovado,
            reviewerUid: 'admin_1',
          );
      expect(ok, isTrue);

      // Lista filtrada por status após aprovação
      final docsAprovadosSub = container.listen(
        adminDocumentosInvestidorProvider((
          construtoraId: 'c1',
          status: StatusDoc.aprovado,
        )),
        (_, _) {},
      );
      addTearDown(docsAprovadosSub.close);
      final docsAprovados = await container.read(
        adminDocumentosInvestidorProvider((
          construtoraId: 'c1',
          status: StatusDoc.aprovado,
        )).future,
      );
      expect(docsAprovados.map((d) => d.id).toList(), ['doc_1']);

      // Obra, etapas e marcos via providers
      await firestore.collection('lotes').doc('l1').set(
            Lote(
              id: 'l1',
              construtoraId: 'c1',
              loteamentoId: 'lot_1',
              quadraId: 'q_1',
              name: 'L1',
              progressoPercentual: 40,
              createdAt: now,
              updatedAt: now,
            ).toJson(),
          );
      await firestore.collection('etapas').doc('e1').set(
            Etapa(
              id: 'e1',
              construtoraId: 'c1',
              loteamentoId: 'lot_1',
              quadraId: 'q_1',
              loteId: 'l1',
              nome: 'Muro',
              ordem: 1,
              status: EtapaStatus.concluida,
              percentual: 100,
              createdAt: now,
              updatedAt: now,
            ).toJson(),
          );
      await container
          .read(investidorActionControllerProvider.notifier)
          .publicarMarcoLote(
            id: 'marco_1',
            construtoraId: 'c1',
            loteId: 'l1',
            titulo: 'Início do muro',
            descricao: 'Alinhamento concluído',
            categoria: 'obra',
            dataEvento: now,
            autorId: 'admin_1',
          );

      final loteSub = container.listen(loteInvestidorProvider('l1'), (_, _) {});
      final etapasSub = container.listen(
        etapasLoteInvestidorProvider((construtoraId: 'c1', loteId: 'l1')),
        (_, _) {},
      );
      final marcosSub = container.listen(
        marcosLoteInvestidorProvider((construtoraId: 'c1', loteId: 'l1')),
        (_, _) {},
      );
      addTearDown(loteSub.close);
      addTearDown(etapasSub.close);
      addTearDown(marcosSub.close);

      final loteProviderVal =
          await container.read(loteInvestidorProvider('l1').future);
      expect(loteProviderVal?.progressoPercentual, 40);

      final etapasProviderVal = await container.read(
        etapasLoteInvestidorProvider((construtoraId: 'c1', loteId: 'l1')).future,
      );
      expect(etapasProviderVal, hasLength(1));

      final marcosProviderVal = await container.read(
        marcosLoteInvestidorProvider((construtoraId: 'c1', loteId: 'l1')).future,
      );
      expect(marcosProviderVal.map((m) => m.id).toList(), ['marco_1']);

      // Erro no action controller retorna false e popula AsyncError
      final fail = await container
          .read(investidorActionControllerProvider.notifier)
          .revisarDocumento(
            documentoId: 'doc_1',
            novoStatus: StatusDoc.rejeitado,
            reviewerUid: 'admin_1',
            motivoRejeicao: '',
          );
      expect(fail, isFalse);
      expect(container.read(investidorActionControllerProvider).hasError, isTrue);
    });

    test('providers do investidor retornam vazio/null quando deslogado',
        () async {
      final repo = InvestidorRepository(FakeFirebaseFirestore());
      final container = ProviderContainer(
        overrides: [
          investidorRepositoryProvider.overrideWithValue(repo),
          authStateChangesProvider.overrideWith((ref) => Stream.value(null)),
        ],
      );
      addTearDown(container.dispose);

      final profileSub = container.listen(
        currentInvestidorProfileProvider,
        (_, _) {},
      );
      final aportesSub = container.listen(meusAportesProvider, (_, _) {});
      final docsSub = container.listen(
        meusDocumentosInvestidorProvider,
        (_, _) {},
      );
      addTearDown(profileSub.close);
      addTearDown(aportesSub.close);
      addTearDown(docsSub.close);

      await container.read(authStateChangesProvider.future);
      expect(await container.read(currentInvestidorProfileProvider.future), isNull);
      expect(await container.read(meusAportesProvider.future), isEmpty);
      expect(
        await container.read(meusDocumentosInvestidorProvider.future),
        isEmpty,
      );
      expect(
        container.read(investidorResumoFinanceiroProvider),
        const InvestidorResumoFinanceiro(),
      );
    });

    test('resumo financeiro e KPIs admin ignoram aportes renovados e liquidados',
        () async {
      final firestore = FakeFirebaseFirestore();
      final repo = InvestidorRepository(firestore);
      final now = DateTime.now().toUtc();

      await repo.criarPerfilInvestidor(
        InvestidorProfile(
          uid: 'inv_1',
          nome: 'Carlos',
          email: 'carlos@exemplo.com',
          cpf: '111.222.333-44',
          telefone: '11999990000',
          statusAprovacao: StatusAprovacao.pendente,
          construtoraId: 'c1',
          createdAt: now,
          updatedAt: now,
        ),
      );

      // Aporte vigente
      await repo.criarAporte(
        id: 'ap_vigente',
        construtoraId: 'c1',
        investidorId: 'inv_1',
        investidorNome: 'Carlos',
        empreendimentoId: 'emp_1',
        loteId: 'l1',
        loteIdentificacao: 'L1',
        valorAportado: 20000,
        taxaRetornoPercentual: 10,
        dataInicio: now,
        prazoMeses: 6,
        referencia: now,
      );

      // Aporte renovado (deve ser ignorado)
      await repo.criarAporte(
        id: 'ap_renovado_base',
        construtoraId: 'c1',
        investidorId: 'inv_1',
        investidorNome: 'Carlos',
        empreendimentoId: 'emp_1',
        loteId: 'l2',
        loteIdentificacao: 'L2',
        valorAportado: 50000,
        taxaRetornoPercentual: 10,
        dataInicio: now.subtract(const Duration(days: 20)),
        prazoMeses: 1,
        referencia: now,
      );
      await repo.renovarAporte(
        aporteAnteriorId: 'ap_renovado_base',
        novoAporteId: 'ap_novo_ativo',
        novoValorAportado: 30000,
        novaTaxaRetornoPercentual: 10,
        novaDataInicio: now,
        novoPrazoMeses: 6,
        referencia: now,
      );

      // Aporte liquidado (deve ser ignorado)
      await repo.criarAporte(
        id: 'ap_liquidado',
        construtoraId: 'c1',
        investidorId: 'inv_1',
        investidorNome: 'Carlos',
        empreendimentoId: 'emp_1',
        loteId: 'l3',
        loteIdentificacao: 'L3',
        valorAportado: 40000,
        taxaRetornoPercentual: 10,
        dataInicio: now.subtract(const Duration(days: 20)),
        prazoMeses: 1,
        referencia: now,
      );
      await repo.liquidarAporte('ap_liquidado');

      final container = ProviderContainer(
        overrides: [
          investidorRepositoryProvider.overrideWithValue(repo),
          authStateChangesProvider.overrideWith(
            (ref) => Stream.value(_FakeAuthUser('inv_1')),
          ),
        ],
      );
      addTearDown(container.dispose);

      final subAportes = container.listen(meusAportesProvider, (_, _) {});
      final subAdminAportes = container.listen(
        adminAportesProvider('c1'),
        (_, _) {},
      );
      final subAdminInv = container.listen(
        adminInvestidoresProvider('c1'),
        (_, _) {},
      );
      final subAdminDocs = container.listen(
        adminDocumentosEmAnaliseProvider('c1'),
        (_, _) {},
      );
      addTearDown(subAportes.close);
      addTearDown(subAdminAportes.close);
      addTearDown(subAdminInv.close);
      addTearDown(subAdminDocs.close);

      await container.read(authStateChangesProvider.future);
      await container.read(meusAportesProvider.future);
      await container.read(adminAportesProvider('c1').future);
      await container.read(adminInvestidoresProvider('c1').future);
      await container.read(adminDocumentosEmAnaliseProvider('c1').future);

      final resumo = container.read(investidorResumoFinanceiroProvider);
      expect(resumo.aportesAtivosCount, 2); // ap_vigente + ap_novo_ativo
      expect(resumo.totalAportadoAtivo, 50000.0);
      expect(resumo.lucroEstimadoTotal, 5000.0);
      expect(resumo.totalAReceber, 55000.0);
      expect(resumo.aportesVencendo30dCount, 0);

      final kpis = container.read(adminInvestidorKpisProvider('c1'));
      expect(kpis.totalCaptado, 50000.0);
      expect(kpis.totalAPagar, 55000.0);
      expect(kpis.aportesVencendo30dCount, 0);
    });

    test('enviarDocumentoInvestidor executa compensação deleteArquivoInvestidor quando Firestore falha',
        () async {
      final firestore = FakeFirebaseFirestore();
      final storage = _RecordingFirebaseStorage();
      final failingRepo = _FailingRegistrarInvestidorRepository(
        firestore,
        storage: storage,
      );

      final container = ProviderContainer(
        overrides: [
          investidorRepositoryProvider.overrideWithValue(failingRepo),
        ],
      );
      addTearDown(container.dispose);

      final ok = await container
          .read(investidorActionControllerProvider.notifier)
          .enviarDocumentoInvestidor(
            construtoraId: 'c1',
            investidorId: 'inv_1',
            tipo: TipoDoc.cnh,
            fileName: 'cnh.pdf',
            bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46]),
            contentType: 'application/pdf',
          );

      expect(ok, isFalse);
      expect(container.read(investidorActionControllerProvider).hasError, isTrue);
      expect(storage.uploads, hasLength(1));
      expect(storage.deletes, [storage.uploads.first.path]);

      // Mesmo se o delete falhar durante cleanup, preserva erro original
      storage.deleteError = StateError('Falha no delete');
      final ok2 = await container
          .read(investidorActionControllerProvider.notifier)
          .enviarDocumentoInvestidor(
            construtoraId: 'c1',
            investidorId: 'inv_1',
            tipo: TipoDoc.cpf,
            fileName: 'cpf.pdf',
            bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46]),
            contentType: 'application/pdf',
          );
      expect(ok2, isFalse);
      expect(
        container.read(investidorActionControllerProvider).error.toString(),
        contains('Falha simulada ao persistir documento no Firestore'),
      );
    });
  });
}
