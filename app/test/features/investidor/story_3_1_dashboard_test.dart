import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:app/src/design_system/sigo_theme.dart';
import 'package:app/src/features/authentication/data/auth_repository.dart';
import 'package:app/src/features/investidor/application/investidor_providers.dart';
import 'package:app/src/features/investidor/domain/investidor_models.dart';
import 'package:app/src/features/investidor/presentation/screens/investidor_dashboard_screen.dart';
import 'package:app/src/features/investidor/presentation/widgets/aporte_countdown_card.dart';

class _FakeAuthRepository implements AuthRepository {
  int signOutCalls = 0;

  @override
  Stream<User?> authStateChanges() => const Stream<User?>.empty();

  @override
  User? get currentUser => null;

  @override
  Future<void> signInWithEmailAndPassword(String email, String password) async {}

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {}
}

Aporte _buildAporte({
  String id = 'ap-1',
  String loteId = 'lote-1',
  String loteIdentificacao = 'Quadra A - Lote 12',
  double valorAportado = 100000.0,
  double taxaRetornoPercentual = 15.0,
  double lucroEstimado = 15000.0,
  double valorTotalReceber = 115000.0,
  DateTime? dataInicio,
  int prazoMeses = 12,
  DateTime? dataVencimento,
  StatusAporte status = StatusAporte.ativo,
}) {
  final inicio = dataInicio ?? DateTime(2026, 1, 10);
  final vencimento = dataVencimento ?? DateTime(2026, 12, 20);
  return Aporte(
    id: id,
    construtoraId: 'const-1',
    investidorId: 'inv-1',
    investidorNome: 'Maria Silva',
    empreendimentoId: 'emp-1',
    loteId: loteId,
    loteIdentificacao: loteIdentificacao,
    valorAportado: valorAportado,
    taxaRetornoPercentual: taxaRetornoPercentual,
    lucroEstimado: lucroEstimado,
    valorTotalReceber: valorTotalReceber,
    dataInicio: inicio,
    prazoMeses: prazoMeses,
    dataVencimento: vencimento,
    status: status,
    createdAt: inicio,
  );
}

InvestidorProfile _buildProfile({String nome = 'Maria Silva'}) {
  final now = DateTime(2026, 1, 1);
  return InvestidorProfile(
    uid: 'inv-1',
    nome: nome,
    email: 'maria@exemplo.com',
    cpf: '12345678900',
    telefone: '11999999999',
    statusAprovacao: StatusAprovacao.aprovado,
    construtoraId: 'const-1',
    createdAt: now,
    updatedAt: now,
  );
}

Widget _wrapWithApp(Widget child) {
  return MaterialApp(
    theme: SigoTheme.lightTheme,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

void main() {
  group('AporteCountdownCard', () {
    testWidgets(
      'exibe identificação, valores formatados em pt_BR, vencimento e contagem regressiva > 30 dias',
      (tester) async {
        final aporte = _buildAporte(
          loteIdentificacao: 'Residencial Sol - Lote 08',
          valorAportado: 100000.0,
          taxaRetornoPercentual: 15.0,
          lucroEstimado: 15000.0,
          valorTotalReceber: 115000.0,
          dataVencimento: DateTime(2026, 12, 20),
          status: StatusAporte.ativo,
        );
        final referencia = DateTime(2026, 10, 1); // 80 dias restantes

        await tester.pumpWidget(
          _wrapWithApp(
            AporteCountdownCard(aporte: aporte, referencia: referencia),
          ),
        );

        final currency = NumberFormat.currency(locale: 'pt_BR', symbol: r'R$');

        expect(find.text('Residencial Sol - Lote 08'), findsOneWidget);
        expect(find.text('Ativo'), findsOneWidget);
        expect(find.text('Valor Aportado'), findsOneWidget);
        expect(find.text('Taxa de Retorno'), findsOneWidget);
        expect(find.text('Lucro Estimado'), findsOneWidget);
        expect(find.text('Valor Total a Receber'), findsOneWidget);
        expect(find.text(currency.format(100000.0)), findsOneWidget);
        expect(find.text(currency.format(15000.0)), findsOneWidget);
        expect(find.text(currency.format(115000.0)), findsOneWidget);
        expect(find.textContaining('15%'), findsOneWidget);
        expect(find.textContaining('20/12/2026'), findsOneWidget);
        expect(find.text('Faltam 80 dias'), findsOneWidget);
        expect(find.text('Acompanhar obra'), findsOneWidget);
      },
    );

    testWidgets('exibe "Falta 1 dia" e destaque de alerta quando <= 30 dias', (
      tester,
    ) async {
      final aporte = _buildAporte(
        dataVencimento: DateTime(2026, 11, 20),
        status: StatusAporte.vencendo,
      );
      final referencia = DateTime(2026, 11, 19); // 1 dia restante

      await tester.pumpWidget(
        _wrapWithApp(
          AporteCountdownCard(aporte: aporte, referencia: referencia),
        ),
      );

      expect(find.text('Vencendo'), findsOneWidget);
      expect(find.text('Falta 1 dia'), findsOneWidget);

      final badgeFinder = find.byKey(const Key('countdown-badge-ap-1'));
      expect(badgeFinder, findsOneWidget);
      final badgeContainer = tester.widget<Container>(badgeFinder);
      final decoration = badgeContainer.decoration! as BoxDecoration;
      expect(
        decoration.color,
        anyOf(SigoTheme.extension.lotPausedBg, SigoTheme.extension.lotDelayedBg),
      );
    });

    testWidgets('destaca quando faltam exatamente 30 dias', (tester) async {
      final aporte = _buildAporte(
        dataVencimento: DateTime(2026, 11, 30),
        status: StatusAporte.ativo,
      );
      final referencia = DateTime(2026, 10, 31); // 30 dias restantes

      await tester.pumpWidget(
        _wrapWithApp(
          AporteCountdownCard(aporte: aporte, referencia: referencia),
        ),
      );

      expect(find.text('Faltam 30 dias'), findsOneWidget);
      final badgeContainer = tester.widget<Container>(
        find.byKey(const Key('countdown-badge-ap-1')),
      );
      final decoration = badgeContainer.decoration! as BoxDecoration;
      expect(
        decoration.color,
        anyOf(SigoTheme.extension.lotPausedBg, SigoTheme.extension.lotDelayedBg),
      );
    });

    testWidgets('exibe "Vence hoje" com destaque vermelho/laranja quando dias == 0', (
      tester,
    ) async {
      final aporte = _buildAporte(
        dataVencimento: DateTime(2026, 11, 20),
        status: StatusAporte.vencendo,
      );
      final referencia = DateTime(2026, 11, 20);

      await tester.pumpWidget(
        _wrapWithApp(
          AporteCountdownCard(aporte: aporte, referencia: referencia),
        ),
      );

      expect(find.text('Vence hoje'), findsOneWidget);
      final badgeContainer = tester.widget<Container>(
        find.byKey(const Key('countdown-badge-ap-1')),
      );
      final decoration = badgeContainer.decoration! as BoxDecoration;
      expect(
        decoration.color,
        anyOf(SigoTheme.extension.lotDelayedBg, SigoTheme.extension.lotPausedBg),
      );
    });

    testWidgets('exibe "Vencido há X dias" com destaque vermelho quando dias < 0', (
      tester,
    ) async {
      final aporte = _buildAporte(
        dataVencimento: DateTime(2026, 11, 10),
        status: StatusAporte.vencendo,
      );
      final referencia = DateTime(2026, 11, 15); // -5 dias

      await tester.pumpWidget(
        _wrapWithApp(
          AporteCountdownCard(aporte: aporte, referencia: referencia),
        ),
      );

      expect(find.text('Vencido há 5 dias'), findsOneWidget);
      final badgeContainer = tester.widget<Container>(
        find.byKey(const Key('countdown-badge-ap-1')),
      );
      final decoration = badgeContainer.decoration! as BoxDecoration;
      expect(decoration.color, SigoTheme.extension.lotDelayedBg);
    });

    testWidgets('exibe "Aporte liquidado" e "Aporte renovado" para aportes finalizados', (
      tester,
    ) async {
      final liquidado = _buildAporte(
        id: 'ap-liq',
        status: StatusAporte.liquidado,
        dataVencimento: DateTime(2026, 10, 1),
      );
      final renovado = _buildAporte(
        id: 'ap-ren',
        status: StatusAporte.renovado,
        dataVencimento: DateTime(2026, 10, 1),
      );

      await tester.pumpWidget(
        _wrapWithApp(
          Column(
            children: [
              AporteCountdownCard(
                aporte: liquidado,
                referencia: DateTime(2026, 11, 1),
              ),
              AporteCountdownCard(
                aporte: renovado,
                referencia: DateTime(2026, 11, 1),
              ),
            ],
          ),
        ),
      );

      expect(find.text('Liquidado'), findsOneWidget);
      expect(find.text('Aporte liquidado'), findsOneWidget);
      expect(find.text('Renovado'), findsOneWidget);
      expect(find.text('Aporte renovado'), findsOneWidget);
      expect(find.textContaining('Vencido há'), findsNothing);
    });

    testWidgets('aciona onTapLote ao clicar em "Acompanhar obra"', (
      tester,
    ) async {
      var tapped = false;
      final aporte = _buildAporte();

      await tester.pumpWidget(
        _wrapWithApp(
          AporteCountdownCard(
            aporte: aporte,
            referencia: DateTime(2026, 10, 1),
            onTapLote: () => tapped = true,
          ),
        ),
      );

      await tester.tap(find.text('Acompanhar obra'));
      await tester.pump();

      expect(tapped, isTrue);
    });
  });

  group('InvestidorDashboardScreen', () {
    testWidgets(
      'renderiza saudação, resumo financeiro consolidado com múltiplos aportes e lista de cards',
      (tester) async {
        final fakeAuth = _FakeAuthRepository();
        final aportes = [
          _buildAporte(
            id: 'ap-1',
            loteIdentificacao: 'Lote 01 - Vista Verde',
            valorAportado: 100000.0,
            taxaRetornoPercentual: 12.0,
            lucroEstimado: 12000.0,
            valorTotalReceber: 112000.0,
            dataVencimento: DateTime(2026, 11, 15),
            status: StatusAporte.vencendo,
          ),
          _buildAporte(
            id: 'ap-2',
            loteIdentificacao: 'Lote 02 - Jardim Sul',
            valorAportado: 50000.0,
            taxaRetornoPercentual: 10.0,
            lucroEstimado: 5000.0,
            valorTotalReceber: 55000.0,
            dataVencimento: DateTime(2027, 3, 20),
            status: StatusAporte.ativo,
          ),
          // Liquidado não deve entrar no resumo de ativos nem como próximo vencimento
          _buildAporte(
            id: 'ap-3',
            loteIdentificacao: 'Lote 03 - Antigo',
            valorAportado: 80000.0,
            taxaRetornoPercentual: 10.0,
            lucroEstimado: 8000.0,
            valorTotalReceber: 88000.0,
            dataVencimento: DateTime(2026, 5, 1),
            status: StatusAporte.liquidado,
          ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(fakeAuth),
              currentInvestidorProfileProvider.overrideWith(
                (ref) => Stream.value(_buildProfile(nome: 'Maria Silva')),
              ),
              meusAportesProvider.overrideWith((ref) => Stream.value(aportes)),
            ],
            child: MaterialApp(
              theme: SigoTheme.lightTheme,
              home: const InvestidorDashboardScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final currency = NumberFormat.currency(locale: 'pt_BR', symbol: r'R$');

        expect(find.text('Meu Portal'), findsOneWidget);
        expect(find.text('Olá, Maria Silva'), findsOneWidget);

        // Resumo financeiro (somente ativos/vencendo: 100k + 50k = 150k, lucro 17k, total 167k)
        expect(find.text('Total Aportado Ativo'), findsOneWidget);
        expect(find.text(currency.format(150000.0)), findsOneWidget);
        expect(find.text('Lucro Estimado'), findsAtLeastNWidgets(1));
        expect(find.text(currency.format(17000.0)), findsOneWidget);
        expect(find.text('Total a Receber'), findsOneWidget);
        expect(find.text(currency.format(167000.0)), findsOneWidget);
        expect(find.text('Próximo Vencimento'), findsOneWidget);
        expect(find.text('15/11/2026'), findsAtLeastNWidgets(1));

        // Cards de aportes renderizados
        expect(find.byType(AporteCountdownCard), findsNWidgets(3));
        expect(find.text('Lote 01 - Vista Verde'), findsOneWidget);
        expect(find.text('Lote 02 - Jardim Sul'), findsOneWidget);
        expect(find.text('Lote 03 - Antigo'), findsOneWidget);

        // NavigationBar inferior
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(find.text('Início'), findsOneWidget);
        expect(find.text('Documentos'), findsOneWidget);
        expect(find.text('Perfil'), findsOneWidget);

        // Botão Sair
        await tester.tap(find.byTooltip('Sair'));
        await tester.pump();
        expect(fakeAuth.signOutCalls, 1);
      },
    );

    testWidgets('exibe estado vazio amigável quando não há aportes vinculados', (
      tester,
    ) async {
      final fakeAuth = _FakeAuthRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuth),
            currentInvestidorProfileProvider.overrideWith(
              (ref) => Stream.value(_buildProfile(nome: 'João Pereira')),
            ),
            meusAportesProvider.overrideWith(
              (ref) => Stream.value(const <Aporte>[]),
            ),
          ],
          child: MaterialApp(
            theme: SigoTheme.lightTheme,
            home: const InvestidorDashboardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Olá, João Pereira'), findsOneWidget);
      expect(find.text('Sem vencimentos ativos'), findsOneWidget);
      expect(find.byType(AporteCountdownCard), findsNothing);
      expect(find.text('Nenhum aporte vinculado ainda'), findsOneWidget);
    });
  });
}
