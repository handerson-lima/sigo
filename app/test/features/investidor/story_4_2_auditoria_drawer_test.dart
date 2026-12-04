import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/src/features/authentication/data/auth_repository.dart';
import 'package:app/src/features/investidor/application/investidor_providers.dart';
import 'package:app/src/features/investidor/data/investidor_repository.dart';
import 'package:app/src/features/investidor/domain/investidor_models.dart';
import 'package:app/src/features/investidor/presentation/widgets/auditoria_doc_drawer.dart';

class _FakeUser extends Fake implements User {
  @override
  final String uid;

  _FakeUser(this.uid);
}

class _DelayedRevisarRepository extends InvestidorRepository {
  final Completer<void> completer;

  _DelayedRevisarRepository(super.firestore, this.completer);

  @override
  Future<void> revisarDocumento(
    String documentoId,
    StatusDoc novoStatus,
    String reviewerUid, {
    String? motivoRejeicao,
  }) async {
    await completer.future;
    return super.revisarDocumento(
      documentoId,
      novoStatus,
      reviewerUid,
      motivoRejeicao: motivoRejeicao,
    );
  }
}

void main() {
  const construtoraId = 'construtora-1';
  const adminUid = 'admin-auditor-01';

  Future<void> seedBaseData(
    FakeFirebaseFirestore firestore, {
    bool incluirSegundoDoc = true,
  }) async {
    final now = DateTime(2026, 4, 10, 14, 30);

    await firestore.collection('investidores').doc('inv-1').set({
      'uid': 'inv-1',
      'nome': 'Maria Silva',
      'email': 'maria@exemplo.com',
      'cpf': '111.222.333-44',
      'telefone': '11999990001',
      'status_aprovacao': StatusAprovacao.pendente.wireValue,
      'docs_pendentes_count': 1,
      'construtora_id': construtoraId,
      'lotes_vinculados': const <String>[],
      'created_at': Timestamp.fromDate(now),
      'updated_at': Timestamp.fromDate(now),
    });

    await firestore.collection('investidores').doc('inv-2').set({
      'uid': 'inv-2',
      'nome': 'João Souza',
      'email': 'joao@exemplo.com',
      'cpf': '555.666.777-88',
      'telefone': '11999990002',
      'status_aprovacao': StatusAprovacao.aprovado.wireValue,
      'docs_pendentes_count': 1,
      'construtora_id': construtoraId,
      'lotes_vinculados': const <String>[],
      'created_at': Timestamp.fromDate(now.subtract(const Duration(days: 1))),
      'updated_at': Timestamp.fromDate(now.subtract(const Duration(days: 1))),
    });

    await firestore.collection('documentos_investidor').doc('doc-1').set({
      'id': 'doc-1',
      'construtora_id': construtoraId,
      'investidor_id': 'inv-1',
      'tipo': TipoDoc.cnh.wireValue,
      'nome_arquivo': 'cnh_maria.jpg',
      'storage_path': 'investidores/inv-1/documentos/cnh_maria.jpg',
      'status': StatusDoc.emAnalise.wireValue,
      'uploaded_at': Timestamp.fromDate(DateTime(2026, 4, 10, 14, 30)),
    });

    if (incluirSegundoDoc) {
      await firestore.collection('documentos_investidor').doc('doc-2').set({
        'id': 'doc-2',
        'construtora_id': construtoraId,
        'investidor_id': 'inv-2',
        'tipo': TipoDoc.contratoAssinado.wireValue,
        'nome_arquivo': 'contrato_joao.pdf',
        'storage_path': 'investidores/inv-2/documentos/contrato_joao.pdf',
        'status': StatusDoc.emAnalise.wireValue,
        'uploaded_at': Timestamp.fromDate(DateTime(2026, 4, 9, 9, 15)),
      });
    }

    await firestore.collection('documentos_investidor').doc('doc-3').set({
      'id': 'doc-3',
      'construtora_id': construtoraId,
      'investidor_id': 'inv-1',
      'tipo': TipoDoc.cpf.wireValue,
      'nome_arquivo': 'cpf_aprovado.png',
      'storage_path': 'investidores/inv-1/documentos/cpf_aprovado.png',
      'status': StatusDoc.aprovado.wireValue,
      'uploaded_at': Timestamp.fromDate(DateTime(2026, 4, 8, 10, 0)),
      'reviewed_by': 'outro-admin',
    });
  }

  Widget buildHarness({
    required FakeFirebaseFirestore firestore,
    required Widget child,
    InvestidorRepository? repositoryOverride,
    bool unauthenticated = false,
  }) {
    final repository = repositoryOverride ?? InvestidorRepository(firestore);
    return ProviderScope(
      overrides: [
        investidorRepositoryProvider.overrideWithValue(repository),
        authStateChangesProvider.overrideWith(
          (ref) => Stream<User?>.value(
            unauthenticated ? null : _FakeUser(adminUid),
          ),
        ),
      ],
      child: MaterialApp(home: Scaffold(body: child)),
    );
  }

  void configureViewport(
    WidgetTester tester, [
    Size size = const Size(1280, 800),
  ]) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  group('AuditoriaDocDrawer', () {
    testWidgets(
      'exibe fila de documentos em_analise, metadados do investidor e permite alternar documentos',
      (tester) async {
        configureViewport(tester);
        final firestore = FakeFirebaseFirestore();
        await seedBaseData(firestore);
        String? openedUrl;
        String? copiedClipboardText;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copiedClipboardText =
                (call.arguments as Map<Object?, Object?>)['text'] as String?;
          }
          return null;
        });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        await tester.pumpWidget(
          buildHarness(
            firestore: firestore,
            child: AuditoriaDocDrawer(
              construtoraId: construtoraId,
              resolveUrlOverride: (path) async => 'https://cdn.teste/$path',
              onOpenUrl: (url) async {
                openedUrl = url;
              },
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Exibe apenas os 2 documentos em_analise (doc-3 aprovado fica fora).
        expect(find.text('Fila de análise (1/2)'), findsOneWidget);
        expect(find.text('cnh_maria.jpg'), findsOneWidget);
        expect(find.text('CNH'), findsWidgets);
        expect(find.text('10/04/2026 14:30'), findsOneWidget);
        expect(find.text('Maria Silva'), findsOneWidget);
        expect(find.text('CPF: 111.222.333-44'), findsOneWidget);
        expect(find.text('cpf_aprovado.png'), findsNothing);
        expect(find.byType(Image), findsOneWidget);

        // Alterna para o segundo documento da fila (PDF).
        await tester.tap(find.byTooltip('Próximo documento'));
        await tester.pumpAndSettle();

        expect(find.text('Fila de análise (2/2)'), findsOneWidget);
        expect(find.text('contrato_joao.pdf'), findsWidgets);
        expect(find.text('Contrato Assinado'), findsWidgets);
        expect(find.text('09/04/2026 09:15'), findsOneWidget);
        expect(find.text('João Souza'), findsOneWidget);
        expect(find.text('CPF: 555.666.777-88'), findsOneWidget);
        expect(find.text('Documento PDF'), findsOneWidget);
        expect(find.text('Copiar link'), findsOneWidget);

        await tester.ensureVisible(find.text('Copiar link'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Copiar link'));
        await tester.pump();
        await tester.pumpAndSettle();
        expect(
          copiedClipboardText,
          'https://cdn.teste/investidores/inv-2/documentos/contrato_joao.pdf',
        );
        expect(
          find.text('Link copiado para a área de transferência.'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('Abrir PDF'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Abrir PDF'));
        await tester.pumpAndSettle();
        expect(
          openedUrl,
          'https://cdn.teste/investidores/inv-2/documentos/contrato_joao.pdf',
        );
      },
    );

    testWidgets(
      'aprova documento atualizando status e reviewed_by no Firestore e avança para o próximo',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        await seedBaseData(firestore);

        await tester.pumpWidget(
          buildHarness(
            firestore: firestore,
            child: AuditoriaDocDrawer(
              construtoraId: construtoraId,
              resolveUrlOverride: (path) async => 'https://cdn.teste/$path',
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('cnh_maria.jpg'), findsOneWidget);

        await tester.tap(find.text('Aprovar'));
        await tester.pumpAndSettle();

        final doc1 = await firestore
            .collection('documentos_investidor')
            .doc('doc-1')
            .get();
        expect(doc1.data()?['status'], StatusDoc.aprovado.wireValue);
        expect(doc1.data()?['reviewed_by'], adminUid);
        expect(doc1.data()?['motivo_rejeicao'], isNull);

        expect(find.text('Documento aprovado com sucesso.'), findsOneWidget);
        expect(find.text('contrato_joao.pdf'), findsWidgets);
        expect(find.text('Fila de análise (1/1)'), findsOneWidget);
      },
    );

    testWidgets(
      'bloqueia rejeição quando o campo de motivo está vazio e não altera o Firestore',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        await seedBaseData(firestore);

        await tester.pumpWidget(
          buildHarness(
            firestore: firestore,
            child: AuditoriaDocDrawer(
              construtoraId: construtoraId,
              resolveUrlOverride: (path) async => 'https://cdn.teste/$path',
            ),
          ),
        );

        await tester.pumpAndSettle();

        await tester.tap(find.text('Rejeitar'));
        await tester.pumpAndSettle();

        expect(find.text('Informe o motivo da rejeição.'), findsWidgets);

        final doc1 = await firestore
            .collection('documentos_investidor')
            .doc('doc-1')
            .get();
        expect(doc1.data()?['status'], StatusDoc.emAnalise.wireValue);
        expect(doc1.data()?['reviewed_by'], isNull);
        expect(doc1.data()?['motivo_rejeicao'], isNull);
      },
    );

    testWidgets(
      'rejeita documento com motivo persistindo status, motivo_rejeicao e reviewed_by no Firestore',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        await seedBaseData(firestore);

        await tester.pumpWidget(
          buildHarness(
            firestore: firestore,
            child: AuditoriaDocDrawer(
              construtoraId: construtoraId,
              resolveUrlOverride: (path) async => 'https://cdn.teste/$path',
            ),
          ),
        );

        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextField),
          '  Documento ilegível, envie nova foto nítida.  ',
        );
        await tester.tap(find.text('Rejeitar'));
        await tester.pumpAndSettle();

        final doc1 = await firestore
            .collection('documentos_investidor')
            .doc('doc-1')
            .get();
        expect(doc1.data()?['status'], StatusDoc.rejeitado.wireValue);
        expect(
          doc1.data()?['motivo_rejeicao'],
          'Documento ilegível, envie nova foto nítida.',
        );
        expect(doc1.data()?['reviewed_by'], adminUid);

        expect(find.text('Documento rejeitado com sucesso.'), findsOneWidget);
        expect(find.text('contrato_joao.pdf'), findsWidgets);
      },
    );

    testWidgets(
      'AuditoriaDocDrawer.show abre com documentoInicial selecionado e fecha quando a fila esvazia',
      (tester) async {
        configureViewport(tester);
        final firestore = FakeFirebaseFirestore();
        await seedBaseData(firestore, incluirSegundoDoc: false);

        final docInicial = DocumentoInvestidor(
          id: 'doc-1',
          construtoraId: construtoraId,
          investidorId: 'inv-1',
          tipo: TipoDoc.cnh,
          nomeArquivo: 'cnh_maria.jpg',
          storagePath: 'investidores/inv-1/documentos/cnh_maria.jpg',
          status: StatusDoc.emAnalise,
          uploadedAt: DateTime(2026, 4, 10, 14, 30),
        );

        await tester.pumpWidget(
          buildHarness(
            firestore: firestore,
            child: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () {
                    AuditoriaDocDrawer.show(
                      context,
                      construtoraId: construtoraId,
                      documentoInicial: docInicial,
                      resolveUrlOverride: (path) async =>
                          'https://cdn.teste/$path',
                    );
                  },
                  child: const Text('Abrir Auditoria'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir Auditoria'));
        await tester.pumpAndSettle();

        expect(find.byType(AuditoriaDocDrawer), findsOneWidget);
        expect(find.text('cnh_maria.jpg'), findsOneWidget);

        await tester.tap(find.text('Aprovar'));
        await tester.pumpAndSettle();

        expect(find.byType(AuditoriaDocDrawer), findsNothing);
      },
    );

    testWidgets(
      'abre em modo responsivo mobile (< 720px) como bottom sheet sem overflow',
      (tester) async {
        configureViewport(tester, const Size(400, 800));
        final firestore = FakeFirebaseFirestore();
        await seedBaseData(firestore);

        await tester.pumpWidget(
          buildHarness(
            firestore: firestore,
            child: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () {
                    AuditoriaDocDrawer.show(
                      context,
                      construtoraId: construtoraId,
                      resolveUrlOverride: (path) async =>
                          'https://cdn.teste/$path',
                    );
                  },
                  child: const Text('Abrir Mobile'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir Mobile'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.byType(AuditoriaDocDrawer), findsOneWidget);
        expect(find.text('cnh_maria.jpg'), findsOneWidget);
      },
    );

    testWidgets(
      'exibe erro ao carregar URL e permite tentar novamente com sucesso',
      (tester) async {
        configureViewport(tester);
        final firestore = FakeFirebaseFirestore();
        await seedBaseData(firestore);
        var attempts = 0;

        await tester.pumpWidget(
          buildHarness(
            firestore: firestore,
            child: AuditoriaDocDrawer(
              construtoraId: construtoraId,
              resolveUrlOverride: (path) async {
                attempts++;
                if (attempts == 1) {
                  throw StateError('Falha temporária');
                }
                return 'https://cdn.teste/$path';
              },
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(
          find.text('Não foi possível carregar o arquivo para visualização.'),
          findsOneWidget,
        );
        expect(find.text('Tentar novamente'), findsOneWidget);

        await tester.tap(find.text('Tentar novamente'));
        await tester.pumpAndSettle();

        expect(attempts, 2);
        expect(find.byType(Image), findsOneWidget);
        expect(find.text('Tentar novamente'), findsNothing);
      },
    );

    testWidgets(
      'desabilita navegação de fila (<, > e ChoiceChips) durante o envio da revisão',
      (tester) async {
        configureViewport(tester);
        final firestore = FakeFirebaseFirestore();
        await seedBaseData(firestore);
        final completer = Completer<void>();
        final delayedRepo = _DelayedRevisarRepository(firestore, completer);

        await tester.pumpWidget(
          buildHarness(
            firestore: firestore,
            repositoryOverride: delayedRepo,
            child: AuditoriaDocDrawer(
              construtoraId: construtoraId,
              resolveUrlOverride: (path) async => 'https://cdn.teste/$path',
            ),
          ),
        );

        await tester.pumpAndSettle();

        await tester.tap(find.text('Aprovar'));
        await tester.pump();

        final prevBtn = tester.widget<IconButton>(
          find.ancestor(
            of: find.byIcon(Icons.chevron_left),
            matching: find.byType(IconButton),
          ),
        );
        final nextBtn = tester.widget<IconButton>(
          find.ancestor(
            of: find.byIcon(Icons.chevron_right),
            matching: find.byType(IconButton),
          ),
        );
        expect(prevBtn.onPressed, isNull);
        expect(nextBtn.onPressed, isNull);

        final chips = tester.widgetList<ChoiceChip>(find.byType(ChoiceChip));
        for (final chip in chips) {
          expect(chip.onSelected, isNull);
        }

        completer.complete();
        await tester.pumpAndSettle();

        expect(find.text('Documento aprovado com sucesso.'), findsOneWidget);
        expect(find.text('Fila de análise (1/1)'), findsOneWidget);
      },
    );

    testWidgets(
      'botão Abrir PDF fica sempre visível mesmo sem onOpenUrl e copia URL no fallback não-Web',
      (tester) async {
        configureViewport(tester);
        final firestore = FakeFirebaseFirestore();
        await seedBaseData(firestore);
        String? copiedClipboardText;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copiedClipboardText =
                (call.arguments as Map<Object?, Object?>)['text'] as String?;
          }
          return null;
        });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        await tester.pumpWidget(
          buildHarness(
            firestore: firestore,
            child: AuditoriaDocDrawer(
              construtoraId: construtoraId,
              resolveUrlOverride: (path) async => 'https://cdn.teste/$path',
            ),
          ),
        );

        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Próximo documento'));
        await tester.pumpAndSettle();

        expect(find.text('Abrir PDF'), findsOneWidget);
        await tester.ensureVisible(find.text('Abrir PDF'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Abrir PDF'));
        await tester.pumpAndSettle();

        expect(
          copiedClipboardText,
          'https://cdn.teste/investidores/inv-2/documentos/contrato_joao.pdf',
        );
        expect(
          find.textContaining('Link copiado para a área de transferência.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'bloqueia aprovação e rejeição com SnackBar quando authStateChangesProvider está sem usuário',
      (tester) async {
        configureViewport(tester);
        final firestore = FakeFirebaseFirestore();
        await seedBaseData(firestore);

        await tester.pumpWidget(
          buildHarness(
            firestore: firestore,
            unauthenticated: true,
            child: AuditoriaDocDrawer(
              construtoraId: construtoraId,
              resolveUrlOverride: (path) async => 'https://cdn.teste/$path',
            ),
          ),
        );

        await tester.pumpAndSettle();

        await tester.tap(find.text('Aprovar'));
        await tester.pumpAndSettle();

        expect(
          find.text('Sessão expirada. Faça login novamente.'),
          findsOneWidget,
        );

        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextField),
          'Motivo válido para teste',
        );
        await tester.ensureVisible(find.text('Rejeitar'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Rejeitar'));
        await tester.pumpAndSettle();

        expect(
          find.text('Sessão expirada. Faça login novamente.'),
          findsOneWidget,
        );

        final doc1 = await firestore
            .collection('documentos_investidor')
            .doc('doc-1')
            .get();
        expect(doc1.data()?['status'], StatusDoc.emAnalise.wireValue);
        expect(doc1.data()?['reviewed_by'], isNull);
      },
    );
  });
}
