import 'package:app/src/features/investidor/application/investidor_providers.dart';
import 'package:app/src/features/investidor/data/investidor_repository.dart';
import 'package:app/src/features/investidor/domain/investidor_models.dart';
import 'package:app/src/features/investidor/presentation/utils/invite_link_builder.dart';
import 'package:app/src/features/investidor/presentation/widgets/cadastrar_investidor_dialog.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeCadastrarInvestidorRepository extends InvestidorRepository {
  _FakeCadastrarInvestidorRepository(super.firestore);

  String? lastConstrutoraId;
  String? lastNome;
  String? lastEmail;
  String? lastCpf;
  String? lastTelefone;
  StatusAprovacao? lastStatusAprovacao;
  String? lastSenhaProvisoria;
  Exception? errorToThrow;

  @override
  Future<CadastroInvestidorAdminResult> cadastrarInvestidorPeloAdmin({
    required String construtoraId,
    required String nome,
    required String email,
    required String cpf,
    required String telefone,
    StatusAprovacao statusAprovacao = StatusAprovacao.aprovado,
    String? senhaProvisoria,
  }) async {
    lastConstrutoraId = construtoraId;
    lastNome = nome;
    lastEmail = email;
    lastCpf = cpf;
    lastTelefone = telefone;
    lastStatusAprovacao = statusAprovacao;
    lastSenhaProvisoria = senhaProvisoria;

    if (errorToThrow != null) {
      throw errorToThrow!;
    }

    return CadastroInvestidorAdminResult(
      uid: 'inv-novo-1',
      email: email.trim().toLowerCase(),
      nome: nome.trim(),
      statusAprovacao: statusAprovacao,
      senhaProvisoria: senhaProvisoria ?? 'Sigo@9876',
    );
  }
}

void main() {
  group('invite_link_builder', () {
    test('buildInvestidorInviteLink gera URL completa com origem HTTP(S)', () {
      final link = buildInvestidorInviteLink(
        'c1',
        baseUri: Uri.parse('https://sigo.app/painel'),
      );
      expect(link, 'https://sigo.app/#/investidor/cadastro?construtoraId=c1');
    });

    test('buildInvestidorInviteLink codifica caracteres especiais no construtoraId', () {
      final link = buildInvestidorInviteLink(
        ' construtora a&b/1 ',
        baseUri: Uri.parse('https://sigo.app/'),
      );
      expect(
        link,
        'https://sigo.app/#/investidor/cadastro?construtoraId=construtora+a%26b%2F1',
      );
    });

    test('buildInvestidorInviteLink usa fallback relativo sem host HTTP', () {
      final link = buildInvestidorInviteLink(
        'c1',
        baseUri: Uri.parse('file:///app/index.html'),
      );
      expect(link, '/investidor/cadastro?construtoraId=c1');
    });

    test('buildInvestidorPortalLoginLink gera link de login com origem e fallback', () {
      expect(
        buildInvestidorPortalLoginLink(baseUri: Uri.parse('https://sigo.app/')),
        'https://sigo.app/#/login',
      );
      expect(
        buildInvestidorPortalLoginLink(baseUri: Uri.parse('file:///index.html')),
        '/login',
      );
    });
  });

  group('CadastrarInvestidorDialog', () {
    late FakeFirebaseFirestore fakeFirestore;
    late _FakeCadastrarInvestidorRepository fakeRepo;

    setUp(() {
      fakeFirestore = FakeFirebaseFirestore();
      fakeRepo = _FakeCadastrarInvestidorRepository(fakeFirestore);
    });

    Future<void> pumpDialogHost(
      WidgetTester tester, {
      Size size = const Size(1280, 900),
      Uri? inviteBaseUri,
      void Function(CadastroInvestidorAdminResult result)? onCreated,
      ValueSetter<CadastroInvestidorAdminResult?>? onClosed,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [investidorRepositoryProvider.overrideWithValue(fakeRepo)],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: ElevatedButton(
                    key: const Key('open-cad-dialog'),
                    onPressed: () async {
                      final res = await CadastrarInvestidorDialog.show(
                        context,
                        construtoraId: 'c1',
                        inviteBaseUri: inviteBaseUri,
                        onCreated: onCreated,
                      );
                      onClosed?.call(res);
                    },
                    child: const Text('Abrir'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-cad-dialog')));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'valida campos obrigatórios, CPF inválido e senha menor que 8 caracteres',
      (tester) async {
        await pumpDialogHost(tester);

        // Submeter vazio
        await tester.ensureVisible(find.text('Cadastrar Investidor').last);
        await tester.tap(find.text('Cadastrar Investidor').last);
        await tester.pumpAndSettle();

        expect(find.text('Informe o nome completo'), findsOneWidget);
        expect(
          find.text('Informe um CPF válido com 11 dígitos numéricos'),
          findsOneWidget,
        );
        expect(find.text('Informe o telefone / WhatsApp'), findsOneWidget);
        expect(find.text('Informe o e-mail'), findsOneWidget);

        // Preenche dados inválidos (CPF curto, e-mail inválido, senha curta)
        await tester.enterText(
          find.byKey(const Key('cad-inv-nome')),
          'João Investidor',
        );
        await tester.enterText(find.byKey(const Key('cad-inv-cpf')), '12345');
        await tester.enterText(
          find.byKey(const Key('cad-inv-telefone')),
          '11999990000',
        );
        await tester.enterText(
          find.byKey(const Key('cad-inv-email')),
          'email-invalido',
        );
        await tester.enterText(find.byKey(const Key('cad-inv-senha')), '1234567');

        await tester.ensureVisible(find.text('Cadastrar Investidor').last);
        await tester.tap(find.text('Cadastrar Investidor').last);
        await tester.pumpAndSettle();

        expect(
          find.text('Informe um CPF válido com 11 dígitos numéricos'),
          findsOneWidget,
        );
        expect(find.text('Informe um e-mail válido'), findsOneWidget);
        expect(
          find.text('A senha provisória deve ter entre 8 e 128 caracteres'),
          findsOneWidget,
        );
        expect(fakeRepo.lastEmail, isNull);
      },
    );

    testWidgets(
      'cadastra com sucesso, exibe credenciais, copia para clipboard e retorna resultado ao concluir',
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

        CadastroInvestidorAdminResult? createdResult;
        CadastroInvestidorAdminResult? closedResult;

        await pumpDialogHost(
          tester,
          inviteBaseUri: Uri.parse('https://sigo.app/'),
          onCreated: (r) => createdResult = r,
          onClosed: (r) => closedResult = r,
        );

        await tester.enterText(
          find.byKey(const Key('cad-inv-nome')),
          'Maria Investidora',
        );
        await tester.enterText(
          find.byKey(const Key('cad-inv-cpf')),
          '12345678901',
        );
        await tester.enterText(
          find.byKey(const Key('cad-inv-telefone')),
          '(11) 98888-7777',
        );
        await tester.enterText(
          find.byKey(const Key('cad-inv-email')),
          'MARIA@EXEMPLO.COM',
        );

        await tester.ensureVisible(find.text('Cadastrar Investidor').last);
        await tester.tap(find.text('Cadastrar Investidor').last);
        await tester.pumpAndSettle();

        expect(fakeRepo.lastConstrutoraId, 'c1');
        expect(fakeRepo.lastNome, 'Maria Investidora');
        expect(fakeRepo.lastCpf, '12345678901');
        expect(fakeRepo.lastTelefone, '(11) 98888-7777');
        expect(fakeRepo.lastEmail, 'maria@exemplo.com');
        expect(fakeRepo.lastStatusAprovacao, StatusAprovacao.aprovado);
        expect(fakeRepo.lastSenhaProvisoria, isNull);

        expect(createdResult?.email, 'maria@exemplo.com');
        expect(createdResult?.senhaProvisoria, 'Sigo@9876');

        // Estado de sucesso
        expect(find.text('Investidor cadastrado!'), findsOneWidget);
        expect(find.text('maria@exemplo.com'), findsOneWidget);
        expect(find.text('Sigo@9876'), findsOneWidget);
        expect(find.text('Aprovado'), findsOneWidget);

        // Copiar dados de acesso
        await tester.tap(
          find.byKey(const Key('btn-copiar-credenciais-investidor')),
        );
        await tester.pumpAndSettle();

        expect(copiedText, contains('https://sigo.app/#/login'));
        expect(copiedText, contains('maria@exemplo.com'));
        expect(copiedText, contains('Sigo@9876'));
        expect(find.text('Dados de acesso copiados!'), findsOneWidget);

        // Concluir fecha o dialog retornando o resultado
        await tester.tap(find.text('Concluir'));
        await tester.pumpAndSettle();

        expect(find.byType(CadastrarInvestidorDialog), findsNothing);
        expect(closedResult?.uid, 'inv-novo-1');
        expect(closedResult?.senhaProvisoria, 'Sigo@9876');
      },
    );

    testWidgets(
      'exibe erro inline sem fechar o dialog quando cadastro falha',
      (tester) async {
        fakeRepo.errorToThrow = Exception(
          'Já existe uma conta cadastrada com este e-mail.',
        );

        await pumpDialogHost(tester);

        await tester.enterText(
          find.byKey(const Key('cad-inv-nome')),
          'Carlos Duarte',
        );
        await tester.enterText(
          find.byKey(const Key('cad-inv-cpf')),
          '11122233344',
        );
        await tester.enterText(
          find.byKey(const Key('cad-inv-telefone')),
          '11977776666',
        );
        await tester.enterText(
          find.byKey(const Key('cad-inv-email')),
          'carlos@exemplo.com',
        );

        // Desmarca aprovação imediata para validar StatusAprovacao.pendente
        await tester.ensureVisible(
          find.byKey(const Key('cad-inv-aprovar-imediato')),
        );
        await tester.tap(find.byKey(const Key('cad-inv-aprovar-imediato')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Cadastrar Investidor').last);
        await tester.tap(find.text('Cadastrar Investidor').last);
        await tester.pumpAndSettle();

        expect(fakeRepo.lastStatusAprovacao, StatusAprovacao.pendente);
        expect(find.byType(CadastrarInvestidorDialog), findsOneWidget);
        expect(find.byKey(const Key('cad-inv-error-banner')), findsOneWidget);
        expect(
          find.text('Já existe uma conta cadastrada com este e-mail.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'renderiza formulário e tela de sucesso sem overflow em viewport estreito 360x800',
      (tester) async {
        await pumpDialogHost(
          tester,
          size: const Size(360, 800),
          inviteBaseUri: Uri.parse('https://sigo.app/'),
        );
        expect(tester.takeException(), isNull);

        await tester.enterText(
          find.byKey(const Key('cad-inv-nome')),
          'Investidor Mobile',
        );
        await tester.enterText(
          find.byKey(const Key('cad-inv-cpf')),
          '98765432100',
        );
        await tester.enterText(
          find.byKey(const Key('cad-inv-telefone')),
          '11966665555',
        );
        await tester.enterText(
          find.byKey(const Key('cad-inv-email')),
          'mobile@exemplo.com',
        );
        await tester.enterText(
          find.byKey(const Key('cad-inv-senha')),
          'SenhaForte123',
        );

        await tester.ensureVisible(find.text('Cadastrar Investidor').last);
        await tester.tap(find.text('Cadastrar Investidor').last);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Investidor cadastrado!'), findsOneWidget);
        expect(find.text('SenhaForte123'), findsOneWidget);
      },
    );
  });
}
