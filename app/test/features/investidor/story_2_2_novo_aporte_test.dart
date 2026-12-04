import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import 'package:app/src/features/investidor/application/investidor_providers.dart';
import 'package:app/src/features/investidor/data/investidor_repository.dart';
import 'package:app/src/features/investidor/domain/investidor_models.dart';
import 'package:app/src/features/investidor/presentation/utils/decimal_parser.dart';
import 'package:app/src/features/investidor/presentation/widgets/novo_aporte_dialog.dart';
import 'package:app/src/features/lotes/domain/lote.dart';

class _FakeUploadInvestidorRepository extends InvestidorRepository {
  _FakeUploadInvestidorRepository(super.firestore);

  String? lastUploadedPath;
  Uint8List? lastUploadedBytes;
  String? lastContentType;
  final List<String> deletedPaths = [];

  @override
  Future<String> uploadArquivoInvestidor({
    required String investidorId,
    required String subfolder,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
  }) async {
    InvestidorRepository.validarArquivoUpload(
      sizeBytes: bytes.lengthInBytes,
      contentType: contentType,
    );
    final path = InvestidorRepository.gerarStoragePath(
      investidorId: investidorId,
      subfolder: subfolder,
      fileName: fileName,
    );
    lastUploadedPath = path;
    lastUploadedBytes = bytes;
    lastContentType = contentType;
    return path;
  }

  @override
  Future<void> deleteArquivoInvestidor(String storagePath) async {
    deletedPaths.add(storagePath);
  }
}

class _FailingCriarAporteRepository extends _FakeUploadInvestidorRepository {
  _FailingCriarAporteRepository(super.firestore);

  @override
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
    throw StateError('Falha simulada ao gravar aporte');
  }
}

InvestidorProfile _buildInvestidor({
  String uid = 'inv-1',
  String nome = 'Carlos Investidor',
  StatusAprovacao status = StatusAprovacao.pendente,
  String construtoraId = 'construtora-1',
}) {
  final now = DateTime(2026, 1, 10);
  return InvestidorProfile(
    uid: uid,
    nome: nome,
    email: '$uid@exemplo.com',
    cpf: '12345678901',
    telefone: '11999999999',
    statusAprovacao: status,
    construtoraId: construtoraId,
    createdAt: now,
    updatedAt: now,
  );
}

Lote _buildLote({
  String id = 'lote-1',
  String name = 'Lote 01 - Quadra A',
  String loteamentoId = 'residencial-aurora',
  String construtoraId = 'construtora-1',
}) {
  final now = DateTime(2026, 1, 10);
  return Lote(
    id: id,
    construtoraId: construtoraId,
    loteamentoId: loteamentoId,
    quadraId: 'quadra-a',
    name: name,
    createdAt: now,
    updatedAt: now,
  );
}

Future<void> _seedInvestidor(
  FakeFirebaseFirestore firestore,
  InvestidorProfile profile,
) async {
  await firestore.collection('investidores').doc(profile.uid).set(
        profile.toMap(),
      );
}

Widget _buildTestHost({
  required InvestidorRepository repository,
  required String construtoraId,
  InvestidorProfile? investidorInicial,
  List<Lote>? lotesOverride,
  PickContratoPdfCallback? onPickContratoPdf,
  FirebaseFirestore? firestore,
}) {
  return ProviderScope(
    overrides: [
      investidorRepositoryProvider.overrideWithValue(repository),
    ],
    child: MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              onPressed: () {
                NovoAporteDialog.show(
                  context,
                  construtoraId: construtoraId,
                  investidorInicial: investidorInicial,
                  lotesOverride: lotesOverride,
                  onPickContratoPdf: onPickContratoPdf,
                  firestore: firestore,
                );
              },
              child: const Text('Abrir Dialog'),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  const construtoraId = 'construtora-1';
  final currencyFormat = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
  );
  final dateFormat = DateFormat('dd/MM/yyyy');

  group('STORY-2.2 NovoAporteDialog', () {
    testWidgets(
      'atualiza cálculo automático em tempo real (lucro, total e vencimento)',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final repo = _FakeUploadInvestidorRepository(firestore);
        final investidor = _buildInvestidor(status: StatusAprovacao.aprovado);
        await _seedInvestidor(firestore, investidor);
        final lote = _buildLote();

        await tester.pumpWidget(
          _buildTestHost(
            repository: repo,
            construtoraId: construtoraId,
            investidorInicial: investidor,
            lotesOverride: [lote],
          ),
        );

        await tester.tap(find.text('Abrir Dialog'));
        await tester.pumpAndSettle();

        final calculoCard = find.byKey(
          const ValueKey('novo_aporte_calculo_card'),
        );
        expect(calculoCard, findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey('novo_aporte_valor_field')),
          '100000',
        );
        await tester.enterText(
          find.byKey(const ValueKey('novo_aporte_taxa_field')),
          '18,5',
        );
        await tester.enterText(
          find.byKey(const ValueKey('novo_aporte_prazo_field')),
          '12',
        );
        await tester.pump();

        final now = DateTime.now();
        final hoje = DateTime(now.year, now.month, now.day);
        final vencimento12m = Aporte.calcularDataVencimento(hoje, 12);

        expect(
          find.descendant(
            of: calculoCard,
            matching: find.text(currencyFormat.format(18500.0)),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: calculoCard,
            matching: find.text(currencyFormat.format(118500.0)),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: calculoCard,
            matching: find.text(dateFormat.format(vencimento12m)),
          ),
          findsOneWidget,
        );

        // Alteração reativa ao modificar valor e prazo
        await tester.enterText(
          find.byKey(const ValueKey('novo_aporte_valor_field')),
          '200000',
        );
        await tester.enterText(
          find.byKey(const ValueKey('novo_aporte_prazo_field')),
          '24',
        );
        await tester.pump();

        final vencimento24m = Aporte.calcularDataVencimento(hoje, 24);
        expect(
          find.descendant(
            of: calculoCard,
            matching: find.text(currencyFormat.format(37000.0)),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: calculoCard,
            matching: find.text(currencyFormat.format(237000.0)),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: calculoCard,
            matching: find.text(dateFormat.format(vencimento24m)),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'aprova investidor pendente quando marcado e cria aporte com vínculo atômico em lotes_vinculados',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final repo = _FakeUploadInvestidorRepository(firestore);
        final investidorPendente = _buildInvestidor(
          uid: 'inv-pendente',
          nome: 'Maria Pendente',
          status: StatusAprovacao.pendente,
        );
        await _seedInvestidor(firestore, investidorPendente);
        final lote = _buildLote(
          id: 'lote-42',
          name: 'Lote 42',
          loteamentoId: 'emp-solar',
        );

        await tester.pumpWidget(
          _buildTestHost(
            repository: repo,
            construtoraId: construtoraId,
            investidorInicial: investidorPendente,
            lotesOverride: [lote],
          ),
        );

        await tester.tap(find.text('Abrir Dialog'));
        await tester.pumpAndSettle();

        final checkboxFinder = find.byKey(
          const ValueKey('novo_aporte_aprovar_checkbox'),
        );
        expect(checkboxFinder, findsOneWidget);
        expect(
          tester.widget<CheckboxListTile>(checkboxFinder).value,
          isTrue,
        );

        await tester.enterText(
          find.byKey(const ValueKey('novo_aporte_valor_field')),
          '50000',
        );
        await tester.enterText(
          find.byKey(const ValueKey('novo_aporte_taxa_field')),
          '12',
        );
        await tester.enterText(
          find.byKey(const ValueKey('novo_aporte_prazo_field')),
          '6',
        );
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey('novo_aporte_confirmar_button')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(NovoAporteDialog), findsNothing);
        expect(find.text('Aporte registrado com sucesso.'), findsOneWidget);

        final invDoc = await firestore
            .collection('investidores')
            .doc('inv-pendente')
            .get();
        expect(invDoc.data()?['status_aprovacao'], 'aprovado');
        expect(invDoc.data()?['lotes_vinculados'], contains('lote-42'));

        final aportesSnap = await firestore.collection('aportes').get();
        expect(aportesSnap.docs, hasLength(1));
        final aporte = Aporte.fromFirestore(aportesSnap.docs.first);
        expect(aporte.investidorId, 'inv-pendente');
        expect(aporte.investidorNome, 'Maria Pendente');
        expect(aporte.loteId, 'lote-42');
        expect(aporte.loteIdentificacao, 'Lote 42');
        expect(aporte.empreendimentoId, 'emp-solar');
        expect(aporte.valorAportado, 50000.0);
        expect(aporte.taxaRetornoPercentual, 12.0);
        expect(aporte.lucroEstimado, 6000.0);
        expect(aporte.valorTotalReceber, 56000.0);
        expect(aporte.prazoMeses, 6);
        expect(aporte.contratoStoragePath, isNull);
      },
    );

    testWidgets(
      'mantém investidor pendente se checkbox de aprovação for desmarcado',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final repo = _FakeUploadInvestidorRepository(firestore);
        final investidorPendente = _buildInvestidor(
          uid: 'inv-pendente-2',
          nome: 'João Pendente',
          status: StatusAprovacao.pendente,
        );
        await _seedInvestidor(firestore, investidorPendente);
        final lote = _buildLote(id: 'lote-77', name: 'Lote 77');

        await tester.pumpWidget(
          _buildTestHost(
            repository: repo,
            construtoraId: construtoraId,
            investidorInicial: investidorPendente,
            lotesOverride: [lote],
          ),
        );

        await tester.tap(find.text('Abrir Dialog'));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey('novo_aporte_aprovar_checkbox')),
        );
        await tester.pump();

        await tester.enterText(
          find.byKey(const ValueKey('novo_aporte_valor_field')),
          '30000',
        );
        await tester.enterText(
          find.byKey(const ValueKey('novo_aporte_taxa_field')),
          '10',
        );
        await tester.enterText(
          find.byKey(const ValueKey('novo_aporte_prazo_field')),
          '6',
        );
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey('novo_aporte_confirmar_button')),
        );
        await tester.pumpAndSettle();

        final invDoc = await firestore
            .collection('investidores')
            .doc('inv-pendente-2')
            .get();
        expect(invDoc.data()?['status_aprovacao'], 'pendente');
        expect(invDoc.data()?['lotes_vinculados'], contains('lote-77'));
      },
    );

    testWidgets(
      'anexa PDF via onPickContratoPdf, valida 10MB e salva contrato_storage_path no aporte',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final repo = _FakeUploadInvestidorRepository(firestore);
        final investidor = _buildInvestidor(
          uid: 'inv-pdf',
          nome: 'Ana Contrato',
          status: StatusAprovacao.aprovado,
        );
        await _seedInvestidor(firestore, investidor);
        final lote = _buildLote(id: 'lote-pdf', name: 'Lote 09');
        final pdfBytes = Uint8List.fromList([0x25, 0x50, 0x44, 0x46]);

        await tester.pumpWidget(
          _buildTestHost(
            repository: repo,
            construtoraId: construtoraId,
            investidorInicial: investidor,
            lotesOverride: [lote],
            onPickContratoPdf: () async => (
              name: 'contrato_lote_09.pdf',
              bytes: pdfBytes,
            ),
          ),
        );

        await tester.tap(find.text('Abrir Dialog'));
        await tester.pumpAndSettle();

        final anexarButton = find.byKey(
          const ValueKey('novo_aporte_anexar_pdf_button'),
        );
        await tester.ensureVisible(anexarButton);
        await tester.pumpAndSettle();
        await tester.tap(anexarButton);
        await tester.pumpAndSettle();

        expect(find.text('contrato_lote_09.pdf'), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey('novo_aporte_valor_field')),
          '80000',
        );
        await tester.enterText(
          find.byKey(const ValueKey('novo_aporte_taxa_field')),
          '15',
        );
        await tester.enterText(
          find.byKey(const ValueKey('novo_aporte_prazo_field')),
          '12',
        );
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey('novo_aporte_confirmar_button')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(NovoAporteDialog), findsNothing);
        expect(repo.lastUploadedPath, isNotNull);
        expect(
          repo.lastUploadedPath,
          startsWith('investidores/inv-pdf/contratos/'),
        );
        expect(repo.lastUploadedPath, endsWith('_contrato_lote_09.pdf'));
        expect(repo.lastContentType, 'application/pdf');
        expect(repo.lastUploadedBytes, pdfBytes);

        final aportesSnap = await firestore.collection('aportes').get();
        expect(aportesSnap.docs, hasLength(1));
        final data = aportesSnap.docs.first.data();
        expect(data['contrato_storage_path'], repo.lastUploadedPath);
        expect(
          (data['created_at'] as Timestamp).toDate(),
          isA<DateTime>(),
        );
      },
    );

    testWidgets(
      'rejeita PDF acima de 10MB na seleção sem travar o formulário',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final repo = _FakeUploadInvestidorRepository(firestore);
        final investidor = _buildInvestidor(status: StatusAprovacao.aprovado);
        await _seedInvestidor(firestore, investidor);
        final lote = _buildLote();
        final oversizeBytes = Uint8List(
          InvestidorRepository.maxUploadBytes + 1,
        );

        await tester.pumpWidget(
          _buildTestHost(
            repository: repo,
            construtoraId: construtoraId,
            investidorInicial: investidor,
            lotesOverride: [lote],
            onPickContratoPdf: () async => (
              name: 'gigante.pdf',
              bytes: oversizeBytes,
            ),
          ),
        );

        await tester.tap(find.text('Abrir Dialog'));
        await tester.pumpAndSettle();

        final anexarButton = find.byKey(
          const ValueKey('novo_aporte_anexar_pdf_button'),
        );
        await tester.ensureVisible(anexarButton);
        await tester.pumpAndSettle();
        await tester.tap(anexarButton);
        await tester.pumpAndSettle();

        expect(find.text('gigante.pdf'), findsNothing);
        expect(
          find.text('O arquivo deve ter entre 1 byte e 10 MB.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'carrega lotes do FakeFirebaseFirestore sem lotesOverride e seleciona investidor e lote via dropdowns',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final repo = _FakeUploadInvestidorRepository(firestore);
        final inv1 = _buildInvestidor(
          uid: 'inv-a',
          nome: 'Alice Aprovada',
          status: StatusAprovacao.aprovado,
        );
        final inv2 = _buildInvestidor(
          uid: 'inv-b',
          nome: 'Bruno Aprovado',
          status: StatusAprovacao.aprovado,
        );
        await _seedInvestidor(firestore, inv1);
        await _seedInvestidor(firestore, inv2);

        final loteA = _buildLote(
          id: 'lote-a',
          name: 'Lote Alpha',
          loteamentoId: 'emp-alpha',
        );
        final loteB = _buildLote(
          id: 'lote-b',
          name: 'Lote Beta',
          loteamentoId: 'emp-beta',
        );
        final loteOutraConstrutora = _buildLote(
          id: 'lote-other',
          name: 'Lote Outra',
          loteamentoId: 'emp-other',
          construtoraId: 'outra-construtora',
        );
        await firestore.collection('lotes').doc(loteA.id).set(loteA.toJson());
        await firestore.collection('lotes').doc(loteB.id).set(loteB.toJson());
        await firestore
            .collection('lotes')
            .doc(loteOutraConstrutora.id)
            .set(loteOutraConstrutora.toJson());

        await tester.pumpWidget(
          _buildTestHost(
            repository: repo,
            construtoraId: '  $construtoraId  ',
            investidorInicial: null,
            firestore: firestore,
          ),
        );

        await tester.tap(find.text('Abrir Dialog'));
        await tester.pumpAndSettle();

        // Seleciona investidor via dropdown
        await tester.tap(
          find.byKey(const ValueKey('novo_aporte_investidor_dropdown')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Bruno Aprovado (Aprovado)').last);
        await tester.pumpAndSettle();

        // Abre dropdown de lotes carregados do FakeFirebaseFirestore
        await tester.tap(
          find.byKey(const ValueKey('novo_aporte_lote_dropdown')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Lote Alpha — emp-alpha'), findsWidgets);
        expect(find.text('Lote Beta — emp-beta'), findsWidgets);
        expect(find.text('Lote Outra — emp-other'), findsNothing);

        await tester.tap(find.text('Lote Beta — emp-beta').last);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('novo_aporte_valor_field')),
          '10.000,50',
        );
        await tester.enterText(
          find.byKey(const ValueKey('novo_aporte_taxa_field')),
          '10',
        );
        await tester.enterText(
          find.byKey(const ValueKey('novo_aporte_prazo_field')),
          '12',
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey('novo_aporte_confirmar_button')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(NovoAporteDialog), findsNothing);
        final aportesSnap = await firestore.collection('aportes').get();
        expect(aportesSnap.docs, hasLength(1));
        final aporte = Aporte.fromFirestore(aportesSnap.docs.first);
        expect(aporte.investidorId, 'inv-b');
        expect(aporte.loteId, 'lote-b');
        expect(aporte.valorAportado, 10000.5);
      },
    );

    testWidgets(
      'executa rollback do PDF no Storage e não aprova investidor quando criarAporte falha',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final repo = _FailingCriarAporteRepository(firestore);
        final investidorPendente = _buildInvestidor(
          uid: 'inv-rollback',
          nome: 'Pedro Rollback',
          status: StatusAprovacao.pendente,
        );
        await _seedInvestidor(firestore, investidorPendente);
        final lote = _buildLote(id: 'lote-rb', name: 'Lote RB');
        final pdfBytes = Uint8List.fromList([0x25, 0x50, 0x44, 0x46]);

        await tester.pumpWidget(
          _buildTestHost(
            repository: repo,
            construtoraId: construtoraId,
            investidorInicial: investidorPendente,
            lotesOverride: [lote],
            onPickContratoPdf: () async => (
              name: 'contrato_falha.pdf',
              bytes: pdfBytes,
            ),
          ),
        );

        await tester.tap(find.text('Abrir Dialog'));
        await tester.pumpAndSettle();

        final anexarButton = find.byKey(
          const ValueKey('novo_aporte_anexar_pdf_button'),
        );
        await tester.ensureVisible(anexarButton);
        await tester.pumpAndSettle();
        await tester.tap(anexarButton);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('novo_aporte_valor_field')),
          '50000',
        );
        await tester.enterText(
          find.byKey(const ValueKey('novo_aporte_taxa_field')),
          '12',
        );
        await tester.enterText(
          find.byKey(const ValueKey('novo_aporte_prazo_field')),
          '6',
        );
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey('novo_aporte_confirmar_button')),
        );
        await tester.pumpAndSettle();

        // Diálogo permanece aberto com erro, arquivo foi removido e investidor continua pendente
        expect(find.byType(NovoAporteDialog), findsOneWidget);
        expect(find.textContaining('Erro ao salvar aporte'), findsOneWidget);
        expect(repo.lastUploadedPath, isNotNull);
        expect(repo.deletedPaths, [repo.lastUploadedPath]);

        final invDoc = await firestore
            .collection('investidores')
            .doc('inv-rollback')
            .get();
        expect(invDoc.data()?['status_aprovacao'], 'pendente');
      },
    );

    testWidgets(
      'investidor bloqueado exibe banner, exige confirmação para liberar submit e reativa após salvar',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final repo = _FakeUploadInvestidorRepository(firestore);
        final investidorBloqueado = _buildInvestidor(
          uid: 'inv-bloq',
          nome: 'Diego Bloqueado',
          status: StatusAprovacao.bloqueado,
        );
        await _seedInvestidor(firestore, investidorBloqueado);
        final lote = _buildLote(id: 'lote-bloq', name: 'Lote Bloq');

        await tester.pumpWidget(
          _buildTestHost(
            repository: repo,
            construtoraId: construtoraId,
            investidorInicial: investidorBloqueado,
            lotesOverride: [lote],
          ),
        );

        await tester.tap(find.text('Abrir Dialog'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('novo_aporte_bloqueado_banner')),
          findsOneWidget,
        );
        final reativarCheckbox = find.byKey(
          const ValueKey('novo_aporte_reativar_checkbox'),
        );
        expect(reativarCheckbox, findsOneWidget);
        expect(
          tester.widget<CheckboxListTile>(reativarCheckbox).value,
          isFalse,
        );

        final confirmBtnFinder = find.byKey(
          const ValueKey('novo_aporte_confirmar_button'),
        );
        expect(tester.widget<FilledButton>(confirmBtnFinder).onPressed, isNull);

        await tester.enterText(
          find.byKey(const ValueKey('novo_aporte_valor_field')),
          '40000',
        );
        await tester.enterText(
          find.byKey(const ValueKey('novo_aporte_taxa_field')),
          '15',
        );
        await tester.enterText(
          find.byKey(const ValueKey('novo_aporte_prazo_field')),
          '12',
        );
        await tester.pump();

        // Continua bloqueado até marcar o checkbox
        expect(tester.widget<FilledButton>(confirmBtnFinder).onPressed, isNull);

        await tester.ensureVisible(reativarCheckbox);
        await tester.pumpAndSettle();
        await tester.tap(reativarCheckbox);
        await tester.pumpAndSettle();

        expect(
          tester.widget<FilledButton>(confirmBtnFinder).onPressed,
          isNotNull,
        );

        await tester.ensureVisible(confirmBtnFinder);
        await tester.pumpAndSettle();
        await tester.tap(confirmBtnFinder);
        await tester.pumpAndSettle();

        expect(find.byType(NovoAporteDialog), findsNothing);
        final invDoc = await firestore
            .collection('investidores')
            .doc('inv-bloq')
            .get();
        expect(invDoc.data()?['status_aprovacao'], 'aprovado');

        final aportesSnap = await firestore.collection('aportes').get();
        expect(aportesSnap.docs, hasLength(1));
      },
    );
  });

  group('parseDecimalPtBr', () {
    test('converte formatos pt-BR e en-US corretamente', () {
      expect(parseDecimalPtBr('10.000'), 10000.0);
      expect(parseDecimalPtBr('10.000,50'), 10000.5);
      expect(parseDecimalPtBr('0.005'), 0.005);
      expect(parseDecimalPtBr('1,000.50'), 1000.5);
      expect(parseDecimalPtBr('R\$ 25.500,75'), 25500.75);
      expect(parseDecimalPtBr(''), isNull);
      expect(parseDecimalPtBr('abc'), isNull);
    });
  });
}
