import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/src/design_system/sigo_theme.dart';
import 'package:app/src/features/authentication/data/auth_repository.dart';
import 'package:app/src/features/investidor/application/investidor_providers.dart';
import 'package:app/src/features/investidor/data/investidor_repository.dart';
import 'package:app/src/features/investidor/domain/investidor_models.dart';
import 'package:app/src/features/investidor/presentation/screens/investidor_perfil_screen.dart';

class _FailingUpdateInvestidorRepository extends InvestidorRepository {
  _FailingUpdateInvestidorRepository(super.firestore);

  @override
  Future<void> atualizarPerfilBasico(
    String uid,
    String nome,
    String telefone, {
    DadosBancarios? dadosBancarios,
  }) async {
    throw Exception('Permissão negada ao salvar perfil.');
  }
}

class _FakeUser extends Fake implements User {
  @override
  final String uid;

  @override
  final String? email;

  _FakeUser({required this.uid, required this.email});
}

class _ChangePasswordCall {
  final String currentPassword;
  final String newPassword;

  const _ChangePasswordCall(this.currentPassword, this.newPassword);
}

class _FakeAuthRepository extends Fake implements AuthRepository {
  final User? _user;
  final List<_ChangePasswordCall> changePasswordCalls = [];
  int signOutCalls = 0;
  Object? changePasswordError;

  _FakeAuthRepository(this._user);

  @override
  User? get currentUser => _user;

  @override
  Stream<User?> authStateChanges() => Stream<User?>.value(_user);

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (changePasswordError != null) {
      throw changePasswordError!;
    }
    changePasswordCalls.add(
      _ChangePasswordCall(currentPassword, newPassword),
    );
  }
}

Future<void> _seedInvestidor(
  FakeFirebaseFirestore firestore, {
  String uid = 'inv-1',
  String nome = 'Carlos Investidor',
  String email = 'carlos@investidor.com',
  String cpf = '123.456.789-00',
  String telefone = '(11) 98765-4321',
  StatusAprovacao status = StatusAprovacao.aprovado,
  DadosBancarios? dadosBancarios,
}) async {
  final now = DateTime.utc(2026, 4, 1, 10, 0);
  await firestore.collection('investidores').doc(uid).set({
    'uid': uid,
    'nome': nome,
    'email': email,
    'cpf': cpf,
    'telefone': telefone,
    'status_aprovacao': status.wireValue,
    if (dadosBancarios != null) 'dados_bancarios': dadosBancarios.toMap(),
    'docs_pendentes_count': 0,
    'construtora_id': 'const-1',
    'lotes_vinculados': <String>[],
    'created_at': Timestamp.fromDate(now),
    'updated_at': Timestamp.fromDate(now),
  });
}

Widget _buildTestApp({
  required FakeFirebaseFirestore firestore,
  required _FakeAuthRepository authRepository,
  InvestidorRepository? repositoryOverride,
}) {
  return ProviderScope(
    overrides: [
      investidorRepositoryProvider.overrideWithValue(
        repositoryOverride ?? InvestidorRepository(firestore),
      ),
      authRepositoryProvider.overrideWithValue(authRepository),
    ],
    child: MaterialApp(
      theme: SigoTheme.lightTheme,
      home: const InvestidorPerfilScreen(),
    ),
  );
}

Future<void> _tapButton(WidgetTester tester, Key key) async {
  await tester.pumpAndSettle();
  final finder = find.byKey(key);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('STORY-1.3 InvestidorPerfilScreen', () {
    testWidgets(
      'carrega e exibe dados existentes do investidor e dadosBancarios',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final user = _FakeUser(
          uid: 'inv-1',
          email: 'carlos@investidor.com',
        );
        final authRepo = _FakeAuthRepository(user);

        await _seedInvestidor(
          firestore,
          dadosBancarios: const DadosBancarios(
            banco: 'Banco do Brasil',
            agencia: '1234-5',
            conta: '98765-0',
            tipoConta: 'poupanca',
            chavePix: 'carlos@pix.com',
            titularCpf: '123.456.789-00',
          ),
        );

        await tester.pumpWidget(
          _buildTestApp(firestore: firestore, authRepository: authRepo),
        );
        await tester.pumpAndSettle();

        expect(find.text('Meu Perfil'), findsOneWidget);
        expect(find.text('carlos@investidor.com'), findsOneWidget);
        expect(find.text('123.456.789-00'), findsWidgets);
        expect(find.text('Aprovado'), findsOneWidget);

        final nomeField = tester.widget<TextFormField>(
          find.byKey(const Key('perfil_nome_field')),
        );
        expect(nomeField.controller?.text, 'Carlos Investidor');

        final telefoneField = tester.widget<TextFormField>(
          find.byKey(const Key('perfil_telefone_field')),
        );
        expect(telefoneField.controller?.text, '(11) 98765-4321');

        final bancoField = tester.widget<TextFormField>(
          find.byKey(const Key('perfil_banco_field')),
        );
        expect(bancoField.controller?.text, 'Banco do Brasil');

        final agenciaField = tester.widget<TextFormField>(
          find.byKey(const Key('perfil_agencia_field')),
        );
        expect(agenciaField.controller?.text, '1234-5');

        final contaField = tester.widget<TextFormField>(
          find.byKey(const Key('perfil_conta_field')),
        );
        expect(contaField.controller?.text, '98765-0');

        expect(find.text('Conta Poupança'), findsOneWidget);

        final pixField = tester.widget<TextFormField>(
          find.byKey(const Key('perfil_chave_pix_field')),
        );
        expect(pixField.controller?.text, 'carlos@pix.com');
      },
    );

    testWidgets(
      'exibe estado vazio amigável quando perfil não existe no Firestore',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final user = _FakeUser(
          uid: 'inv-sem-doc',
          email: 'sem@investidor.com',
        );
        final authRepo = _FakeAuthRepository(user);

        await tester.pumpWidget(
          _buildTestApp(firestore: firestore, authRepository: authRepo),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Perfil de investidor não encontrado'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'valida campos obrigatórios e salva nome, telefone e dados_bancarios no FakeFirebaseFirestore',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final user = _FakeUser(
          uid: 'inv-1',
          email: 'carlos@investidor.com',
        );
        final authRepo = _FakeAuthRepository(user);

        await _seedInvestidor(firestore);

        await tester.pumpWidget(
          _buildTestApp(firestore: firestore, authRepository: authRepo),
        );
        await tester.pumpAndSettle();

        // Limpa nome e banco para testar validação
        await tester.enterText(
          find.byKey(const Key('perfil_nome_field')),
          '',
        );
        await tester.enterText(
          find.byKey(const Key('perfil_telefone_field')),
          '123',
        );
        await _tapButton(tester, const Key('perfil_salvar_button'));

        expect(find.text('Informe seu nome completo.'), findsOneWidget);
        expect(find.text('Informe um telefone válido com DDD.'), findsOneWidget);
        expect(find.text('Informe o banco.'), findsOneWidget);

        // Preenche dados válidos
        await tester.enterText(
          find.byKey(const Key('perfil_nome_field')),
          'Carlos Silva Atualizado',
        );
        await tester.enterText(
          find.byKey(const Key('perfil_telefone_field')),
          '(11) 99999-8888',
        );
        await tester.enterText(
          find.byKey(const Key('perfil_banco_field')),
          'Itaú Unibanco',
        );
        await tester.enterText(
          find.byKey(const Key('perfil_agencia_field')),
          '0321',
        );
        await tester.enterText(
          find.byKey(const Key('perfil_conta_field')),
          '54321-9',
        );

        // Seleciona tipo de conta Poupança
        final dropdownFinder = find.byKey(const Key('perfil_tipo_conta_field'));
        await tester.ensureVisible(dropdownFinder);
        await tester.pumpAndSettle();
        await tester.tap(dropdownFinder);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Conta Poupança').last);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('perfil_chave_pix_field')),
          '11999998888',
        );
        await tester.enterText(
          find.byKey(const Key('perfil_titular_cpf_field')),
          '123.456.789-00',
        );

        await _tapButton(tester, const Key('perfil_salvar_button'));

        expect(find.text('Dados salvos com sucesso.'), findsOneWidget);

        final savedDoc = await firestore
            .collection('investidores')
            .doc('inv-1')
            .get();
        final data = savedDoc.data()!;
        expect(data['nome'], 'Carlos Silva Atualizado');
        expect(data['telefone'], '(11) 99999-8888');

        final bancoMap = Map<String, dynamic>.from(
          data['dados_bancarios'] as Map,
        );
        expect(bancoMap['banco'], 'Itaú Unibanco');
        expect(bancoMap['agencia'], '0321');
        expect(bancoMap['conta'], '54321-9');
        expect(bancoMap['tipo_conta'], 'poupanca');
        expect(bancoMap['chave_pix'], '11999998888');
        expect(bancoMap['titular_cpf'], '12345678900');
      },
    );

    testWidgets(
      'normaliza titularCpf com máscara (123.456.789-01 -> 12345678901) e valida tamanho máximo dos campos',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final user = _FakeUser(
          uid: 'inv-1',
          email: 'carlos@investidor.com',
        );
        final authRepo = _FakeAuthRepository(user);

        await _seedInvestidor(firestore);

        await tester.pumpWidget(
          _buildTestApp(firestore: firestore, authRepository: authRepo),
        );
        await tester.pumpAndSettle();

        // Exceder limites máximos das firestore.rules
        await tester.enterText(
          find.byKey(const Key('perfil_nome_field')),
          'A' * 201,
        );
        await tester.enterText(
          find.byKey(const Key('perfil_telefone_field')),
          '1' * 31,
        );
        await tester.enterText(
          find.byKey(const Key('perfil_banco_field')),
          'B' * 101,
        );
        await tester.enterText(
          find.byKey(const Key('perfil_agencia_field')),
          '2' * 21,
        );
        await tester.enterText(
          find.byKey(const Key('perfil_conta_field')),
          '3' * 31,
        );
        await tester.enterText(
          find.byKey(const Key('perfil_chave_pix_field')),
          'p' * 141,
        );
        await tester.enterText(
          find.byKey(const Key('perfil_titular_cpf_field')),
          '123.456.789-01',
        );

        await _tapButton(tester, const Key('perfil_salvar_button'));

        expect(
          find.text('O nome deve ter no máximo 200 caracteres.'),
          findsOneWidget,
        );
        expect(
          find.text('O telefone deve ter no máximo 30 caracteres.'),
          findsOneWidget,
        );
        expect(
          find.text('O banco deve ter no máximo 100 caracteres.'),
          findsOneWidget,
        );
        expect(
          find.text('A agência deve ter no máximo 20 caracteres.'),
          findsOneWidget,
        );
        expect(
          find.text('A conta deve ter no máximo 30 caracteres.'),
          findsOneWidget,
        );
        expect(
          find.text('A chave PIX deve ter no máximo 140 caracteres.'),
          findsOneWidget,
        );

        // Corrige para valores dentro do limite e confirma normalização do CPF
        await tester.enterText(
          find.byKey(const Key('perfil_nome_field')),
          'Carlos Silva',
        );
        await tester.enterText(
          find.byKey(const Key('perfil_telefone_field')),
          '(11) 98888-7777',
        );
        await tester.enterText(
          find.byKey(const Key('perfil_banco_field')),
          'Nubank',
        );
        await tester.enterText(
          find.byKey(const Key('perfil_agencia_field')),
          '0001',
        );
        await tester.enterText(
          find.byKey(const Key('perfil_conta_field')),
          '998877-6',
        );
        await tester.enterText(
          find.byKey(const Key('perfil_chave_pix_field')),
          'pix@carlos.com',
        );
        await tester.enterText(
          find.byKey(const Key('perfil_titular_cpf_field')),
          '123.456.789-01',
        );

        await _tapButton(tester, const Key('perfil_salvar_button'));
        expect(find.text('Dados salvos com sucesso.'), findsOneWidget);

        final savedDoc =
            await firestore.collection('investidores').doc('inv-1').get();
        final bancoMap = Map<String, dynamic>.from(
          savedDoc.data()!['dados_bancarios'] as Map,
        );
        expect(bancoMap['titular_cpf'], '12345678901');
      },
    );

    testWidgets(
      'exibe SnackBar de erro quando atualização do perfil falha (!ok)',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final user = _FakeUser(
          uid: 'inv-1',
          email: 'carlos@investidor.com',
        );
        final authRepo = _FakeAuthRepository(user);

        await _seedInvestidor(firestore);

        await tester.pumpWidget(
          _buildTestApp(
            firestore: firestore,
            authRepository: authRepo,
            repositoryOverride: _FailingUpdateInvestidorRepository(firestore),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('perfil_banco_field')),
          'Banco Inter',
        );
        await tester.enterText(
          find.byKey(const Key('perfil_agencia_field')),
          '0001',
        );
        await tester.enterText(
          find.byKey(const Key('perfil_conta_field')),
          '12345-6',
        );
        await tester.enterText(
          find.byKey(const Key('perfil_titular_cpf_field')),
          '123.456.789-01',
        );

        await _tapButton(tester, const Key('perfil_salvar_button'));

        expect(
          find.text('Permissão negada ao salvar perfil.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'valida troca de senha (< 8 chars e divergente) e chama AuthRepository.changePassword no sucesso',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final user = _FakeUser(
          uid: 'inv-1',
          email: 'carlos@investidor.com',
        );
        final authRepo = _FakeAuthRepository(user);

        await _seedInvestidor(firestore);

        await tester.pumpWidget(
          _buildTestApp(firestore: firestore, authRepository: authRepo),
        );
        await tester.pumpAndSettle();

        // Caso 1: nova senha < 8 caracteres
        await tester.enterText(
          find.byKey(const Key('perfil_senha_atual_field')),
          'senhaAtual123',
        );
        await tester.enterText(
          find.byKey(const Key('perfil_nova_senha_field')),
          '1234567',
        );
        await tester.enterText(
          find.byKey(const Key('perfil_confirmar_senha_field')),
          '1234567',
        );
        await _tapButton(tester, const Key('perfil_alterar_senha_button'));

        expect(
          find.text('A nova senha deve ter no mínimo 8 caracteres.'),
          findsOneWidget,
        );
        expect(authRepo.changePasswordCalls, isEmpty);

        // Caso 2: senhas divergentes
        await tester.enterText(
          find.byKey(const Key('perfil_nova_senha_field')),
          'novaSenha123',
        );
        await tester.enterText(
          find.byKey(const Key('perfil_confirmar_senha_field')),
          'outraSenha123',
        );
        await _tapButton(tester, const Key('perfil_alterar_senha_button'));

        expect(find.text('As senhas não coincidem.'), findsOneWidget);
        expect(authRepo.changePasswordCalls, isEmpty);

        // Caso 3: sucesso
        await tester.enterText(
          find.byKey(const Key('perfil_confirmar_senha_field')),
          'novaSenha123',
        );
        await _tapButton(tester, const Key('perfil_alterar_senha_button'));

        expect(authRepo.changePasswordCalls, hasLength(1));
        expect(
          authRepo.changePasswordCalls.first.currentPassword,
          'senhaAtual123',
        );
        expect(
          authRepo.changePasswordCalls.first.newPassword,
          'novaSenha123',
        );
        expect(find.text('Senha alterada com sucesso.'), findsOneWidget);

        // Campos limpos após sucesso
        final currentField = tester.widget<TextFormField>(
          find.byKey(const Key('perfil_senha_atual_field')),
        );
        final newField = tester.widget<TextFormField>(
          find.byKey(const Key('perfil_nova_senha_field')),
        );
        final confirmField = tester.widget<TextFormField>(
          find.byKey(const Key('perfil_confirmar_senha_field')),
        );
        expect(currentField.controller?.text, isEmpty);
        expect(newField.controller?.text, isEmpty);
        expect(confirmField.controller?.text, isEmpty);
      },
    );

    testWidgets(
      'exibe SnackBar de erro quando changePassword falha e aciona signOut ao sair',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final user = _FakeUser(
          uid: 'inv-1',
          email: 'carlos@investidor.com',
        );
        final authRepo = _FakeAuthRepository(user)
          ..changePasswordError = Exception('E-mail ou senha incorretos.');

        await _seedInvestidor(firestore);

        await tester.pumpWidget(
          _buildTestApp(firestore: firestore, authRepository: authRepo),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('perfil_senha_atual_field')),
          'errada123',
        );
        await tester.enterText(
          find.byKey(const Key('perfil_nova_senha_field')),
          'novaSenha123',
        );
        await tester.enterText(
          find.byKey(const Key('perfil_confirmar_senha_field')),
          'novaSenha123',
        );
        await _tapButton(tester, const Key('perfil_alterar_senha_button'));

        expect(find.text('E-mail ou senha incorretos.'), findsOneWidget);

        await tester.tap(find.byKey(const Key('perfil_sair_button')));
        await tester.pumpAndSettle();

        expect(authRepo.signOutCalls, 1);
      },
    );
  });
}
