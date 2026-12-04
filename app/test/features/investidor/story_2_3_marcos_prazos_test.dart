import 'package:app/src/features/authentication/data/auth_repository.dart';
import 'package:app/src/features/authentication/data/user_repository.dart';
import 'package:app/src/features/investidor/application/investidor_providers.dart';
import 'package:app/src/features/investidor/data/investidor_repository.dart';
import 'package:app/src/features/investidor/domain/investidor_models.dart';
import 'package:app/src/features/investidor/presentation/screens/admin_investidores_screen.dart';
import 'package:app/src/features/investidor/presentation/widgets/auditoria_doc_drawer.dart';
import 'package:app/src/features/investidor/presentation/widgets/novo_aporte_dialog.dart';
import 'package:app/src/features/investidor/presentation/widgets/publicar_marco_dialog.dart';
import 'package:app/src/features/investidor/presentation/widgets/renovar_aporte_dialog.dart';
import 'package:app/src/features/lotes/domain/lote.dart';
import 'package:app/src/features/obras/presentation/current_permissions_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

class _FakeUser extends Fake implements User {
  @override
  final String uid;

  @override
  String? get email => 'admin@teste.com';

  _FakeUser(this.uid);
}

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late InvestidorRepository repository;
  final currencyFormat = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
  );
  final dateFormat = DateFormat('dd/MM/yyyy');

  Future<void> seedDefaultData(FakeFirebaseFirestore db) async {
    final now = DateTime.now();

    await db.collection('investidores').doc('inv1').set({
      'uid': 'inv1',
      'nome': 'Ana Silva',
      'email': 'ana@invest.com',
      'cpf': '111.222.333-44',
      'telefone': '11999990001',
      'status_aprovacao': 'aprovado',
      'docs_pendentes_count': 0,
      'construtora_id': 'c1',
      'lotes_vinculados': ['lote1'],
      'created_at': Timestamp.fromDate(now.subtract(const Duration(days: 30))),
      'updated_at': Timestamp.fromDate(now.subtract(const Duration(days: 10))),
    });

    await db.collection('investidores').doc('inv2').set({
      'uid': 'inv2',
      'nome': 'Bruno Costa',
      'email': 'bruno@invest.com',
      'cpf': '555.666.777-88',
      'telefone': '11999990002',
      'status_aprovacao': 'aprovado',
      'docs_pendentes_count': 1,
      'construtora_id': 'c1',
      'lotes_vinculados': ['lote2'],
      'created_at': Timestamp.fromDate(now.subtract(const Duration(days: 20))),
      'updated_at': Timestamp.fromDate(now.subtract(const Duration(days: 5))),
    });

    await db.collection('aportes').doc('ap1').set({
      'id': 'ap1',
      'construtora_id': 'c1',
      'investidor_id': 'inv1',
      'investidor_nome': 'Ana Silva',
      'empreendimento_id': 'emp1',
      'lote_id': 'lote1',
      'lote_identificacao': 'Q-01 L-10',
      'valor_aportado': 100000.0,
      'taxa_retorno_percentual': 12.0,
      'lucro_estimado': 12000.0,
      'valor_total_receber': 112000.0,
      'data_inicio': Timestamp.fromDate(now.subtract(const Duration(days: 60))),
      'prazo_meses': 6,
      'data_vencimento': Timestamp.fromDate(now.add(const Duration(days: 120))),
      'status': 'ativo',
      'created_at': Timestamp.fromDate(now.subtract(const Duration(days: 60))),
    });

    await db.collection('aportes').doc('ap2').set({
      'id': 'ap2',
      'construtora_id': 'c1',
      'investidor_id': 'inv2',
      'investidor_nome': 'Bruno Costa',
      'empreendimento_id': 'emp1',
      'lote_id': 'lote2',
      'lote_identificacao': 'Q-02 L-05',
      'valor_aportado': 50000.0,
      'taxa_retorno_percentual': 10.0,
      'lucro_estimado': 5000.0,
      'valor_total_receber': 55000.0,
      'data_inicio': Timestamp.fromDate(
        now.subtract(const Duration(days: 170)),
      ),
      'prazo_meses': 6,
      'data_vencimento': Timestamp.fromDate(now.add(const Duration(days: 10))),
      'status': 'vencendo',
      'created_at': Timestamp.fromDate(now.subtract(const Duration(days: 170))),
    });

    await db.collection('documentos_investidor').doc('doc1').set({
      'id': 'doc1',
      'construtora_id': 'c1',
      'investidor_id': 'inv2',
      'tipo': 'cnh',
      'nome_arquivo': 'cnh_bruno.pdf',
      'storage_path': 'investidores/inv2/cnh_bruno.pdf',
      'status': 'em_analise',
      'uploaded_at': Timestamp.fromDate(now.subtract(const Duration(days: 1))),
    });
  }

  Widget buildTestApp({
    required WidgetTester tester,
    required Widget child,
    User? currentUser,
    bool overrideNullUser = false,
  }) {
    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final user = overrideNullUser ? null : (currentUser ?? _FakeUser('admin-123'));

    return ProviderScope(
      overrides: [
        investidorRepositoryProvider.overrideWithValue(repository),
        authStateChangesProvider.overrideWith((ref) => Stream.value(user)),
        trustedDevProvider.overrideWith((ref) => Stream.value(false)),
        construtoraPermissionProvider('c1').overrideWith(
          (ref) => Stream.value({
            'isActive': true,
            'isAdmin': true,
            'role': 'admin',
            'modules': const <String>[],
          }),
        ),
      ],
      child: MaterialApp(home: child),
    );
  }

  List<Lote> buildSampleLotes() {
    final now = DateTime(2026, 1, 10);
    return [
      Lote(
        id: 'lote1',
        construtoraId: 'c1',
        loteamentoId: 'Residencial Alpha',
        quadraId: 'Q-01',
        name: 'Q-01 L-10',
        createdAt: now,
        updatedAt: now,
      ),
      Lote(
        id: 'lote2',
        construtoraId: 'c1',
        loteamentoId: 'Residencial Alpha',
        quadraId: 'Q-02',
        name: 'Q-02 L-05',
        createdAt: now,
        updatedAt: now,
      ),
    ];
  }

  setUp(() async {
    fakeFirestore = FakeFirebaseFirestore();
    repository = InvestidorRepository(fakeFirestore);
    await seedDefaultData(fakeFirestore);
  });

  testWidgets(
    'RenovarAporteDialog pré-preenche dados, atualiza preview e executa renovação atômica',
    (tester) async {
      final ap2Snap = await fakeFirestore.collection('aportes').doc('ap2').get();
      final aporteAnterior = Aporte.fromFirestore(ap2Snap);
      final diaSeguinteEsperado = DateTime(
        aporteAnterior.dataVencimento.year,
        aporteAnterior.dataVencimento.month,
        aporteAnterior.dataVencimento.day,
      ).add(const Duration(days: 1));

      await tester.pumpWidget(
        buildTestApp(
          tester: tester,
          child: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () => RenovarAporteDialog.show(
                    context,
                    aporte: aporteAnterior,
                  ),
                  child: const Text('Abrir Renovar'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir Renovar'));
      await tester.pumpAndSettle();

      // Verifica pré-preenchimento
      final valorField = tester.widget<TextFormField>(
        find.byKey(const ValueKey('renovar_aporte_valor_field')),
      );
      final taxaField = tester.widget<TextFormField>(
        find.byKey(const ValueKey('renovar_aporte_taxa_field')),
      );
      final prazoField = tester.widget<TextFormField>(
        find.byKey(const ValueKey('renovar_aporte_prazo_field')),
      );

      expect(valorField.controller?.text, '50000,00');
      expect(taxaField.controller?.text, '10,00');
      expect(prazoField.controller?.text, '6');
      expect(
        find.text(dateFormat.format(diaSeguinteEsperado)),
        findsOneWidget,
      );

      // Preview inicial
      final previewCard = find.byKey(
        const ValueKey('renovar_aporte_calculo_card'),
      );
      expect(
        find.descendant(
          of: previewCard,
          matching: find.text(currencyFormat.format(5000.0)),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: previewCard,
          matching: find.text(currencyFormat.format(55000.0)),
        ),
        findsOneWidget,
      );

      // Altera valores e verifica preview em tempo real
      await tester.enterText(
        find.byKey(const ValueKey('renovar_aporte_valor_field')),
        '80000,00',
      );
      await tester.enterText(
        find.byKey(const ValueKey('renovar_aporte_taxa_field')),
        '15,0',
      );
      await tester.enterText(
        find.byKey(const ValueKey('renovar_aporte_prazo_field')),
        '12',
      );
      await tester.pumpAndSettle();

      final vencimentoAtualizado = Aporte.calcularDataVencimento(
        diaSeguinteEsperado,
        12,
      );
      expect(
        find.descendant(
          of: previewCard,
          matching: find.text(currencyFormat.format(12000.0)),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: previewCard,
          matching: find.text(currencyFormat.format(92000.0)),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: previewCard,
          matching: find.text(dateFormat.format(vencimentoAtualizado)),
        ),
        findsOneWidget,
      );

      // Confirma renovação
      await tester.tap(
        find.byKey(const ValueKey('renovar_aporte_confirmar_button')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(RenovarAporteDialog), findsNothing);
      expect(find.text('Aporte renovado com sucesso.'), findsOneWidget);

      final aportesSnap = await fakeFirestore.collection('aportes').get();
      expect(aportesSnap.docs.length, 3);

      final anteriorAtualizado = await fakeFirestore
          .collection('aportes')
          .doc('ap2')
          .get();
      expect(anteriorAtualizado.data()?['status'], 'renovado');

      final novoDoc = aportesSnap.docs.firstWhere(
        (d) => d.id != 'ap1' && d.id != 'ap2',
      );
      expect(novoDoc.data()['investidor_id'], 'inv2');
      expect(novoDoc.data()['lote_id'], 'lote2');
      expect(novoDoc.data()['valor_aportado'], 80000.0);
      expect(novoDoc.data()['taxa_retorno_percentual'], 15.0);
      expect(novoDoc.data()['lucro_estimado'], 12000.0);
      expect(novoDoc.data()['valor_total_receber'], 92000.0);
      expect(novoDoc.data()['prazo_meses'], 12);
      expect(novoDoc.data()['status'], 'ativo');
    },
  );

  testWidgets(
    'AdminInvestidoresScreen confirma liquidação do aporte e atualiza status para liquidado',
    (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          tester: tester,
          child: const AdminInvestidoresScreen(construtoraId: 'c1'),
        ),
      );
      await tester.pumpAndSettle();

      // Abre aba Aportes
      await tester.tap(find.text('Aportes'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('liquidar-aporte-ap2')));
      await tester.pumpAndSettle();

      expect(find.text('Liquidar aporte'), findsOneWidget);
      expect(
        find.textContaining('Confirmar liquidação do aporte de Bruno Costa'),
        findsOneWidget,
      );

      await tester.tap(find.text('Confirmar liquidação'));
      await tester.pumpAndSettle();

      expect(find.text('Aporte liquidado com sucesso.'), findsOneWidget);

      final ap2Atualizado = await fakeFirestore
          .collection('aportes')
          .doc('ap2')
          .get();
      expect(ap2Atualizado.data()?['status'], 'liquidado');
    },
  );

  testWidgets(
    'PublicarMarcoDialog grava marco visível e marco oculto em marcos_lote',
    (tester) async {
      final lotes = buildSampleLotes();

      await tester.pumpWidget(
        buildTestApp(
          tester: tester,
          child: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () => PublicarMarcoDialog.show(
                    context,
                    construtoraId: 'c1',
                    lotesOverride: lotes,
                  ),
                  child: const Text('Abrir Marco'),
                ),
              ),
            ),
          ),
        ),
      );

      // 1) Publica marco visível (default true)
      await tester.tap(find.text('Abrir Marco'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('publicar_marco_lote_dropdown')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Q-01 L-10 — Residencial Alpha').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('publicar_marco_titulo_field')),
        'Fundação concluída',
      );
      await tester.enterText(
        find.byKey(const ValueKey('publicar_marco_descricao_field')),
        'Radier finalizado e curado.',
      );

      await tester.tap(
        find.byKey(const ValueKey('publicar_marco_confirmar_button')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PublicarMarcoDialog), findsNothing);
      expect(find.text('Marco publicado com sucesso.'), findsOneWidget);

      // 2) Publica marco oculto (switch desligado) na categoria Burocrático
      await tester.tap(find.text('Abrir Marco'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('publicar_marco_lote_dropdown')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Q-02 L-05 — Residencial Alpha').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('publicar_marco_titulo_field')),
        'Vistoria interna de prefeitura',
      );
      await tester.enterText(
        find.byKey(const ValueKey('publicar_marco_descricao_field')),
        'Aguardando protocolo.',
      );

      await tester.tap(
        find.byKey(const ValueKey('publicar_marco_categoria_dropdown')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Burocrático').last);
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('publicar_marco_visivel_switch')),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('publicar_marco_confirmar_button')),
      );
      await tester.pumpAndSettle();

      final marcosSnap = await fakeFirestore.collection('marcos_lote').get();
      expect(marcosSnap.docs.length, 2);

      final marcoVisivel = marcosSnap.docs.firstWhere(
        (d) => d.data()['titulo'] == 'Fundação concluída',
      );
      expect(marcoVisivel.data()['construtora_id'], 'c1');
      expect(marcoVisivel.data()['lote_id'], 'lote1');
      expect(marcoVisivel.data()['categoria'], 'obra');
      expect(marcoVisivel.data()['visivel_investidor'], isTrue);
      expect(marcoVisivel.data()['autor_id'], 'admin-123');

      final marcoOculto = marcosSnap.docs.firstWhere(
        (d) => d.data()['titulo'] == 'Vistoria interna de prefeitura',
      );
      expect(marcoOculto.data()['construtora_id'], 'c1');
      expect(marcoOculto.data()['lote_id'], 'lote2');
      expect(marcoOculto.data()['categoria'], 'burocratico');
      expect(marcoOculto.data()['visivel_investidor'], isFalse);
    },
  );

  testWidgets(
    'botões integrados em AdminInvestidoresScreen abrem NovoAporteDialog, RenovarAporteDialog, PublicarMarcoDialog e AuditoriaDocDrawer',
    (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          tester: tester,
          child: const AdminInvestidoresScreen(construtoraId: 'c1'),
        ),
      );
      await tester.pumpAndSettle();

      // 1) Botão Publicar Marco no topo abre PublicarMarcoDialog
      await tester.tap(
        find.byKey(const ValueKey('admin-publicar-marco-button')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PublicarMarcoDialog), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      // 2) Botão Novo Aporte no topo abre NovoAporteDialog
      await tester.tap(
        find.byKey(const ValueKey('admin-novo-aporte-button')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(NovoAporteDialog), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      // 3) Botão Novo Aporte na linha do investidor abre NovoAporteDialog pré-selecionado
      await tester.tap(find.byKey(const ValueKey('novo-aporte-inv1')));
      await tester.pumpAndSettle();
      expect(find.byType(NovoAporteDialog), findsOneWidget);
      expect(find.text('Ana Silva (Aprovado)'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      // 4) Ação Renovar na aba Aportes abre RenovarAporteDialog
      await tester.tap(find.text('Aportes'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('renovar-aporte-ap2')));
      await tester.pumpAndSettle();
      expect(find.byType(RenovarAporteDialog), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      // 5) Card KPI Docs em Análise abre AuditoriaDocDrawer
      await tester.tap(find.byKey(const ValueKey('kpi-docs-em-analise')));
      await tester.pumpAndSettle();
      expect(find.byType(AuditoriaDocDrawer), findsOneWidget);
      await tester.tap(find.byTooltip('Fechar'));
      await tester.pumpAndSettle();

      // 6) Botão Auditar na aba Documentos em Análise abre AuditoriaDocDrawer
      await tester.tap(find.byKey(const ValueKey('auditar-doc-doc1')));
      await tester.pumpAndSettle();
      expect(find.byType(AuditoriaDocDrawer), findsOneWidget);
    },
  );

  testWidgets(
    'PublicarMarcoDialog carrega lotes do FakeFirebaseFirestore sem lotesOverride e valida autor_id autenticado',
    (tester) async {
      final lotes = buildSampleLotes();
      for (final lote in lotes) {
        await fakeFirestore.collection('lotes').doc(lote.id).set(lote.toJson());
      }

      await tester.pumpWidget(
        buildTestApp(
          tester: tester,
          currentUser: _FakeUser('admin-123'),
          child: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () => PublicarMarcoDialog.show(
                    context,
                    construtoraId: '  c1  ',
                    firestore: fakeFirestore,
                  ),
                  child: const Text('Abrir Marco Firestore'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir Marco Firestore'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('publicar_marco_lote_dropdown')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Q-01 L-10 — Residencial Alpha'), findsWidgets);
      expect(find.text('Q-02 L-05 — Residencial Alpha'), findsWidgets);

      await tester.tap(find.text('Q-01 L-10 — Residencial Alpha').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('publicar_marco_titulo_field')),
        'Infraestrutura iniciada',
      );
      await tester.enterText(
        find.byKey(const ValueKey('publicar_marco_descricao_field')),
        'Terraplanagem concluída.',
      );

      await tester.tap(
        find.byKey(const ValueKey('publicar_marco_confirmar_button')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PublicarMarcoDialog), findsNothing);
      final marcosSnap = await fakeFirestore.collection('marcos_lote').get();
      expect(marcosSnap.docs, hasLength(1));
      expect(marcosSnap.docs.first.data()['autor_id'], 'admin-123');
      expect(marcosSnap.docs.first.data()['construtora_id'], 'c1');
      expect(marcosSnap.docs.first.data()['lote_id'], 'lote1');
    },
  );

  testWidgets(
    'PublicarMarcoDialog bloqueia envio com SnackBar quando usuário não está autenticado',
    (tester) async {
      final lotes = buildSampleLotes();

      await tester.pumpWidget(
        buildTestApp(
          tester: tester,
          overrideNullUser: true,
          child: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () => PublicarMarcoDialog.show(
                    context,
                    construtoraId: 'c1',
                    lotesOverride: lotes,
                  ),
                  child: const Text('Abrir Marco Sem Auth'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir Marco Sem Auth'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('publicar_marco_lote_dropdown')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Q-01 L-10 — Residencial Alpha').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('publicar_marco_titulo_field')),
        'Marco bloqueado sem auth',
      );

      await tester.tap(
        find.byKey(const ValueKey('publicar_marco_confirmar_button')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PublicarMarcoDialog), findsOneWidget);
      expect(
        find.text('Sessão expirada. Faça login novamente.'),
        findsOneWidget,
      );

      final marcosSnap = await fakeFirestore.collection('marcos_lote').get();
      expect(marcosSnap.docs, isEmpty);
    },
  );
}
