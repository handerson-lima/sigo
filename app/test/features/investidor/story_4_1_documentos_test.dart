import 'package:app/src/features/authentication/data/auth_repository.dart';
import 'package:app/src/features/investidor/application/investidor_providers.dart';
import 'package:app/src/features/investidor/data/investidor_repository.dart';
import 'package:app/src/features/investidor/domain/investidor_models.dart';
import 'package:app/src/features/investidor/presentation/screens/investidor_documentos_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeInvestidorRepository extends InvestidorRepository {
  final List<({String storagePath, Uint8List bytes, String contentType})>
      uploadedFiles = [];
  final List<String> requestedDownloadUrls = [];
  Object? uploadError;
  Object? downloadUrlError;

  _FakeInvestidorRepository(super.firestore);

  @override
  Future<String> uploadArquivoInvestidor({
    required String investidorId,
    required String subfolder,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
  }) async {
    if (uploadError != null) {
      throw uploadError!;
    }
    InvestidorRepository.validarArquivoUpload(
      sizeBytes: bytes.lengthInBytes,
      contentType: contentType,
    );
    final storagePath = InvestidorRepository.gerarStoragePath(
      investidorId: investidorId,
      subfolder: subfolder,
      fileName: fileName,
      timestampMs: 1700000000000,
    );
    uploadedFiles.add((
      storagePath: storagePath,
      bytes: bytes,
      contentType: contentType,
    ));
    return storagePath;
  }

  @override
  Future<String> getDownloadUrl(String storagePath) async {
    if (downloadUrlError != null) {
      throw downloadUrlError!;
    }
    requestedDownloadUrls.add(storagePath);
    return 'https://files.sigo.test/$storagePath?token=abc123';
  }
}

class _FakeAuthRepository implements AuthRepository {
  bool signedOut = false;

  @override
  Stream<User?> authStateChanges() => const Stream.empty();

  @override
  User? get currentUser => null;

  @override
  Future<void> signInWithEmailAndPassword(String email, String password) async {}

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<void> signOut() async {
    signedOut = true;
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {}
}

Future<void> _seedInvestidor(
  FakeFirebaseFirestore firestore, {
  String uid = 'inv-1',
  String construtoraId = 'const-1',
  StatusAprovacao status = StatusAprovacao.aprovado,
}) async {
  final now = DateTime(2026, 4, 1, 10, 0);
  await firestore.collection('investidores').doc(uid).set(
        InvestidorProfile(
          uid: uid,
          nome: 'Mariana Investidora',
          email: 'mariana@exemplo.com',
          cpf: '12345678901',
          telefone: '11999998888',
          statusAprovacao: status,
          construtoraId: construtoraId,
          createdAt: now,
          updatedAt: now,
        ).toMap(),
      );
}

Widget _buildTestApp({
  required _FakeInvestidorRepository repo,
  required _FakeAuthRepository authRepo,
  String uid = 'inv-1',
  DocumentPickerCallback? onPickDocument,
  void Function(String url)? onOpenUrl,
}) {
  return ProviderScope(
    overrides: [
      investidorRepositoryProvider.overrideWithValue(repo),
      authRepositoryProvider.overrideWithValue(authRepo),
      currentInvestidorProfileProvider.overrideWith(
        (ref) => repo.watchInvestidorProfile(uid),
      ),
      meusDocumentosInvestidorProvider.overrideWith(
        (ref) => repo.watchDocumentosDoInvestidor(uid),
      ),
      meusAportesProvider.overrideWith(
        (ref) => repo.watchAportesDoInvestidor(uid),
      ),
    ],
    child: MaterialApp(
      home: InvestidorDocumentosScreen(
        onPickDocument: onPickDocument,
        onOpenUrl: onOpenUrl,
      ),
    ),
  );
}

void main() {
  group('STORY-4.1 InvestidorDocumentosScreen', () {
    testWidgets(
      'exibe os 3 tipos KYC nos estados pendente, em_analise, aprovado e rejeitado com motivo_rejeicao',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final repo = _FakeInvestidorRepository(firestore);
        final authRepo = _FakeAuthRepository();
        await _seedInvestidor(firestore);

        // CNH: mais antigo aprovado, mais recente em_analise (valida ordenação por uploadedAt)
        await firestore.collection('documentos_investidor').doc('doc-cnh-old').set(
              DocumentoInvestidor(
                id: 'doc-cnh-old',
                construtoraId: 'const-1',
                investidorId: 'inv-1',
                tipo: TipoDoc.cnh,
                nomeArquivo: 'cnh_antiga.pdf',
                storagePath: 'investidores/inv-1/documentos/1_cnh_antiga.pdf',
                status: StatusDoc.aprovado,
                uploadedAt: DateTime(2026, 4, 1, 9, 0),
              ).toMap(),
            );
        await firestore.collection('documentos_investidor').doc('doc-cnh-new').set(
              DocumentoInvestidor(
                id: 'doc-cnh-new',
                construtoraId: 'const-1',
                investidorId: 'inv-1',
                tipo: TipoDoc.cnh,
                nomeArquivo: 'cnh_atualizada.pdf',
                storagePath:
                    'investidores/inv-1/documentos/2_cnh_atualizada.pdf',
                status: StatusDoc.emAnalise,
                uploadedAt: DateTime(2026, 4, 5, 14, 30),
              ).toMap(),
            );

        // CPF: aprovado
        await firestore.collection('documentos_investidor').doc('doc-cpf').set(
              DocumentoInvestidor(
                id: 'doc-cpf',
                construtoraId: 'const-1',
                investidorId: 'inv-1',
                tipo: TipoDoc.cpf,
                nomeArquivo: 'cpf_frente_verso.png',
                storagePath:
                    'investidores/inv-1/documentos/3_cpf_frente_verso.png',
                status: StatusDoc.aprovado,
                uploadedAt: DateTime(2026, 4, 2, 11, 0),
              ).toMap(),
            );

        // Certidão de Casamento: pendente inicialmente (sem documento)
        await tester.pumpWidget(
          _buildTestApp(repo: repo, authRepo: authRepo),
        );
        await tester.pumpAndSettle();

        expect(find.text('Meus Documentos'), findsOneWidget);
        expect(find.text('Documentos Pessoais (KYC)'), findsOneWidget);
        expect(find.text('CNH'), findsOneWidget);
        expect(find.text('CPF'), findsOneWidget);
        expect(find.text('Certidão de Casamento'), findsOneWidget);

        // Estados exibidos simultaneamente
        expect(find.text('Em análise'), findsOneWidget);
        expect(find.text('cnh_atualizada.pdf'), findsOneWidget);
        expect(find.text('Enviado em 05/04/2026'), findsOneWidget);

        expect(find.text('Aprovado'), findsOneWidget);
        expect(find.text('cpf_frente_verso.png'), findsOneWidget);

        expect(find.text('Pendente'), findsOneWidget);
        expect(find.text('Enviar documento'), findsOneWidget);

        // Atualiza Certidão de Casamento para rejeitado com motivo_rejeicao
        await firestore
            .collection('documentos_investidor')
            .doc('doc-cert-rej')
            .set({
          'id': 'doc-cert-rej',
          'construtora_id': 'const-1',
          'investidor_id': 'inv-1',
          'tipo': TipoDoc.certidaoCasamento.wireValue,
          'nome_arquivo': 'certidao_ilegivel.jpg',
          'storage_path': 'investidores/inv-1/documentos/4_certidao.jpg',
          'status': StatusDoc.rejeitado.wireValue,
          'motivo_rejeicao': 'Foto cortada e sem nitidez no cartório.',
          'uploaded_at': Timestamp.fromDate(DateTime(2026, 4, 6, 8, 15)),
        });

        await tester.pumpAndSettle();

        expect(find.text('Rejeitado'), findsOneWidget);
        expect(find.text('Motivo da rejeição'), findsOneWidget);
        expect(
          find.text('Foto cortada e sem nitidez no cartório.'),
          findsOneWidget,
        );
        expect(find.text('Reenviar documento'), findsOneWidget);
      },
    );

    testWidgets(
      'envia documento via onPickDocument e grava em documentos_investidor no FakeFirebaseFirestore',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final repo = _FakeInvestidorRepository(firestore);
        final authRepo = _FakeAuthRepository();
        await _seedInvestidor(firestore);

        TipoDoc? tipoSolicitado;
        await tester.pumpWidget(
          _buildTestApp(
            repo: repo,
            authRepo: authRepo,
            onPickDocument: (tipo) async {
              tipoSolicitado = tipo;
              return (
                name: 'cnh_digital.pdf',
                bytes: Uint8List.fromList([1, 2, 3, 4, 5]),
                contentType: 'application/pdf',
              );
            },
          ),
        );
        await tester.pumpAndSettle();

        // Todos os 3 KYC estão pendentes; toca no primeiro botão "Enviar documento" (CNH)
        final enviarButtons = find.text('Enviar documento');
        expect(enviarButtons, findsNWidgets(3));
        await tester.tap(enviarButtons.first);
        await tester.pumpAndSettle();

        expect(tipoSolicitado, TipoDoc.cnh);
        expect(repo.uploadedFiles, hasLength(1));
        expect(
          repo.uploadedFiles.first.storagePath,
          matches(
            RegExp(
              r'^investidores/inv-1/documentos/1700000000000_[0-9a-f]+_cnh_digital\.pdf$',
            ),
          ),
        );
        expect(repo.uploadedFiles.first.contentType, 'application/pdf');

        final docsSnap = await firestore
            .collection('documentos_investidor')
            .where('investidor_id', isEqualTo: 'inv-1')
            .get();
        expect(docsSnap.docs, hasLength(1));
        final saved = docsSnap.docs.first.data();
        expect(saved['tipo'], 'cnh');
        expect(saved['nome_arquivo'], 'cnh_digital.pdf');
        expect(saved['status'], 'em_analise');
        expect(saved['construtora_id'], 'const-1');
        expect(
          saved['storage_path'],
          repo.uploadedFiles.first.storagePath,
        );

        // UI atualiza reativamente para "Em análise"
        expect(find.text('Em análise'), findsOneWidget);
        expect(find.text('cnh_digital.pdf'), findsOneWidget);
        expect(
          find.text('CNH enviado para análise com sucesso.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'rejeita arquivo inválido (> 10MB) antes do upload e exibe SnackBar de erro',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final repo = _FakeInvestidorRepository(firestore);
        final authRepo = _FakeAuthRepository();
        await _seedInvestidor(firestore);

        await tester.pumpWidget(
          _buildTestApp(
            repo: repo,
            authRepo: authRepo,
            onPickDocument: (tipo) async => (
              name: 'arquivo_gigante.pdf',
              bytes: Uint8List(InvestidorRepository.maxUploadBytes + 1),
              contentType: 'application/pdf',
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Enviar documento').first);
        await tester.pumpAndSettle();

        expect(repo.uploadedFiles, isEmpty);
        final docsSnap =
            await firestore.collection('documentos_investidor').get();
        expect(docsSnap.docs, isEmpty);
        expect(
          find.text('O arquivo deve ter entre 1 byte e 10 MB.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'lista contratos vinculados aos aportes e aciona getDownloadUrl + onOpenUrl',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final repo = _FakeInvestidorRepository(firestore);
        final authRepo = _FakeAuthRepository();
        await _seedInvestidor(firestore);

        final aporteComContrato = Aporte.criar(
          id: 'ap-1',
          construtoraId: 'const-1',
          investidorId: 'inv-1',
          investidorNome: 'Mariana Investidora',
          empreendimentoId: 'emp-1',
          loteId: 'lote-1',
          loteIdentificacao: 'Quadra A - Lote 12',
          valorAportado: 100000,
          taxaRetornoPercentual: 15,
          dataInicio: DateTime(2026, 1, 10),
          prazoMeses: 12,
          contratoStoragePath: 'investidores/inv-1/contratos/ap-1.pdf',
          createdAt: DateTime(2026, 1, 10),
        );
        final aporteSemContrato = Aporte.criar(
          id: 'ap-2',
          construtoraId: 'const-1',
          investidorId: 'inv-1',
          investidorNome: 'Mariana Investidora',
          empreendimentoId: 'emp-1',
          loteId: 'lote-2',
          loteIdentificacao: 'Quadra B - Lote 03',
          valorAportado: 50000,
          taxaRetornoPercentual: 12,
          dataInicio: DateTime(2026, 2, 1),
          prazoMeses: 6,
          contratoStoragePath: null,
          createdAt: DateTime(2026, 2, 1),
        );

        await firestore
            .collection('aportes')
            .doc('ap-1')
            .set(aporteComContrato.toMap());
        await firestore
            .collection('aportes')
            .doc('ap-2')
            .set(aporteSemContrato.toMap());

        String? openedUrl;
        await tester.pumpWidget(
          _buildTestApp(
            repo: repo,
            authRepo: authRepo,
            onOpenUrl: (url) => openedUrl = url,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Contratos dos Meus Aportes'), findsOneWidget);
        expect(find.text('Contrato — Quadra A - Lote 12'), findsOneWidget);
        expect(find.text('Contrato — Quadra B - Lote 03'), findsNothing);

        final btn = find.text('Visualizar / Baixar contrato');
        expect(btn, findsOneWidget);
        await tester.ensureVisible(btn);
        await tester.tap(btn);
        await tester.pumpAndSettle();

        expect(
          repo.requestedDownloadUrls,
          ['investidores/inv-1/contratos/ap-1.pdf'],
        );
        expect(
          openedUrl,
          'https://files.sigo.test/investidores/inv-1/contratos/ap-1.pdf?token=abc123',
        );
      },
    );

    testWidgets(
      'abre dialog com URL copiável quando onOpenUrl é nulo e copia para Clipboard',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final repo = _FakeInvestidorRepository(firestore);
        final authRepo = _FakeAuthRepository();
        await _seedInvestidor(firestore);

        String? clipboardText;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<dynamic, dynamic>;
            clipboardText = args['text'] as String?;
          }
          return null;
        });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        await firestore.collection('documentos_investidor').doc('doc-ctr').set(
              DocumentoInvestidor(
                id: 'doc-ctr',
                construtoraId: 'const-1',
                investidorId: 'inv-1',
                tipo: TipoDoc.contratoAssinado,
                nomeArquivo: 'contrato_assinado_lote_12.pdf',
                storagePath: 'investidores/inv-1/contratos/assinado_12.pdf',
                status: StatusDoc.aprovado,
                uploadedAt: DateTime(2026, 4, 3),
              ).toMap(),
            );

        await tester.pumpWidget(
          _buildTestApp(repo: repo, authRepo: authRepo),
        );
        await tester.pumpAndSettle();

        expect(find.text('contrato_assinado_lote_12.pdf'), findsOneWidget);

        final btn = find.text('Visualizar / Baixar contrato');
        await tester.ensureVisible(btn);
        await tester.tap(btn);
        await tester.pumpAndSettle();

        const expectedUrl =
            'https://files.sigo.test/investidores/inv-1/contratos/assinado_12.pdf?token=abc123';
        expect(find.text('Contrato Disponível'), findsOneWidget);
        expect(find.text(expectedUrl), findsOneWidget);

        await tester.tap(find.text('Copiar link'));
        await tester.pumpAndSettle();

        expect(clipboardText, expectedUrl);
        expect(find.text('Link do contrato copiado!'), findsOneWidget);
      },
    );

    testWidgets(
      'D1-A: exibe banner e desabilita botões de upload quando statusAprovacao != aprovado',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final repo = _FakeInvestidorRepository(firestore);
        final authRepo = _FakeAuthRepository();
        await _seedInvestidor(firestore, status: StatusAprovacao.pendente);

        await firestore.collection('documentos_investidor').doc('doc-rej').set(
              DocumentoInvestidor(
                id: 'doc-rej',
                construtoraId: 'const-1',
                investidorId: 'inv-1',
                tipo: TipoDoc.cpf,
                nomeArquivo: 'cpf_antigo.jpg',
                storagePath: 'investidores/inv-1/documentos/1_cpf_antigo.jpg',
                status: StatusDoc.rejeitado,
                motivoRejeicao: 'Ilegível',
                uploadedAt: DateTime(2026, 4, 1),
              ).toMap(),
            );

        var pickerCalled = false;
        await tester.pumpWidget(
          _buildTestApp(
            repo: repo,
            authRepo: authRepo,
            onPickDocument: (_) async {
              pickerCalled = true;
              return null;
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('kyc-approval-banner')), findsOneWidget);
        expect(
          find.text(
            'O envio de documentos KYC é liberado após a aprovação do cadastro pela construtora.',
          ),
          findsOneWidget,
        );

        final buttons = tester.widgetList<FilledButton>(
          find.byType(FilledButton),
        );
        expect(buttons, isNotEmpty);
        for (final button in buttons) {
          expect(button.onPressed, isNull);
        }

        await tester.tap(find.text('Enviar documento').first);
        await tester.pumpAndSettle();
        expect(pickerCalled, isFalse);
      },
    );

    testWidgets(
      'exibe SnackBar de erro quando upload falha (!ok) e quando getDownloadUrl falha',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final repo = _FakeInvestidorRepository(firestore)
          ..uploadError = Exception('Falha de rede no Storage')
          ..downloadUrlError = Exception('Objeto não encontrado no Storage');
        final authRepo = _FakeAuthRepository();
        await _seedInvestidor(firestore);

        await firestore.collection('aportes').doc('ap-err').set(
              Aporte.criar(
                id: 'ap-err',
                construtoraId: 'const-1',
                investidorId: 'inv-1',
                investidorNome: 'Mariana Investidora',
                empreendimentoId: 'emp-1',
                loteId: 'lote-1',
                loteIdentificacao: 'Quadra C - Lote 04',
                valorAportado: 80000,
                taxaRetornoPercentual: 12,
                dataInicio: DateTime(2026, 1, 10),
                prazoMeses: 12,
                contratoStoragePath: 'investidores/inv-1/contratos/ap-err.pdf',
                createdAt: DateTime(2026, 1, 10),
              ).toMap(),
            );

        await tester.pumpWidget(
          _buildTestApp(
            repo: repo,
            authRepo: authRepo,
            onPickDocument: (tipo) async => (
              name: 'cnh.pdf',
              bytes: Uint8List.fromList([1, 2, 3]),
              contentType: 'application/pdf',
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Falha no upload (!ok)
        await tester.tap(find.text('Enviar documento').first);
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Falha de rede no Storage'),
          findsOneWidget,
        );
        expect(find.text('Enviar documento'), findsNWidgets(3));

        // Falha no getDownloadUrl
        final contractBtn = find.text('Visualizar / Baixar contrato');
        await tester.ensureVisible(contractBtn);
        await tester.tap(contractBtn);
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Não foi possível obter o link do contrato:'),
          findsOneWidget,
        );
        expect(find.text('Visualizar / Baixar contrato'), findsOneWidget);
      },
    );
  });
}
