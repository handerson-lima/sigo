import 'package:app/src/common_widgets/sigo_sidebar.dart';
import 'package:app/src/design_system/sigo_theme.dart';
import 'package:app/src/features/authentication/data/user_repository.dart';
import 'package:app/src/features/construtoras/routing/construtora_routes.dart';
import 'package:app/src/features/investidor/application/investidor_providers.dart';
import 'package:app/src/features/investidor/data/investidor_repository.dart';
import 'package:app/src/features/investidor/domain/investidor_models.dart';
import 'package:app/src/features/investidor/presentation/screens/admin_investidores_screen.dart';
import 'package:app/src/features/investidor/presentation/widgets/cadastrar_investidor_dialog.dart';
import 'package:app/src/features/obras/presentation/access_denied_screen.dart';
import 'package:app/src/features/obras/presentation/current_permissions_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late InvestidorRepository repository;
  final currencyFormat = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
  );

  Future<void> seedDefaultData(FakeFirebaseFirestore db) async {
    final now = DateTime.now();

    // Investidores da construtora c1 (2 aprovados, 1 pendente, 1 bloqueado) + 1 de outra construtora
    await db.collection('investidores').doc('inv1').set({
      'uid': 'inv1',
      'nome': 'Ana Silva',
      'email': 'ana@invest.com',
      'cpf': '111.222.333-44',
      'telefone': '11999990001',
      'status_aprovacao': 'aprovado',
      'docs_pendentes_count': 0,
      'construtora_id': 'c1',
      'lotes_vinculados': ['lote1', 'lote2'],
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
      'lotes_vinculados': ['lote3'],
      'created_at': Timestamp.fromDate(now.subtract(const Duration(days: 20))),
      'updated_at': Timestamp.fromDate(now.subtract(const Duration(days: 5))),
    });

    await db.collection('investidores').doc('inv3').set({
      'uid': 'inv3',
      'nome': 'Carla Mendes',
      'email': 'carla@invest.com',
      'cpf': '999.888.777-66',
      'telefone': '11999990003',
      'status_aprovacao': 'pendente',
      'docs_pendentes_count': 1,
      'construtora_id': 'c1',
      'lotes_vinculados': const <String>[],
      'created_at': Timestamp.fromDate(now.subtract(const Duration(days: 2))),
      'updated_at': Timestamp.fromDate(now.subtract(const Duration(days: 1))),
    });

    await db.collection('investidores').doc('inv4').set({
      'uid': 'inv4',
      'nome': 'Diego Rocha',
      'email': 'diego@invest.com',
      'cpf': '123.456.789-00',
      'telefone': '11999990004',
      'status_aprovacao': 'bloqueado',
      'docs_pendentes_count': 0,
      'construtora_id': 'c1',
      'lotes_vinculados': const <String>[],
      'created_at': Timestamp.fromDate(now.subtract(const Duration(days: 40))),
      'updated_at': Timestamp.fromDate(now.subtract(const Duration(days: 3))),
    });

    await db.collection('investidores').doc('inv_other').set({
      'uid': 'inv_other',
      'nome': 'Investidor Outra Construtora',
      'email': 'outro@invest.com',
      'cpf': '000.000.000-01',
      'telefone': '11999990005',
      'status_aprovacao': 'aprovado',
      'construtora_id': 'c2',
      'lotes_vinculados': ['lote9'],
      'created_at': Timestamp.fromDate(now),
      'updated_at': Timestamp.fromDate(now),
    });

    // Aportes: 1 ativo normal (>30d), 1 vencendo <=30d, 1 liquidado (não soma nos KPIs)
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
      'lote_id': 'lote3',
      'lote_identificacao': 'Q-02 L-05',
      'valor_aportado': 50000.0,
      'taxa_retorno_percentual': 10.0,
      'lucro_estimado': 5000.0,
      'valor_total_receber': 55000.0,
      'data_inicio': Timestamp.fromDate(
        now.subtract(const Duration(days: 170)),
      ),
      'prazo_meses': 6,
      'data_vencimento': Timestamp.fromDate(now.add(const Duration(days: 12))),
      'status': 'vencendo',
      'created_at': Timestamp.fromDate(now.subtract(const Duration(days: 170))),
    });

    await db.collection('aportes').doc('ap3').set({
      'id': 'ap3',
      'construtora_id': 'c1',
      'investidor_id': 'inv1',
      'investidor_nome': 'Ana Silva',
      'empreendimento_id': 'emp1',
      'lote_id': 'lote2',
      'lote_identificacao': 'Q-01 L-11',
      'valor_aportado': 30000.0,
      'taxa_retorno_percentual': 10.0,
      'lucro_estimado': 3000.0,
      'valor_total_receber': 33000.0,
      'data_inicio': Timestamp.fromDate(
        now.subtract(const Duration(days: 200)),
      ),
      'prazo_meses': 6,
      'data_vencimento': Timestamp.fromDate(
        now.subtract(const Duration(days: 20)),
      ),
      'status': 'liquidado',
      'created_at': Timestamp.fromDate(now.subtract(const Duration(days: 200))),
    });

    // Documentos: 2 em_analise + 1 aprovado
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

    await db.collection('documentos_investidor').doc('doc2').set({
      'id': 'doc2',
      'construtora_id': 'c1',
      'investidor_id': 'inv3',
      'tipo': 'cpf',
      'nome_arquivo': 'cpf_carla.pdf',
      'storage_path': 'investidores/inv3/cpf_carla.pdf',
      'status': 'em_analise',
      'uploaded_at': Timestamp.fromDate(now),
    });

    await db.collection('documentos_investidor').doc('doc3').set({
      'id': 'doc3',
      'construtora_id': 'c1',
      'investidor_id': 'inv1',
      'tipo': 'cnh',
      'nome_arquivo': 'cnh_ana.pdf',
      'storage_path': 'investidores/inv1/cnh_ana.pdf',
      'status': 'aprovado',
      'uploaded_at': Timestamp.fromDate(now.subtract(const Duration(days: 15))),
    });
  }

  Widget buildTestApp({
    required WidgetTester tester,
    required Widget child,
    List<dynamic> extraOverrides = const [],
  }) {
    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    return ProviderScope(
      overrides: [
        investidorRepositoryProvider.overrideWithValue(repository),
        trustedDevProvider.overrideWith((ref) => Stream.value(false)),
        construtoraPermissionProvider('c1').overrideWith(
          (ref) => Stream.value({
            'isActive': true,
            'isAdmin': true,
            'role': 'admin',
            'modules': const <String>[],
          }),
        ),
        ...extraOverrides.cast(),
      ],
      child: MaterialApp(home: child),
    );
  }

  setUp(() async {
    fakeFirestore = FakeFirebaseFirestore();
    repository = InvestidorRepository(fakeFirestore);
    await seedDefaultData(fakeFirestore);
  });

  testWidgets(
    'exibe os 5 KPI cards formatados em pt_BR com badge laranja e destaque <= 30d',
    (tester) async {
      DocumentoInvestidor? auditedFromKpi;
      var kpiAuditarCalled = false;

      await tester.pumpWidget(
        buildTestApp(
          tester: tester,
          child: AdminInvestidoresScreen(
            construtoraId: 'c1',
            onAuditarDocs: (doc) {
              kpiAuditarCalled = true;
              auditedFromKpi = doc;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final totalCaptadoCard = find.byKey(const ValueKey('kpi-total-captado'));
      expect(totalCaptadoCard, findsOneWidget);
      expect(
        find.descendant(
          of: totalCaptadoCard,
          matching: find.text(currencyFormat.format(150000.0)),
        ),
        findsOneWidget,
      );

      final totalAPagarCard = find.byKey(const ValueKey('kpi-total-a-pagar'));
      expect(totalAPagarCard, findsOneWidget);
      expect(
        find.descendant(
          of: totalAPagarCard,
          matching: find.text(currencyFormat.format(167000.0)),
        ),
        findsOneWidget,
      );

      final ativosCard = find.byKey(const ValueKey('kpi-investidores-ativos'));
      expect(ativosCard, findsOneWidget);
      expect(
        find.descendant(of: ativosCard, matching: find.text('2')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: ativosCard, matching: find.text('1 pendente(s)')),
        findsOneWidget,
      );

      final docsCard = find.byKey(const ValueKey('kpi-docs-em-analise'));
      expect(docsCard, findsOneWidget);
      expect(
        find.descendant(of: docsCard, matching: find.text('2')),
        findsNWidgets(2), // valor principal + badge laranja
      );

      // Verifica badge de alerta de documentos (lotPausedInk no Aurora Light)
      final orangeBadge = find.descendant(
        of: docsCard,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).color ==
                  SigoTheme.lightExtension.lotPausedInk,
        ),
      );
      expect(orangeBadge, findsOneWidget);

      final vencendoCard = find.byKey(
        const ValueKey('kpi-aportes-vencendo-30d'),
      );
      expect(vencendoCard, findsOneWidget);
      expect(
        find.descendant(of: vencendoCard, matching: find.text('1')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: vencendoCard, matching: find.text('Alerta')),
        findsOneWidget,
      );

      // Clicar no KPI Docs em Análise abre a aba de documentos e dispara onAuditarDocs
      await tester.tap(docsCard);
      await tester.pumpAndSettle();

      expect(kpiAuditarCalled, isTrue);
      expect(auditedFromKpi, isNull);
      expect(find.text('cnh_bruno.pdf'), findsOneWidget);
      expect(find.text('cpf_carla.pdf'), findsOneWidget);
    },
  );

  testWidgets(
    'filtra carteira por status e busca e aprova investidor pendente no FakeFirebaseFirestore',
    (tester) async {
      InvestidorProfile? selectedForAporte;

      await tester.pumpWidget(
        buildTestApp(
          tester: tester,
          child: AdminInvestidoresScreen(
            construtoraId: 'c1',
            onNovoAporte: (inv) => selectedForAporte = inv,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Filtra por Pendente
      await tester.tap(find.byKey(const ValueKey('filter-status-pendente')));
      await tester.pumpAndSettle();

      expect(find.text('Carla Mendes'), findsOneWidget);
      expect(find.text('Ana Silva'), findsNothing);
      expect(find.text('Bruno Costa'), findsNothing);

      // Aprova Carla Mendes
      await tester.tap(find.byKey(const ValueKey('aprovar-inv3')));
      await tester.pumpAndSettle();

      final updatedDoc = await fakeFirestore
          .collection('investidores')
          .doc('inv3')
          .get();
      expect(updatedDoc.data()?['status_aprovacao'], 'aprovado');

      // KPI Investidores Ativos atualizado para 3 e pendentes para 0
      final ativosCard = find.byKey(const ValueKey('kpi-investidores-ativos'));
      expect(
        find.descendant(of: ativosCard, matching: find.text('3')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: ativosCard, matching: find.text('0 pendente(s)')),
        findsOneWidget,
      );

      // Volta para Todos e busca por CPF (sem pontuação)
      await tester.tap(find.text('Todos'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('investidores-search-field')),
        '55566677788',
      );
      await tester.pumpAndSettle();

      expect(find.text('Bruno Costa'), findsOneWidget);
      expect(find.text('Ana Silva'), findsNothing);
      expect(find.text('Carla Mendes'), findsNothing);

      // Aciona Novo Aporte na linha do Bruno
      await tester.tap(find.byKey(const ValueKey('novo-aporte-inv2')));
      await tester.pumpAndSettle();
      expect(selectedForAporte?.uid, 'inv2');
    },
  );

  testWidgets(
    'exibe destaque de aporte vencendo <= 30 dias e aba de documentos em análise',
    (tester) async {
      DocumentoInvestidor? auditedDoc;
      Aporte? renewedAporte;

      await tester.pumpWidget(
        buildTestApp(
          tester: tester,
          child: AdminInvestidoresScreen(
            construtoraId: 'c1',
            onAuditarDocs: (doc) => auditedDoc = doc,
            onRenovarAporte: (aporte) => renewedAporte = aporte,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Abre aba Aportes
      await tester.tap(find.text('Aportes'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Q-01 L-10'), findsOneWidget);
      expect(find.textContaining('Q-02 L-05'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('aporte-alerta-ap2')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('aporte-alerta-ap1')),
        findsNothing,
      );

      // Verifica cor de destaque laranja/âmbar no card de aporte vencendo
      final ap2Card = tester.widget<Card>(
        find.byKey(const ValueKey('aporte-card-ap2')),
      );
      expect(ap2Card.color, const Color(0xFFFFF7ED));

      // Callback Renovar
      await tester.tap(find.byKey(const ValueKey('renovar-aporte-ap2')));
      await tester.pumpAndSettle();
      expect(renewedAporte?.id, 'ap2');

      // Abre aba Documentos em Análise
      await tester.tap(find.text('Documentos em Análise'));
      await tester.pumpAndSettle();

      expect(find.text('cnh_bruno.pdf'), findsOneWidget);
      expect(find.text('cpf_carla.pdf'), findsOneWidget);
      expect(find.text('cnh_ana.pdf'), findsNothing);
      expect(find.text('Em análise'), findsNWidgets(2));

      await tester.tap(find.byKey(const ValueKey('auditar-doc-doc1')));
      await tester.pumpAndSettle();
      expect(auditedDoc?.id, 'doc1');
    },
  );

  testWidgets(
    'bloqueia investidor aprovado via ValueKey bloquear-inv1 e atualiza KPIs',
    (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          tester: tester,
          child: const AdminInvestidoresScreen(construtoraId: 'c1'),
        ),
      );
      await tester.pumpAndSettle();

      final ativosCard = find.byKey(const ValueKey('kpi-investidores-ativos'));
      expect(
        find.descendant(of: ativosCard, matching: find.text('2')),
        findsOneWidget,
      );

      await tester.ensureVisible(find.byKey(const ValueKey('bloquear-inv1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('bloquear-inv1')));
      await tester.pumpAndSettle();

      final inv1Doc = await fakeFirestore
          .collection('investidores')
          .doc('inv1')
          .get();
      expect(inv1Doc.data()?['status_aprovacao'], 'bloqueado');

      expect(
        find.descendant(of: ativosCard, matching: find.text('1')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('investidor-card-inv1')),
          matching: find.text('Reativar e Aportar'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'renderiza sem overflow em viewport estreito 360x800 em todas as abas',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            investidorRepositoryProvider.overrideWithValue(repository),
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
          child: const MaterialApp(
            home: AdminInvestidoresScreen(construtoraId: 'c1'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('btn-copiar-link-convite')), findsOneWidget);
      expect(find.byKey(const Key('btn-cadastrar-investidor')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('admin-publicar-marco-button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('admin-novo-aporte-button')),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Aportes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Aportes'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Documentos em Análise'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Documentos em Análise'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'exibe estado orientativo quando construtoraId está vazio',
    (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          tester: tester,
          child: const AdminInvestidoresScreen(construtoraId: '   '),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nenhuma construtora selecionada'), findsOneWidget);
    },
  );

  testWidgets(
    'SigoSidebar exibe Investidores para admin e gestor e oculta para membro comum',
    (tester) async {
      Future<void> pumpSidebarWithMember(
        String label,
        Map<String, dynamic> member,
      ) async {
        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey('sidebar-$label'),
            overrides: [
              trustedDevProvider.overrideWith((ref) => Stream.value(false)),
              construtoraPermissionProvider('c1').overrideWith(
                (ref) => Stream.value(member),
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(
                body: SigoSidebar(
                  activeRoute: '/construtoras/c1/investidores',
                  isCollapsed: false,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      // Admin vê Investidores
      await pumpSidebarWithMember('admin', {
        'isActive': true,
        'isAdmin': true,
        'role': 'admin',
        'modules': const <String>[],
      });
      expect(find.text('Investidores'), findsOneWidget);

      // Gestor vê Investidores
      await pumpSidebarWithMember('gestor', {
        'isActive': true,
        'isAdmin': false,
        'role': 'gestor',
        'modules': const <String>[],
      });
      expect(find.text('Investidores'), findsOneWidget);

      // Membro comum não vê Investidores
      await pumpSidebarWithMember('operador', {
        'isActive': true,
        'isAdmin': false,
        'role': 'operador',
        'modules': const <String>[],
      });
      expect(find.text('Investidores'), findsNothing);
    },
  );

  testWidgets(
    'rota /construtoras/:cId/investidores permite gestor e bloqueia membro comum',
    (tester) async {
      tester.view.physicalSize = const Size(1366, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      Future<void> pumpRouteWithMember(
        String label,
        Map<String, dynamic> member,
      ) async {
        final router = GoRouter(
          initialLocation: '/construtoras/c1/investidores',
          routes: construtoraRoutes,
        );
        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey('route-$label'),
            overrides: [
              investidorRepositoryProvider.overrideWithValue(repository),
              trustedDevProvider.overrideWith((ref) => Stream.value(false)),
              construtoraPermissionProvider('c1').overrideWith(
                (ref) => Stream.value(member),
              ),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();
      }

      await pumpRouteWithMember('gestor', {
        'isActive': true,
        'isAdmin': false,
        'role': 'gestor',
        'modules': const <String>[],
      });
      expect(find.byType(AdminInvestidoresScreen), findsOneWidget);
      expect(find.byType(AccessDeniedScreen), findsNothing);

      await pumpRouteWithMember('operador', {
        'isActive': true,
        'isAdmin': false,
        'role': 'operador',
        'modules': const <String>[],
      });
      expect(find.byType(AccessDeniedScreen), findsOneWidget);
      expect(find.byType(AdminInvestidoresScreen), findsNothing);
    },
  );

  testWidgets(
    'toque em btn-copiar-link-convite grava URL no Clipboard e exibe SnackBar',
    (tester) async {
      String? copiedText;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          final args = call.arguments as Map<dynamic, dynamic>?;
          copiedText = args?['text'] as String?;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );

      await tester.pumpWidget(
        buildTestApp(
          tester: tester,
          child: AdminInvestidoresScreen(
            construtoraId: 'c1',
            inviteBaseUri: Uri.parse('https://sigo.app/'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn-copiar-link-convite')));
      await tester.pumpAndSettle();

      expect(
        copiedText,
        'https://sigo.app/#/investidor/cadastro?construtoraId=c1',
      );
      expect(
        find.text(
          'Link de convite copiado! Envie para o investidor se cadastrar.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'toque em btn-cadastrar-investidor dispara callback e abre dialog no fluxo padrão',
    (tester) async {
      var callbackCalled = false;

      await tester.pumpWidget(
        buildTestApp(
          tester: tester,
          child: AdminInvestidoresScreen(
            construtoraId: 'c1',
            onCadastrarInvestidor: () => callbackCalled = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn-cadastrar-investidor')));
      await tester.pumpAndSettle();
      expect(callbackCalled, isTrue);

      // Sem callback: abre o CadastrarInvestidorDialog
      await tester.pumpWidget(
        buildTestApp(
          tester: tester,
          child: const AdminInvestidoresScreen(construtoraId: 'c1'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn-cadastrar-investidor')));
      await tester.pumpAndSettle();

      expect(find.byType(CadastrarInvestidorDialog), findsOneWidget);
      expect(find.byKey(const Key('cad-inv-nome')), findsOneWidget);
    },
  );
}
