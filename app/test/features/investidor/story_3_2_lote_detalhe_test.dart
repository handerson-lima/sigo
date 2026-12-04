import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/src/design_system/sigo_theme.dart';
import 'package:app/src/features/etapas/domain/etapa.dart';
import 'package:app/src/features/investidor/application/investidor_providers.dart';
import 'package:app/src/features/investidor/data/investidor_repository.dart';
import 'package:app/src/features/investidor/presentation/screens/investidor_lote_detalhe_screen.dart';
import 'package:app/src/features/lotes/domain/lote.dart';

void main() {
  Widget buildTestApp({
    required FakeFirebaseFirestore firestore,
    required String loteId,
  }) {
    return ProviderScope(
      overrides: [
        investidorRepositoryProvider.overrideWithValue(
          InvestidorRepository(firestore),
        ),
      ],
      child: MaterialApp(
        theme: SigoTheme.lightTheme,
        home: InvestidorLoteDetalheScreen(loteId: loteId),
      ),
    );
  }

  Future<void> seedLote(
    FakeFirebaseFirestore firestore, {
    required String id,
    String construtoraId = 'const-1',
    String name = 'Lote 05 - Quadra B',
    String? logradouro = 'Rua das Palmeiras, 120',
    double? areaTerrenoM2 = 300.0,
    int progressoPercentual = 60,
    int etapasConcluidasCount = 3,
    int etapasTotalCount = 5,
    Map<String, String>? statusEtapasMap,
  }) async {
    final now = DateTime.utc(2026, 5, 1);
    final lote = Lote(
      id: id,
      construtoraId: construtoraId,
      loteamentoId: 'lot-1',
      quadraId: 'quad-1',
      name: name,
      logradouro: logradouro,
      areaTerrenoM2: areaTerrenoM2,
      progressoPercentual: progressoPercentual,
      etapasConcluidasCount: etapasConcluidasCount,
      etapasTotalCount: etapasTotalCount,
      statusEtapasMap: statusEtapasMap ??
          const {
            'muro': EtapaStatus.concluida,
            'cinza1': EtapaStatus.concluida,
            'cinza2': EtapaStatus.concluida,
            'cinza3': EtapaStatus.emAndamento,
            'branca': EtapaStatus.pendente,
          },
      createdAt: now,
      updatedAt: now,
    );
    await firestore.collection('lotes').doc(id).set(lote.toJson());
  }

  group('STORY-3.2 InvestidorLoteDetalheScreen', () {
    testWidgets(
      'renderiza progresso físico e etapas reais da coleção etapas',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        await seedLote(firestore, id: 'lote-1');

        final now = DateTime.utc(2026, 5, 1);
        final etapas = [
          Etapa(
            id: 'etapa-1',
            construtoraId: 'const-1',
            loteamentoId: 'lot-1',
            quadraId: 'quad-1',
            loteId: 'lote-1',
            nome: 'Muro Perimetral',
            ordem: 1,
            status: EtapaStatus.concluida,
            percentual: 100,
            createdAt: now,
            updatedAt: now,
          ),
          Etapa(
            id: 'etapa-2',
            construtoraId: 'const-1',
            loteamentoId: 'lot-1',
            quadraId: 'quad-1',
            loteId: 'lote-1',
            nome: 'Alvenaria Estrutural',
            ordem: 2,
            status: EtapaStatus.emAndamento,
            percentual: 50,
            createdAt: now,
            updatedAt: now,
          ),
          Etapa(
            id: 'etapa-3',
            construtoraId: 'const-1',
            loteamentoId: 'lot-1',
            quadraId: 'quad-1',
            loteId: 'lote-1',
            nome: 'Acabamento Fino',
            ordem: 3,
            status: EtapaStatus.pendente,
            percentual: 0,
            createdAt: now,
            updatedAt: now,
          ),
        ];

        for (final etapa in etapas) {
          await firestore.collection('etapas').doc(etapa.id).set(etapa.toJson());
        }

        await tester.pumpWidget(
          buildTestApp(firestore: firestore, loteId: 'lote-1'),
        );
        await tester.pumpAndSettle();

        expect(find.text('Acompanhamento da Obra'), findsOneWidget);
        expect(find.text('Lote 05 - Quadra B'), findsOneWidget);
        expect(find.text('Rua das Palmeiras, 120'), findsOneWidget);
        expect(find.text('Área do terreno: 300 m²'), findsOneWidget);
        expect(find.text('60%'), findsOneWidget);
        expect(find.text('3 de 5 etapas concluídas'), findsOneWidget);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);

        expect(find.text('Muro Perimetral'), findsOneWidget);
        expect(find.text('Alvenaria Estrutural'), findsOneWidget);
        expect(find.text('Acabamento Fino'), findsOneWidget);
        expect(find.text('Concluída'), findsOneWidget);
        expect(find.text('Em andamento'), findsOneWidget);
        expect(find.text('Pendente'), findsOneWidget);
      },
    );

    testWidgets(
      'usa fallback de statusEtapasMap quando coleção etapas estiver vazia',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        await seedLote(
          firestore,
          id: 'lote-fallback',
          progressoPercentual: 40,
          etapasConcluidasCount: 2,
          etapasTotalCount: 5,
          statusEtapasMap: const {
            'muro': EtapaStatus.concluida,
            'cinza1': EtapaStatus.concluida,
            'cinza2': EtapaStatus.emAndamento,
            'cinza3': EtapaStatus.pendente,
            'branca': EtapaStatus.pendente,
          },
        );

        await tester.pumpWidget(
          buildTestApp(firestore: firestore, loteId: 'lote-fallback'),
        );
        await tester.pumpAndSettle();

        expect(find.text('40%'), findsOneWidget);
        expect(find.text('2 de 5 etapas concluídas'), findsOneWidget);
        expect(find.text('Muro'), findsOneWidget);
        expect(find.text('Cinza/1ª'), findsOneWidget);
        expect(find.text('Cinza/2ª'), findsOneWidget);
        expect(find.text('Cinza/3ª'), findsOneWidget);
        expect(find.text('Branca/Acabamento'), findsOneWidget);
        expect(find.text('Concluída'), findsNWidgets(2));
        expect(find.text('Em andamento'), findsOneWidget);
        expect(find.text('Pendente'), findsNWidgets(2));
      },
    );

    testWidgets(
      'exibe apenas marcos com visivel_investidor == true e oculta marcos internos',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        await seedLote(firestore, id: 'lote-marcos');

        await firestore.collection('marcos_lote').doc('marco-publico-1').set({
          'id': 'marco-publico-1',
          'construtora_id': 'const-1',
          'lote_id': 'lote-marcos',
          'titulo': 'Fundação concluída',
          'descricao': 'Concretagem das sapatas finalizada.',
          'categoria': 'obra',
          'visivel_investidor': true,
          'data_evento': Timestamp.fromDate(DateTime(2026, 4, 15, 12)),
          'autor_id': 'admin-1',
        });

        await firestore.collection('marcos_lote').doc('marco-publico-2').set({
          'id': 'marco-publico-2',
          'construtora_id': 'const-1',
          'lote_id': 'lote-marcos',
          'titulo': 'Habite-se protocolado',
          'descricao': 'Documentação entregue na prefeitura.',
          'categoria': 'burocratico',
          'visivel_investidor': true,
          'data_evento': Timestamp.fromDate(DateTime(2026, 5, 2, 12)),
          'autor_id': 'admin-1',
        });

        await firestore.collection('marcos_lote').doc('marco-publico-3').set({
          'id': 'marco-publico-3',
          'construtora_id': 'const-1',
          'lote_id': 'lote-marcos',
          'titulo': 'Reserva comercial aberta',
          'descricao': 'Unidade disponibilizada para visitação.',
          'categoria': 'comercial',
          'visivel_investidor': true,
          'data_evento': Timestamp.fromDate(DateTime(2026, 5, 4, 12)),
          'autor_id': 'admin-1',
        });

        await firestore.collection('marcos_lote').doc('marco-interno').set({
          'id': 'marco-interno',
          'construtora_id': 'const-1',
          'lote_id': 'lote-marcos',
          'titulo': 'Ajuste interno de orçamento',
          'descricao': 'Nota interna não visível ao investidor.',
          'categoria': 'comercial',
          'visivel_investidor': false,
          'data_evento': Timestamp.fromDate(DateTime(2026, 5, 3, 12)),
          'autor_id': 'admin-1',
        });

        await tester.pumpWidget(
          buildTestApp(firestore: firestore, loteId: 'lote-marcos'),
        );
        await tester.pumpAndSettle();

        expect(find.text('Fundação concluída'), findsOneWidget);
        expect(find.text('Concretagem das sapatas finalizada.'), findsOneWidget);
        expect(find.text('Obra'), findsOneWidget);
        expect(find.text('15/04/2026'), findsOneWidget);

        expect(find.text('Habite-se protocolado'), findsOneWidget);
        expect(
          find.text('Documentação entregue na prefeitura.'),
          findsOneWidget,
        );
        expect(find.text('Burocrático'), findsOneWidget);
        expect(find.text('02/05/2026'), findsOneWidget);

        expect(find.text('Reserva comercial aberta'), findsOneWidget);
        expect(
          find.text('Unidade disponibilizada para visitação.'),
          findsOneWidget,
        );
        expect(find.text('Comercial'), findsOneWidget);
        expect(find.text('04/05/2026'), findsOneWidget);

        expect(find.text('Ajuste interno de orçamento'), findsNothing);
        expect(
          find.text('Nota interna não visível ao investidor.'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'exibe estado vazio amigável quando não houver marcos visíveis',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        await seedLote(firestore, id: 'lote-sem-marcos');

        await firestore.collection('marcos_lote').doc('marco-interno-only').set({
          'id': 'marco-interno-only',
          'construtora_id': 'const-1',
          'lote_id': 'lote-sem-marcos',
          'titulo': 'Marco Interno Oculto',
          'descricao': 'Não deve aparecer.',
          'categoria': 'obra',
          'visivel_investidor': false,
          'data_evento': Timestamp.fromDate(DateTime(2026, 5, 1, 12)),
          'autor_id': 'admin-1',
        });

        await tester.pumpWidget(
          buildTestApp(firestore: firestore, loteId: 'lote-sem-marcos'),
        );
        await tester.pumpAndSettle();

        expect(find.text('Marco Interno Oculto'), findsNothing);
        expect(
          find.text('Nenhum marco publicado para este lote até o momento.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'exibe estado claro quando o lote não for encontrado',
      (tester) async {
        final firestore = FakeFirebaseFirestore();

        await tester.pumpWidget(
          buildTestApp(firestore: firestore, loteId: 'lote-inexistente'),
        );
        await tester.pumpAndSettle();

        expect(find.text('Lote não encontrado'), findsOneWidget);
        expect(find.text('Voltar ao painel'), findsOneWidget);
      },
    );

    testWidgets(
      'renderiza sem RenderFlex overflow em viewport estreito (360x800)',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final firestore = FakeFirebaseFirestore();
        await seedLote(
          firestore,
          id: 'lote-narrow',
          name: 'Lote 12 - Quadra D Residencial Horizonte',
          logradouro: 'Avenida das Nações Unidas, 1450 - Setor Sul',
          areaTerrenoM2: 450.5,
          progressoPercentual: 80,
          etapasConcluidasCount: 4,
          etapasTotalCount: 5,
        );

        await tester.pumpWidget(
          buildTestApp(firestore: firestore, loteId: 'lote-narrow'),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Progresso físico da obra'), findsOneWidget);
        expect(find.text('4 de 5 etapas concluídas'), findsOneWidget);
        expect(find.text('80%'), findsOneWidget);
      },
    );
  });
}
