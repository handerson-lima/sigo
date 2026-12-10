import 'dart:async';

import 'package:app/src/features/etapas/data/etapa_repository.dart';
import 'package:app/src/features/lotes/data/lote_repository.dart';
import 'package:app/src/features/lotes/domain/lote.dart';
import 'package:app/src/features/validacao/data/validacao_repository.dart';
import 'package:app/src/features/validacao/domain/validacao_resumo.dart';
import 'package:app/src/features/validacao/domain/validacao_vistoria.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

ValidacaoVistoria _makeVistoria({
  required String id,
  required String loteId,
  required ValidacaoStatus status,
  String construtoraId = 'c1',
  String obraId = 'o1',
  String disciplina = 'alvenaria',
  List<ItemRespondido> itens = const [],
  DateTime? dataVistoria,
}) {
  final dt = dataVistoria ?? DateTime(2026, 12, 10, 10, 0);
  return ValidacaoVistoria(
    id: id,
    construtoraId: construtoraId,
    obraId: obraId,
    loteId: loteId,
    templateId: 'tpl_1',
    templateTitulo: 'Checklist $disciplina',
    disciplina: disciplina,
    templateVersion: 1,
    status: status,
    inspetorUid: 'u1',
    inspetorNome: 'Eng. Teste',
    dataVistoria: dt,
    itensRespondidos: itens,
    createdAt: dt,
    updatedAt: dt,
  );
}

void main() {
  group('calcularResumoQualidadeLote', () {
    test('lista vazia retorna semVistorias com contadores zerados', () {
      final resumo = calcularResumoQualidadeLote(const []);
      expect(resumo.status, LoteQualidadeStatus.semVistorias);
      expect(resumo.totalVistorias, 0);
      expect(resumo.reprovadasCount, 0);
      expect(resumo.reabertasCount, 0);
      expect(resumo.pendentesCount, 0);
      expect(resumo.aprovadasCount, 0);
      expect(resumo.naoConformidadesAtivasCount, 0);
      expect(resumo.temAlerta, isFalse);
      expect(resumo.ultimaVistoria, isNull);
    });

    test(
      'lote com 1+ reprovada e 1 aprovada retorna reprovado e contabiliza naoConformidadesAtivasCount',
      () {
        final vistorias = [
          _makeVistoria(
            id: 'v1',
            loteId: 'lote-1',
            status: ValidacaoStatus.aprovado,
          ),
          _makeVistoria(
            id: 'v2',
            loteId: 'lote-1',
            status: ValidacaoStatus.reprovado,
            itens: const [
              ItemRespondido(
                itemId: 'i1',
                titulo: 'Prumo',
                status: ItemConformidadeStatus.nao_conforme,
                observacao: 'Desaprumado',
                fotos: ['local://1'],
              ),
              ItemRespondido(
                itemId: 'i2',
                titulo: 'Nível',
                status: ItemConformidadeStatus.nao_conforme,
                observacao: 'Desnivelado',
                fotos: ['local://2'],
              ),
            ],
          ),
        ];

        final resumo = calcularResumoQualidadeLote(vistorias);
        expect(resumo.status, LoteQualidadeStatus.reprovado);
        expect(resumo.totalVistorias, 2);
        expect(resumo.reprovadasCount, 1);
        expect(resumo.aprovadasCount, 1);
        expect(resumo.naoConformidadesAtivasCount, 2);
        expect(resumo.temAlerta, isTrue);
      },
    );

    test(
      'precedência determinística: reprovado > reaberto > pendente > aprovado > semVistorias',
      () {
        final comReabertoEPendente = calcularResumoQualidadeLote([
          _makeVistoria(
            id: 'v1',
            loteId: 'lote-1',
            status: ValidacaoStatus.pendente,
          ),
          _makeVistoria(
            id: 'v2',
            loteId: 'lote-1',
            status: ValidacaoStatus.reaberto,
          ),
          _makeVistoria(
            id: 'v3',
            loteId: 'lote-1',
            status: ValidacaoStatus.aprovado,
          ),
        ]);
        expect(comReabertoEPendente.status, LoteQualidadeStatus.reaberto);
        expect(comReabertoEPendente.temAlerta, isTrue);

        final comPendenteEAprovado = calcularResumoQualidadeLote([
          _makeVistoria(
            id: 'v1',
            loteId: 'lote-1',
            status: ValidacaoStatus.aprovado,
          ),
          _makeVistoria(
            id: 'v2',
            loteId: 'lote-1',
            status: ValidacaoStatus.pendente,
          ),
        ]);
        expect(comPendenteEAprovado.status, LoteQualidadeStatus.pendente);
        expect(comPendenteEAprovado.temAlerta, isFalse);

        final apenasAprovado = calcularResumoQualidadeLote([
          _makeVistoria(
            id: 'v1',
            loteId: 'lote-1',
            status: ValidacaoStatus.aprovado,
          ),
        ]);
        expect(apenasAprovado.status, LoteQualidadeStatus.aprovado);
        expect(apenasAprovado.temAlerta, isFalse);
      },
    );

    test(
      'reprovado sem itens preenchidos contabiliza fallback de 1 não-conformidade ativa',
      () {
        final resumo = calcularResumoQualidadeLote([
          _makeVistoria(
            id: 'v1',
            loteId: 'lote-1',
            status: ValidacaoStatus.reprovado,
          ),
        ]);
        expect(resumo.status, LoteQualidadeStatus.reprovado);
        expect(resumo.naoConformidadesAtivasCount, 1);
      },
    );
  });

  group('agruparResumoQualidadePorLote', () {
    test('agrupa vistorias por loteId e preserva última vistoria', () {
      final antiga = DateTime(2026, 12, 1, 8, 0);
      final recente = DateTime(2026, 12, 10, 14, 0);
      final map = agruparResumoQualidadePorLote([
        _makeVistoria(
          id: 'v1',
          loteId: 'lote-a',
          status: ValidacaoStatus.aprovado,
          dataVistoria: antiga,
        ),
        _makeVistoria(
          id: 'v2',
          loteId: 'lote-a',
          status: ValidacaoStatus.reprovado,
          dataVistoria: recente,
        ),
        _makeVistoria(
          id: 'v3',
          loteId: 'lote-b',
          status: ValidacaoStatus.reaberto,
        ),
        _makeVistoria(
          id: 'v4',
          loteId: '  ',
          status: ValidacaoStatus.pendente,
        ),
      ]);

      expect(map.keys, unorderedEquals(['lote-a', 'lote-b']));
      expect(map['lote-a']!.status, LoteQualidadeStatus.reprovado);
      expect(map['lote-a']!.ultimaVistoria?.id, 'v2');
      expect(map['lote-b']!.status, LoteQualidadeStatus.reaberto);
    });
  });

  group('Repositórios de qualidade e lotes em lote', () {
    test(
      'ValidacaoRepository.watchVistoriasObra retorna stream única isolada por construtora e obra',
      () async {
        final firestore = FakeFirebaseFirestore();
        final repo = ValidacaoRepository(firestore);

        await repo.saveVistoria(
          _makeVistoria(
            id: 'v1',
            construtoraId: 'c1',
            obraId: 'o1',
            loteId: 'lo1',
            status: ValidacaoStatus.reprovado,
          ),
        );
        await repo.saveVistoria(
          _makeVistoria(
            id: 'v2',
            construtoraId: 'c1',
            obraId: 'o1',
            loteId: 'lo2',
            status: ValidacaoStatus.aprovado,
          ),
        );
        // Outra obra e outra construtora não devem vazar
        await repo.saveVistoria(
          _makeVistoria(
            id: 'v3',
            construtoraId: 'c1',
            obraId: 'o2',
            loteId: 'lo3',
            status: ValidacaoStatus.reprovado,
          ),
        );
        await repo.saveVistoria(
          _makeVistoria(
            id: 'v4',
            construtoraId: 'c2',
            obraId: 'o1',
            loteId: 'lo4',
            status: ValidacaoStatus.reprovado,
          ),
        );

        final result = await repo.watchVistoriasObra('c1', 'o1').first;
        expect(result.map((v) => v.id), unorderedEquals(['v1', 'v2']));
      },
    );

    test(
      'LoteRepository.watchLotesPorLoteamentos faz chunking whereIn acima de 10 loteamentos',
      () async {
        final firestore = FakeFirebaseFirestore();
        final loteRepo = LoteRepository(firestore, EtapaRepository(firestore));
        final now = DateTime(2026, 12, 10);

        final loteamentoIds = <String>[];
        for (var i = 1; i <= 12; i++) {
          final ltId = 'lt_$i';
          loteamentoIds.add(ltId);
          final lote = Lote(
            id: 'lote_$i',
            construtoraId: 'c1',
            loteamentoId: ltId,
            quadraId: 'q1',
            name: 'Lote ${i.toString().padLeft(2, '0')}',
            createdAt: now,
            updatedAt: now,
          );
          await firestore.collection('lotes').doc(lote.id).set(lote.toJson());
        }

        final lotes = await loteRepo
            .watchLotesPorLoteamentos('c1', loteamentoIds)
            .first;
        expect(lotes.length, 12);
        expect(lotes.first.name, 'Lote 01');
        expect(lotes.last.name, 'Lote 12');
      },
    );

    test(
      'LoteRepository.watchLotesPorLoteamentos propaga erro quando um chunk falha mesmo após outro chunk emitir dados',
      () async {
        final chunk1Controller =
            StreamController<QuerySnapshot<Map<String, dynamic>>>();
        final chunk2Controller =
            StreamController<QuerySnapshot<Map<String, dynamic>>>();
        addTearDown(() async {
          await chunk1Controller.close();
          await chunk2Controller.close();
        });

        final baseFirestore = FakeFirebaseFirestore();
        final now = DateTime(2026, 12, 10);
        final lote1 = Lote(
          id: 'lote_1',
          construtoraId: 'c1',
          loteamentoId: 'lt_1',
          quadraId: 'q1',
          name: 'Lote 01',
          createdAt: now,
          updatedAt: now,
        );
        final lote2 = Lote(
          id: 'lote_8',
          construtoraId: 'c1',
          loteamentoId: 'lt_8',
          quadraId: 'q1',
          name: 'Lote 08',
          createdAt: now,
          updatedAt: now,
        );
        await baseFirestore
            .collection('lotes')
            .doc(lote1.id)
            .set(lote1.toJson());
        await baseFirestore
            .collection('lotes')
            .doc(lote2.id)
            .set(lote2.toJson());

        final snap1 = await baseFirestore
            .collection('lotes')
            .where('loteamentoId', isEqualTo: 'lt_1')
            .get();
        final snap2 = await baseFirestore
            .collection('lotes')
            .where('loteamentoId', isEqualTo: 'lt_8')
            .get();

        final firestore = _ChunkErrorFakeFirestore(
          baseFirestore,
          [chunk1Controller.stream, chunk2Controller.stream],
        );
        final loteRepo = LoteRepository(firestore, EtapaRepository(firestore));
        final loteamentoIds = <String>[
          for (var i = 1; i <= 12; i++) 'lt_$i',
        ];

        final expectation = expectLater(
          loteRepo.watchLotesPorLoteamentos('c1', loteamentoIds),
          emitsInOrder([
            predicate<List<Lote>>((list) => list.length == 2),
            emitsError(isA<StateError>()),
          ]),
        );

        chunk1Controller.add(snap1);
        chunk2Controller.add(snap2);
        await Future<void>.delayed(Duration.zero);
        chunk2Controller.addError(StateError('falha no chunk 2'));

        await expectation;
      },
    );
  });
}

class _ChunkErrorFakeFirestore implements FirebaseFirestore {
  final FakeFirebaseFirestore _delegate;
  final List<Stream<QuerySnapshot<Map<String, dynamic>>>> _chunkStreams;
  int _snapshotsCallIndex = 0;

  _ChunkErrorFakeFirestore(this._delegate, this._chunkStreams);

  Stream<QuerySnapshot<Map<String, dynamic>>> nextStream() {
    final idx = _snapshotsCallIndex++;
    return _chunkStreams[idx];
  }

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    if (collectionPath == 'lotes') {
      return _ErroringSecondChunkCollection(
        _delegate.collection('lotes'),
        nextStream,
      );
    }
    return _delegate.collection(collectionPath);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class
class _ErroringSecondChunkCollection
    implements CollectionReference<Map<String, dynamic>> {
  final CollectionReference<Map<String, dynamic>> _delegate;
  final Stream<QuerySnapshot<Map<String, dynamic>>> Function() _nextStream;

  _ErroringSecondChunkCollection(this._delegate, this._nextStream);

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) =>
      _delegate.doc(path);

  @override
  Query<Map<String, dynamic>> where(
    Object field, {
    Object? isEqualTo,
    Object? isNotEqualTo,
    Object? isLessThan,
    Object? isLessThanOrEqualTo,
    Object? isGreaterThan,
    Object? isGreaterThanOrEqualTo,
    Object? arrayContains,
    Iterable<Object?>? arrayContainsAny,
    Iterable<Object?>? whereIn,
    Iterable<Object?>? whereNotIn,
    bool? isNull,
  }) {
    final inner = _delegate.where(
      field,
      isEqualTo: isEqualTo,
      isNotEqualTo: isNotEqualTo,
      isLessThan: isLessThan,
      isLessThanOrEqualTo: isLessThanOrEqualTo,
      isGreaterThan: isGreaterThan,
      isGreaterThanOrEqualTo: isGreaterThanOrEqualTo,
      arrayContains: arrayContains,
      arrayContainsAny: arrayContainsAny,
      whereIn: whereIn,
      whereNotIn: whereNotIn,
      isNull: isNull,
    );
    return _ChunkQueryWrapper(inner, _nextStream);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class
class _ChunkQueryWrapper implements Query<Map<String, dynamic>> {
  final Query<Map<String, dynamic>> _delegate;
  final Stream<QuerySnapshot<Map<String, dynamic>>> Function() _nextStream;

  _ChunkQueryWrapper(this._delegate, this._nextStream);

  @override
  Query<Map<String, dynamic>> where(
    Object field, {
    Object? isEqualTo,
    Object? isNotEqualTo,
    Object? isLessThan,
    Object? isLessThanOrEqualTo,
    Object? isGreaterThan,
    Object? isGreaterThanOrEqualTo,
    Object? arrayContains,
    Iterable<Object?>? arrayContainsAny,
    Iterable<Object?>? whereIn,
    Iterable<Object?>? whereNotIn,
    bool? isNull,
  }) {
    return _ChunkQueryWrapper(
      _delegate.where(
        field,
        isEqualTo: isEqualTo,
        isNotEqualTo: isNotEqualTo,
        isLessThan: isLessThan,
        isLessThanOrEqualTo: isLessThanOrEqualTo,
        isGreaterThan: isGreaterThan,
        isGreaterThanOrEqualTo: isGreaterThanOrEqualTo,
        arrayContains: arrayContains,
        arrayContainsAny: arrayContainsAny,
        whereIn: whereIn,
        whereNotIn: whereNotIn,
        isNull: isNull,
      ),
      _nextStream,
    );
  }

  @override
  Stream<QuerySnapshot<Map<String, dynamic>>> snapshots({
    bool includeMetadataChanges = false,
    ListenSource source = ListenSource.defaultSource,
  }) => _nextStream();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
