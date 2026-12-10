import 'dart:async';

import 'package:app/src/common_widgets/sigo_breadcrumbs.dart';
import 'package:app/src/common_widgets/sigo_module_card.dart';
import 'package:app/src/common_widgets/sigo_sidebar.dart';
import 'package:app/src/design_system/sigo_theme.dart';
import 'package:app/src/features/authentication/data/user_repository.dart';
import 'package:app/src/features/construtoras/routing/construtora_routes.dart';
import 'package:app/src/features/etapas/data/etapa_repository.dart';
import 'package:app/src/features/etapas/domain/etapa.dart';
import 'package:app/src/features/loteamentos/data/loteamento_repository.dart';
import 'package:app/src/features/loteamentos/domain/loteamento.dart';
import 'package:app/src/features/lotes/data/lote_repository.dart';
import 'package:app/src/features/lotes/domain/lote.dart';
import 'package:app/src/features/lotes/presentation/lote_detail_screen.dart';
import 'package:app/src/features/lotes/presentation/lote_summary_card.dart';
import 'package:app/src/features/lotes/presentation/lotes_list_screen.dart';
import 'package:app/src/features/obras/domain/obra_member.dart';
import 'package:app/src/features/obras/presentation/access_denied_screen.dart';
import 'package:app/src/features/obras/presentation/current_permissions_provider.dart';
import 'package:app/src/features/obras/presentation/obra_dashboard_screen.dart';
import 'package:app/src/features/validacao/data/validacao_repository.dart';
import 'package:app/src/features/validacao/domain/validacao_resumo.dart';
import 'package:app/src/features/validacao/domain/validacao_template.dart';
import 'package:app/src/features/validacao/domain/validacao_vistoria.dart';
import 'package:app/src/features/validacao/presentation/lote_validacoes_screen.dart';
import 'package:app/src/features/validacao/presentation/obra_validacoes_screen.dart';
import 'package:app/src/features/validacao/presentation/templates_list_screen.dart';
import 'package:app/src/features/validacao/presentation/validacao_form_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

Lote _makeLote({
  required String id,
  required String name,
  String loteamentoId = 'l1',
  String quadraId = 'q1',
  String? logradouro,
}) {
  final now = DateTime(2026, 12, 10);
  return Lote(
    id: id,
    construtoraId: 'c1',
    loteamentoId: loteamentoId,
    quadraId: quadraId,
    name: name,
    logradouro: logradouro,
    createdAt: now,
    updatedAt: now,
  );
}

ValidacaoVistoria _makeVistoria({
  required String id,
  required String loteId,
  required ValidacaoStatus status,
  String templateTitulo = 'Checklist de Alvenaria',
  String disciplina = 'alvenaria',
  List<ItemRespondido> itens = const [],
}) {
  final now = DateTime(2026, 12, 10, 10, 0);
  return ValidacaoVistoria(
    id: id,
    construtoraId: 'c1',
    obraId: 'o1',
    loteId: loteId,
    templateId: 'tpl_1',
    templateTitulo: templateTitulo,
    disciplina: disciplina,
    templateVersion: 1,
    status: status,
    inspetorUid: 'u1',
    inspetorNome: 'Engenheiro Lucas',
    dataVistoria: now,
    itensRespondidos: itens,
    createdAt: now,
    updatedAt: now,
  );
}

class _FakeValidacaoRepo implements ValidacaoRepository {
  final ValidacaoVistoria vistoria;
  _FakeValidacaoRepo(this.vistoria);

  @override
  Future<ValidacaoVistoria?> getVistoria(
    String construtoraId,
    String obraId,
    String loteId,
    String validacaoId,
  ) async => validacaoId == vistoria.id ? vistoria : null;

  @override
  Stream<List<ValidacaoVistoria>> watchVistoriasLote(
    String construtoraId,
    String obraId,
    String loteId,
  ) => Stream.value([vistoria]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeEtapaRepo implements EtapaRepository {
  @override
  Stream<List<Etapa>> watchEtapas(
    String construtoraId,
    String loteamentoId,
    String quadraId,
    String loteId,
  ) => Stream.value(const <Etapa>[]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('TemplatesListScreen exibe templates e detalhes de versão', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final now = DateTime(2026, 9, 18, 10, 0);
    final mockTemplates = [
      ValidacaoTemplate(
        id: 'tpl_1',
        construtoraId: 'c1',
        titulo: 'Checklist de Alvenaria',
        disciplina: 'alvenaria',
        version: 1,
        ativo: true,
        createdAt: now,
        updatedAt: now,
        itens: const [
          ChecklistTemplateItem(id: 'it_1', titulo: 'Prumo de paredes'),
        ],
      ),
      ValidacaoTemplate(
        id: 'tpl_2',
        construtoraId: 'c1',
        titulo: 'Inspeção Estrutural',
        disciplina: 'estrutura',
        version: 2,
        ativo: true,
        createdAt: now,
        updatedAt: now,
        itens: const [
          ChecklistTemplateItem(id: 'it_2', titulo: 'Armação de vigas'),
        ],
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trustedDevProvider.overrideWith((ref) => Stream.value(true)),
          templatesListStreamProvider(
            'c1',
          ).overrideWith((ref) => Stream.value(mockTemplates)),
        ],
        child: const MaterialApp(
          home: TemplatesListScreen(construtoraId: 'c1'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Templates de Validação & Qualidade'), findsWidgets);
    expect(find.text('Checklist de Alvenaria'), findsOneWidget);
    expect(find.text('Inspeção Estrutural'), findsOneWidget);
    expect(find.text('v1'), findsOneWidget);
    expect(find.text('v2'), findsOneWidget);
  });

  testWidgets(
    'LoteValidacoesScreen isolado sem GoRouter/Firebase renderiza sem exceção',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mockVistorias = [
        _makeVistoria(
          id: 'val_1',
          loteId: 'Lote 10',
          status: ValidacaoStatus.aprovado,
          itens: const [
            ItemRespondido(
              itemId: 'it_1',
              titulo: 'Prumo de paredes',
              status: ItemConformidadeStatus.conforme,
            ),
          ],
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trustedDevProvider.overrideWith((ref) => Stream.value(true)),
            loteVistoriasStreamProvider((
              construtoraId: 'c1',
              obraId: 'o1',
              loteId: 'Lote 10',
            )).overrideWith((ref) => Stream.value(mockVistorias)),
          ],
          child: const MaterialApp(
            home: LoteValidacoesScreen(
              construtoraId: 'c1',
              obraId: 'o1',
              loteId: 'Lote 10',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Validação & Qualidade do Lote'), findsWidgets);
      expect(find.text('Qualidade Conforme (100% Aprovado)'), findsOneWidget);
      expect(find.text('Checklist de Alvenaria'), findsOneWidget);
      expect(find.text('Aprovado'), findsOneWidget);
      expect(find.text('Lote: Lote 10'), findsOneWidget);
      expect(find.byType(SigoBreadcrumbs), findsNothing);
    },
  );

  testWidgets(
    'Navegação hierárquica exibe nome real do lote, breadcrumbs, Nova Vistoria e volta para detalhes',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final router = GoRouter(
        initialLocation:
            '/construtoras/c1/loteamentos/l1/quadras/q1/lotes/lo1/validacoes',
        routes: construtoraRoutes,
      );

      final lote = _makeLote(id: 'lo1', name: 'Lote 10 Real');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trustedDevProvider.overrideWith((ref) => Stream.value(true)),
            effectiveLoteamentoObraIdProvider((
              construtoraId: 'c1',
              loteamentoId: 'l1',
            )).overrideWithValue(const AsyncValue.data('o1')),
            watchLoteProvider('lo1').overrideWith((ref) => Stream.value(lote)),
            loteVistoriasStreamProvider((
              construtoraId: 'c1',
              obraId: 'o1',
              loteId: 'lo1',
            )).overrideWith((ref) => Stream.value(const [])),
            templatesListStreamProvider(
              'c1',
            ).overrideWith((ref) => Stream.value(const [])),
            etapaRepositoryProvider.overrideWithValue(_FakeEtapaRepo()),
          ],
          child: MaterialApp.router(
            theme: SigoTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(LoteValidacoesScreen), findsOneWidget);
      expect(find.text('Lote 10 Real'), findsOneWidget);
      expect(find.byType(SigoBreadcrumbs), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SigoBreadcrumbs),
          matching: find.text('Validações'),
        ),
        findsOneWidget,
      );

      // Vai para Nova Vistoria mantendo nome real do lote e volta para lista
      await tester.tap(find.text('Nova Vistoria'));
      await tester.pumpAndSettle();

      expect(find.byType(ValidacaoFormScreen), findsOneWidget);
      expect(
        router.state.uri.path,
        '/construtoras/c1/loteamentos/l1/quadras/q1/lotes/lo1/validacoes/nova',
      );
      expect(
        find.text('Nova Vistoria de Qualidade — Lote 10 Real'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('validacao_form_voltar_btn')));
      await tester.pumpAndSettle();

      expect(find.byType(LoteValidacoesScreen), findsOneWidget);
      expect(
        router.state.uri.path,
        '/construtoras/c1/loteamentos/l1/quadras/q1/lotes/lo1/validacoes',
      );

      // Botão Voltar em LoteValidacoesScreen retorna para detalhes do lote
      await tester.tap(find.byKey(const Key('lote_validacoes_voltar_btn')));
      await tester.pumpAndSettle();

      expect(find.byType(LoteDetailScreen), findsOneWidget);
      expect(
        router.state.uri.path,
        '/construtoras/c1/loteamentos/l1/quadras/q1/lotes/lo1/detalhes',
      );
    },
  );

  testWidgets(
    'LoteSummaryCard exibe selos de alerta para reprovado e reaberto e oculta quando aprovado',
    (tester) async {
      final lote = _makeLote(id: 'lo1', name: 'Lote 01');
      final resumoReprovado = calcularResumoQualidadeLote([
        _makeVistoria(
          id: 'v1',
          loteId: 'lo1',
          status: ValidacaoStatus.reprovado,
          itens: const [
            ItemRespondido(
              itemId: 'i1',
              titulo: 'Prumo',
              status: ItemConformidadeStatus.nao_conforme,
              observacao: 'Obs',
              fotos: ['local://1'],
            ),
            ItemRespondido(
              itemId: 'i2',
              titulo: 'Nível',
              status: ItemConformidadeStatus.nao_conforme,
              observacao: 'Obs 2',
              fotos: ['local://2'],
            ),
          ],
        ),
      ]);

      await tester.pumpWidget(
        MaterialApp(
          theme: SigoTheme.lightTheme,
          home: Scaffold(
            body: LoteSummaryCard(
              lote: lote,
              qualidadeResumo: resumoReprovado,
            ),
          ),
        ),
      );

      expect(find.text('Qualidade: Reprovado (2)'), findsOneWidget);

      final resumoReaberto = calcularResumoQualidadeLote([
        _makeVistoria(
          id: 'v2',
          loteId: 'lo1',
          status: ValidacaoStatus.reaberto,
        ),
      ]);

      await tester.pumpWidget(
        MaterialApp(
          theme: SigoTheme.lightTheme,
          home: Scaffold(
            body: LoteSummaryCard(
              lote: lote,
              qualidadeResumo: resumoReaberto,
            ),
          ),
        ),
      );

      expect(find.text('Qualidade: Re-inspeção (1)'), findsOneWidget);

      final resumoAprovado = calcularResumoQualidadeLote([
        _makeVistoria(
          id: 'v3',
          loteId: 'lo1',
          status: ValidacaoStatus.aprovado,
        ),
      ]);

      await tester.pumpWidget(
        MaterialApp(
          theme: SigoTheme.lightTheme,
          home: Scaffold(
            body: LoteSummaryCard(
              lote: lote,
              qualidadeResumo: resumoAprovado,
            ),
          ),
        ),
      );

      expect(
        find.byKey(const Key('lote_card_qualidade_alerta_lo1')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'LotesListScreen consome 1 stream da obra e não bloqueia cards quando stream está em loading/erro',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final lotes = [
        _makeLote(id: 'lo1', name: 'Lote 01'),
        _makeLote(id: 'lo2', name: 'Lote 02'),
      ];

      final pendingController = StreamController<List<ValidacaoVistoria>>();
      addTearDown(pendingController.close);

      final router = GoRouter(
        initialLocation: '/construtoras/c1/loteamentos/l1/quadras/q1/lotes',
        routes: [
          GoRoute(
            path: '/construtoras/c1/loteamentos/l1/quadras/q1/lotes',
            builder: (context, state) => const LotesListScreen(
              construtoraId: 'c1',
              loteamentoId: 'l1',
              quadraId: 'q1',
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trustedDevProvider.overrideWith((ref) => Stream.value(true)),
            effectiveLoteamentoObraIdProvider((
              construtoraId: 'c1',
              loteamentoId: 'l1',
            )).overrideWithValue(const AsyncValue.data('o1')),
            watchLotesProvider((
              construtoraId: 'c1',
              loteamentoId: 'l1',
              quadraId: 'q1',
            )).overrideWith((ref) => Stream.value(lotes)),
            obraVistoriasStreamProvider((
              construtoraId: 'c1',
              obraId: 'o1',
            )).overrideWith((ref) => pendingController.stream),
          ],
          child: MaterialApp.router(
            theme: SigoTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      );

      await tester.pump();
      await tester.pump();

      // Cards renderizam mesmo com vistorias em loading
      expect(find.byType(LoteSummaryCard), findsNWidgets(2));
      expect(find.text('Lote 01'), findsOneWidget);
      expect(find.text('Lote 02'), findsOneWidget);

      // Emite vistorias da obra: Lote 01 reprovado, Lote 02 aprovado
      pendingController.add([
        _makeVistoria(
          id: 'v1',
          loteId: 'lo1',
          status: ValidacaoStatus.reprovado,
        ),
        _makeVistoria(
          id: 'v2',
          loteId: 'lo2',
          status: ValidacaoStatus.aprovado,
        ),
      ]);
      await tester.pumpAndSettle();

      expect(find.text('Qualidade: Reprovado (1)'), findsOneWidget);
      expect(
        find.byKey(const Key('lote_card_qualidade_alerta_lo2')),
        findsNothing,
      );

      // Erro no stream de vistorias também não bloqueia cards
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trustedDevProvider.overrideWith((ref) => Stream.value(true)),
            effectiveLoteamentoObraIdProvider((
              construtoraId: 'c1',
              loteamentoId: 'l1',
            )).overrideWithValue(const AsyncValue.data('o1')),
            watchLotesProvider((
              construtoraId: 'c1',
              loteamentoId: 'l1',
              quadraId: 'q1',
            )).overrideWith((ref) => Stream.value(lotes)),
            obraVistoriasStreamProvider((
              construtoraId: 'c1',
              obraId: 'o1',
            )).overrideWith((ref) => Stream.error(Exception('erro'))),
          ],
          child: MaterialApp.router(
            theme: SigoTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LoteSummaryCard), findsNWidgets(2));
    },
  );

  testWidgets(
    'LoteDetailScreen exibe card Validação & Qualidade para módulo qualidade/validacao e abre fluxo hierárquico',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final lote = _makeLote(id: 'lo1', name: 'Lote 15');
      final vistorias = [
        _makeVistoria(
          id: 'v1',
          loteId: 'lo1',
          status: ValidacaoStatus.reprovado,
          templateTitulo: 'Inspeção Elétrica',
          disciplina: 'eletrica',
        ),
      ];

      final router = GoRouter(
        initialLocation:
            '/construtoras/c1/loteamentos/l1/quadras/q1/lotes/lo1/detalhes',
        routes: construtoraRoutes,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trustedDevProvider.overrideWith((ref) => Stream.value(false)),
            construtoraPermissionProvider('c1').overrideWith(
              (ref) => Stream.value({
                'isActive': true,
                'isAdmin': false,
                'modules': <String>[],
              }),
            ),
            watchLoteamentosProvider((construtoraId: 'c1')).overrideWith(
              (ref) => Stream.value([
                Loteamento(
                  id: 'l1',
                  construtoraId: 'c1',
                  obraId: 'o1',
                  name: 'Loteamento Alpha',
                  createdAt: DateTime(2026),
                  updatedAt: DateTime(2026),
                ),
              ]),
            ),
            effectiveLoteamentoObraIdProvider((
              construtoraId: 'c1',
              loteamentoId: 'l1',
            )).overrideWithValue(const AsyncValue.data('o1')),
            currentPermissionsProvider((
              construtoraId: 'c1',
              obraId: 'o1',
            )).overrideWith(
              (ref) => Stream.value(
                ObraMember(
                  userId: 'u1',
                  isActive: true,
                  isAdmin: false,
                  modules: const ['lotes', 'qualidade'],
                  joinedAt: DateTime(2026),
                ),
              ),
            ),
            watchLoteProvider('lo1').overrideWith((ref) => Stream.value(lote)),
            etapaRepositoryProvider.overrideWithValue(_FakeEtapaRepo()),
            loteVistoriasStreamProvider((
              construtoraId: 'c1',
              obraId: 'o1',
              loteId: 'lo1',
            )).overrideWith((ref) => Stream.value(vistorias)),
          ],
          child: MaterialApp.router(
            theme: SigoTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byKey(const Key('lote_detail_validacao_card')), findsOneWidget);
      expect(find.text('Validação & Qualidade'), findsWidgets);
      expect(find.text('Inspeção Elétrica'), findsOneWidget);

      final verVistoriasBtn = find.byKey(
        const Key('lote_detail_ver_vistorias_btn'),
      );
      await tester.ensureVisible(verVistoriasBtn);
      await tester.tap(verVistoriasBtn);
      await tester.pumpAndSettle();

      expect(find.byType(LoteValidacoesScreen), findsOneWidget);
      expect(
        router.state.uri.path,
        '/construtoras/c1/loteamentos/l1/quadras/q1/lotes/lo1/validacoes',
      );
    },
  );

  testWidgets(
    'LoteDetailScreen oculta card Validação & Qualidade sem permissão validacao',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final lote = _makeLote(id: 'lo1', name: 'Lote 15');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trustedDevProvider.overrideWith((ref) => Stream.value(false)),
            construtoraPermissionProvider('c1').overrideWith(
              (ref) => Stream.value({
                'isActive': true,
                'isAdmin': false,
                'modules': <String>[],
              }),
            ),
            effectiveLoteamentoObraIdProvider((
              construtoraId: 'c1',
              loteamentoId: 'l1',
            )).overrideWithValue(const AsyncValue.data('o1')),
            currentPermissionsProvider((
              construtoraId: 'c1',
              obraId: 'o1',
            )).overrideWith(
              (ref) => Stream.value(
                ObraMember(
                  userId: 'u1',
                  isActive: true,
                  isAdmin: false,
                  modules: const ['lotes'],
                  joinedAt: DateTime(2026),
                ),
              ),
            ),
            watchLoteProvider('lo1').overrideWith((ref) => Stream.value(lote)),
            etapaRepositoryProvider.overrideWithValue(_FakeEtapaRepo()),
          ],
          child: const MaterialApp(
            home: LoteDetailScreen(
              construtoraId: 'c1',
              loteamentoId: 'l1',
              quadraId: 'q1',
              loteId: 'lo1',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byKey(const Key('lote_detail_validacao_card')), findsNothing);
    },
  );

  testWidgets(
    'ObraDashboardScreen abre ObraValidacoesScreen com KPIs clicáveis, ordenação, filtros e botão Templates',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final router = GoRouter(
        initialLocation: '/construtoras/c1/obra/o1',
        routes: construtoraRoutes,
      );

      final lotes = [
        _makeLote(id: 'lo_aprov', name: 'Lote C - Aprovado'),
        _makeLote(id: 'lo_reprov', name: 'Lote A - Reprovado'),
        _makeLote(id: 'lo_reab', name: 'Lote B - Reaberto'),
        _makeLote(id: 'lo_sem', name: 'Lote D - Sem Vistoria'),
      ];

      final vistorias = [
        _makeVistoria(
          id: 'v1',
          loteId: 'lo_aprov',
          status: ValidacaoStatus.aprovado,
          disciplina: 'alvenaria',
        ),
        _makeVistoria(
          id: 'v2',
          loteId: 'lo_reprov',
          status: ValidacaoStatus.reprovado,
          disciplina: 'eletrica',
          templateTitulo: 'Elétrica Predial',
        ),
        _makeVistoria(
          id: 'v3',
          loteId: 'lo_reab',
          status: ValidacaoStatus.reaberto,
          disciplina: 'pintura',
          templateTitulo: 'Pintura Fachada',
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trustedDevProvider.overrideWith((ref) => Stream.value(false)),
            construtoraPermissionProvider('c1').overrideWith(
              (ref) => Stream.value({
                'isActive': true,
                'isAdmin': false,
                'modules': const ['qualidade'],
              }),
            ),
            currentPermissionsProvider((
              construtoraId: 'c1',
              obraId: 'o1',
            )).overrideWith(
              (ref) => Stream.value(
                ObraMember(
                  userId: 'u1',
                  isActive: true,
                  isAdmin: false,
                  modules: const ['qualidade'],
                  joinedAt: DateTime(2026),
                ),
              ),
            ),
            watchLoteamentosProvider((construtoraId: 'c1')).overrideWith(
              (ref) => Stream.value([
                Loteamento(
                  id: 'l1',
                  construtoraId: 'c1',
                  obraId: 'o1',
                  name: 'Loteamento 1',
                  createdAt: DateTime(2026),
                  updatedAt: DateTime(2026),
                ),
              ]),
            ),
            watchLotesPorLoteamentosProvider(
              LoteamentosLotesParams(
                construtoraId: 'c1',
                loteamentoIds: const ['l1'],
              ),
            ).overrideWith((ref) => Stream.value(lotes)),
            obraVistoriasStreamProvider((
              construtoraId: 'c1',
              obraId: 'o1',
            )).overrideWith((ref) => Stream.value(vistorias)),
            templatesListStreamProvider(
              'c1',
            ).overrideWith((ref) => Stream.value(const [])),
          ],
          child: MaterialApp.router(
            theme: SigoTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Sidebar mantém Templates de Validação na seção da construtora e exibe Validação & Qualidade na obra
      expect(find.text('Templates de Validação'), findsOneWidget);
      expect(find.text('Validação & Qualidade'), findsWidgets);

      // Clica no card do dashboard para abrir ObraValidacoesScreen
      await tester.tap(
        find.ancestor(
          of: find.text('Validação & Qualidade'),
          matching: find.byType(SigoModuleCard),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ObraValidacoesScreen), findsOneWidget);
      expect(router.state.uri.path, '/construtoras/c1/obra/o1/validacoes');

      // Verifica ordenação por criticidade: Reprovado acima de Reaberto, que está acima de Aprovado
      final yReprov = tester
          .getTopLeft(find.byKey(const Key('obra_validacoes_lote_lo_reprov')))
          .dy;
      final yReab = tester
          .getTopLeft(find.byKey(const Key('obra_validacoes_lote_lo_reab')))
          .dy;
      final yAprov = tester
          .getTopLeft(find.byKey(const Key('obra_validacoes_lote_lo_aprov')))
          .dy;
      expect(yReprov, lessThan(yReab));
      expect(yReab, lessThan(yAprov));

      // KPI clicável filtra apenas reprovados
      await tester.tap(find.byKey(const Key('kpi_qualidade_reprovado')));
      await tester.pumpAndSettle();

      expect(find.text('Lote A - Reprovado'), findsOneWidget);
      expect(find.text('Lote B - Reaberto'), findsNothing);
      expect(find.text('Lote C - Aprovado'), findsNothing);

      // Clicar novamente remove filtro
      await tester.tap(find.byKey(const Key('kpi_qualidade_reprovado')));
      await tester.pumpAndSettle();
      expect(find.text('Lote B - Reaberto'), findsOneWidget);

      // Filtro por busca
      await tester.enterText(
        find.byKey(const Key('obra_validacoes_busca_field')),
        'Pintura Fachada',
      );
      await tester.pumpAndSettle();
      expect(find.text('Lote B - Reaberto'), findsOneWidget);
      expect(find.text('Lote A - Reprovado'), findsNothing);

      // Limpar busca e testar botão secundário Templates
      await tester.enterText(
        find.byKey(const Key('obra_validacoes_busca_field')),
        '',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('obra_validacoes_templates_btn')));
      await tester.pumpAndSettle();
      expect(find.byType(TemplatesListScreen), findsOneWidget);
      expect(router.state.uri.path, '/construtoras/c1/validacao/templates');
    },
  );

  testWidgets(
    'Sem módulo validacao/qualidade: card oculto no dashboard, sidebar oculta item e AccessGuard bloqueia rota',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final router = GoRouter(
        initialLocation: '/construtoras/c1/obra/o1',
        routes: construtoraRoutes,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trustedDevProvider.overrideWith((ref) => Stream.value(false)),
            construtoraPermissionProvider('c1').overrideWith(
              (ref) => Stream.value({
                'isActive': true,
                'isAdmin': false,
                'modules': const ['diario'],
              }),
            ),
            currentPermissionsProvider((
              construtoraId: 'c1',
              obraId: 'o1',
            )).overrideWith(
              (ref) => Stream.value(
                ObraMember(
                  userId: 'u1',
                  isActive: true,
                  isAdmin: false,
                  modules: const ['diario'],
                  joinedAt: DateTime(2026),
                ),
              ),
            ),
          ],
          child: MaterialApp.router(
            theme: SigoTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(ObraDashboardScreen), findsOneWidget);
      expect(find.text('Validação & Qualidade'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(SigoSidebar),
          matching: find.text('Validação & Qualidade'),
        ),
        findsNothing,
      );

      router.go('/construtoras/c1/obra/o1/validacoes');
      await tester.pumpAndSettle();

      expect(find.byType(AccessDeniedScreen), findsOneWidget);
      expect(find.byType(ObraValidacoesScreen), findsNothing);
    },
  );

  testWidgets(
    'ObraValidacoesScreen filtra por disciplina, limpa filtros e abre LoteValidacoesScreen ao tocar no lote; oculta Templates para membro apenas da obra',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final router = GoRouter(
        initialLocation: '/construtoras/c1/obra/o1/validacoes',
        routes: construtoraRoutes,
      );

      final lotes = [
        _makeLote(id: 'lo_reprov', name: 'Lote A - Reprovado'),
        _makeLote(id: 'lo_aprov', name: 'Lote B - Aprovado'),
      ];
      final vistorias = [
        _makeVistoria(
          id: 'v1',
          loteId: 'lo_reprov',
          status: ValidacaoStatus.reprovado,
          disciplina: 'eletrica',
          templateTitulo: 'Elétrica Predial',
        ),
        _makeVistoria(
          id: 'v2',
          loteId: 'lo_aprov',
          status: ValidacaoStatus.aprovado,
          disciplina: 'alvenaria',
          templateTitulo: 'Alvenaria Estrutural',
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trustedDevProvider.overrideWith((ref) => Stream.value(false)),
            construtoraPermissionProvider('c1').overrideWith(
              (ref) => Stream.value({
                'isActive': true,
                'isAdmin': false,
                'modules': <String>[],
              }),
            ),
            currentPermissionsProvider((
              construtoraId: 'c1',
              obraId: 'o1',
            )).overrideWith(
              (ref) => Stream.value(
                ObraMember(
                  userId: 'u1',
                  isActive: true,
                  isAdmin: false,
                  modules: const ['validacao'],
                  joinedAt: DateTime(2026),
                ),
              ),
            ),
            watchLoteamentosProvider((construtoraId: 'c1')).overrideWith(
              (ref) => Stream.value([
                Loteamento(
                  id: 'l1',
                  construtoraId: 'c1',
                  obraId: 'o1',
                  name: 'Loteamento 1',
                  createdAt: DateTime(2026),
                  updatedAt: DateTime(2026),
                ),
              ]),
            ),
            effectiveLoteamentoObraIdProvider((
              construtoraId: 'c1',
              loteamentoId: 'l1',
            )).overrideWithValue(const AsyncValue.data('o1')),
            watchLotesPorLoteamentosProvider(
              LoteamentosLotesParams(
                construtoraId: 'c1',
                loteamentoIds: const ['l1'],
              ),
            ).overrideWith((ref) => Stream.value(lotes)),
            obraVistoriasStreamProvider((
              construtoraId: 'c1',
              obraId: 'o1',
            )).overrideWith((ref) => Stream.value(vistorias)),
            watchLoteProvider('lo_reprov').overrideWith(
              (ref) => Stream.value(lotes.first),
            ),
            loteVistoriasStreamProvider((
              construtoraId: 'c1',
              obraId: 'o1',
              loteId: 'lo_reprov',
            )).overrideWith((ref) => Stream.value([vistorias.first])),
          ],
          child: MaterialApp.router(
            theme: SigoTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Membro apenas da obra sem permissão central validacao não vê botão Templates
      expect(
        find.byKey(const Key('obra_validacoes_templates_btn')),
        findsNothing,
      );

      // Filtra por disciplina via dropdown
      await tester.tap(find.byKey(const Key('obra_validacoes_disciplina_filter')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Instalações Elétricas').last);
      await tester.pumpAndSettle();

      expect(find.text('Lote A - Reprovado'), findsOneWidget);
      expect(find.text('Lote B - Aprovado'), findsNothing);

      // Busca sem resultados e aciona Limpar filtros (zera busca e disciplina)
      await tester.enterText(
        find.byKey(const Key('obra_validacoes_busca_field')),
        'inexistente',
      );
      await tester.pumpAndSettle();
      expect(find.text('Limpar filtros'), findsOneWidget);

      await tester.tap(find.text('Limpar filtros'));
      await tester.pumpAndSettle();

      expect(find.text('Lote A - Reprovado'), findsOneWidget);
      expect(find.text('Lote B - Aprovado'), findsOneWidget);
      final buscaField = tester.widget<TextField>(
        find.byKey(const Key('obra_validacoes_busca_field')),
      );
      expect(buscaField.controller?.text, isEmpty);
      expect(find.text('Todas as Disciplinas'), findsOneWidget);

      // Tocar no card do lote abre LoteValidacoesScreen na rota hierárquica
      await tester.tap(
        find.byKey(const Key('obra_validacoes_lote_lo_reprov')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LoteValidacoesScreen), findsOneWidget);
      expect(
        router.state.uri.path,
        '/construtoras/c1/loteamentos/l1/quadras/q1/lotes/lo_reprov/validacoes',
      );
    },
  );

  testWidgets(
    'LoteDetailScreen abre vistoria existente via loteNestedEditarValidacaoFor e retorna para loteNestedValidacoesFor',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final lote = _makeLote(id: 'lo1', name: 'Lote 20');
      final vistoria = _makeVistoria(
        id: 'val_99',
        loteId: 'lo1',
        status: ValidacaoStatus.reprovado,
        templateTitulo: 'Impermeabilização',
        disciplina: 'cobertura',
      );

      final router = GoRouter(
        initialLocation:
            '/construtoras/c1/loteamentos/l1/quadras/q1/lotes/lo1/detalhes',
        routes: construtoraRoutes,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trustedDevProvider.overrideWith((ref) => Stream.value(true)),
            watchLoteamentosProvider((construtoraId: 'c1')).overrideWith(
              (ref) => Stream.value([
                Loteamento(
                  id: 'l1',
                  construtoraId: 'c1',
                  obraId: 'o1',
                  name: 'Loteamento Alpha',
                  createdAt: DateTime(2026),
                  updatedAt: DateTime(2026),
                ),
              ]),
            ),
            effectiveLoteamentoObraIdProvider((
              construtoraId: 'c1',
              loteamentoId: 'l1',
            )).overrideWithValue(const AsyncValue.data('o1')),
            watchLoteProvider('lo1').overrideWith((ref) => Stream.value(lote)),
            etapaRepositoryProvider.overrideWithValue(_FakeEtapaRepo()),
            validacaoRepositoryProvider.overrideWithValue(
              _FakeValidacaoRepo(vistoria),
            ),
          ],
          child: MaterialApp.router(
            theme: SigoTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      );

      await tester.pumpAndSettle();

      final vistoriaItem = find.text('Impermeabilização');
      expect(vistoriaItem, findsOneWidget);
      await tester.ensureVisible(vistoriaItem);
      await tester.tap(vistoriaItem);
      await tester.pumpAndSettle();

      expect(find.byType(ValidacaoFormScreen), findsOneWidget);
      expect(
        router.state.uri.path,
        '/construtoras/c1/loteamentos/l1/quadras/q1/lotes/lo1/validacoes/val_99',
      );

      await tester.tap(find.byKey(const Key('validacao_form_voltar_btn')));
      await tester.pumpAndSettle();

      expect(find.byType(LoteValidacoesScreen), findsOneWidget);
      expect(
        router.state.uri.path,
        '/construtoras/c1/loteamentos/l1/quadras/q1/lotes/lo1/validacoes',
      );
    },
  );

  testWidgets(
    'LotesListScreen não assina obraVistoriasStreamProvider quando usuário não possui acesso a validacao',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      var vistoriasStreamInvocado = false;
      final lotes = [_makeLote(id: 'lo1', name: 'Lote 01')];

      final router = GoRouter(
        initialLocation: '/construtoras/c1/loteamentos/l1/quadras/q1/lotes',
        routes: [
          GoRoute(
            path: '/construtoras/c1/loteamentos/l1/quadras/q1/lotes',
            builder: (context, state) => const LotesListScreen(
              construtoraId: 'c1',
              loteamentoId: 'l1',
              quadraId: 'q1',
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trustedDevProvider.overrideWith((ref) => Stream.value(false)),
            construtoraPermissionProvider('c1').overrideWith(
              (ref) => Stream.value({
                'isActive': true,
                'isAdmin': false,
                'modules': const ['lotes'],
              }),
            ),
            effectiveLoteamentoObraIdProvider((
              construtoraId: 'c1',
              loteamentoId: 'l1',
            )).overrideWithValue(const AsyncValue.data('o1')),
            currentPermissionsProvider((
              construtoraId: 'c1',
              obraId: 'o1',
            )).overrideWith(
              (ref) => Stream.value(
                ObraMember(
                  userId: 'u1',
                  isActive: true,
                  isAdmin: false,
                  modules: const ['lotes'],
                  joinedAt: DateTime(2026),
                ),
              ),
            ),
            watchLotesProvider((
              construtoraId: 'c1',
              loteamentoId: 'l1',
              quadraId: 'q1',
            )).overrideWith((ref) => Stream.value(lotes)),
            obraVistoriasStreamProvider((
              construtoraId: 'c1',
              obraId: 'o1',
            )).overrideWith((ref) {
              vistoriasStreamInvocado = true;
              return Stream.value(const <ValidacaoVistoria>[]);
            }),
          ],
          child: MaterialApp.router(
            theme: SigoTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(LoteSummaryCard), findsOneWidget);
      expect(vistoriasStreamInvocado, isFalse);
    },
  );
}
