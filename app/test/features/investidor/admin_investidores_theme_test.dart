import 'dart:math' as math;

import 'package:app/src/common_widgets/sigo_layout.dart';
import 'package:app/src/design_system/sigo_theme.dart';
import 'package:app/src/features/authentication/data/auth_repository.dart';
import 'package:app/src/features/authentication/data/user_repository.dart';
import 'package:app/src/features/investidor/application/investidor_providers.dart';
import 'package:app/src/features/investidor/data/investidor_repository.dart';
import 'package:app/src/features/investidor/domain/investidor_models.dart';
import 'package:app/src/features/investidor/presentation/screens/admin_investidores_screen.dart';
import 'package:app/src/features/investidor/presentation/widgets/auditoria_doc_drawer.dart';
import 'package:app/src/features/investidor/presentation/widgets/cadastrar_investidor_dialog.dart';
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

class _FakeUser extends Fake implements User {
  @override
  final String uid;

  _FakeUser(this.uid);
}

double _contrastRatio(Color foreground, Color background) {
  final effectiveBg = Color.alphaBlend(background, const Color(0xFF000000));
  final l1 = foreground.computeLuminance();
  final l2 = effectiveBg.computeLuminance();
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  for (final entry in {
    'Aurora Light': SigoTheme.lightTheme,
    'Obsidian Dark': SigoTheme.darkTheme,
  }.entries) {
    final modeName = entry.key;
    final theme = entry.value;
    final ext = theme.extension<SigoThemeExtension>()!;

    group('Investidor Admin & Dialogs ($modeName)', () {
      testWidgets(
        'AdminInvestidoresScreen mantém SigoLayout, aplica tokens, tabularFigures e contraste AA',
        (tester) async {
          tester.view.physicalSize = const Size(1366, 900);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          final fakeDb = FakeFirebaseFirestore();
          final now = DateTime.now();

          await fakeDb.collection('investidores').doc('inv1').set({
            'uid': 'inv1',
            'nome': 'Ana Silva',
            'email': 'ana@invest.com',
            'cpf': '111.222.333-44',
            'telefone': '11999990001',
            'status_aprovacao': 'aprovado',
            'docs_pendentes_count': 1,
            'construtora_id': 'c1',
            'lotes_vinculados': ['l1'],
            'created_at': Timestamp.fromDate(now),
            'updated_at': Timestamp.fromDate(now),
          });

          await fakeDb.collection('aportes').doc('ap1').set({
            'id': 'ap1',
            'construtora_id': 'c1',
            'investidor_id': 'inv1',
            'investidor_nome': 'Ana Silva',
            'empreendimento_id': 'emp1',
            'lote_id': 'l1',
            'lote_identificacao': 'Q-01 L-10',
            'valor_aportado': 100000.0,
            'taxa_retorno_percentual': 12.0,
            'lucro_estimado': 12000.0,
            'valor_total_receber': 112000.0,
            'data_inicio': Timestamp.fromDate(
              now.subtract(const Duration(days: 170)),
            ),
            'prazo_meses': 6,
            'data_vencimento': Timestamp.fromDate(
              now.add(const Duration(days: 10)),
            ),
            'status': 'vencendo',
            'created_at': Timestamp.fromDate(now),
          });

          await fakeDb.collection('documentos_investidor').doc('doc1').set({
            'id': 'doc1',
            'construtora_id': 'c1',
            'investidor_id': 'inv1',
            'tipo': 'cnh',
            'nome_arquivo': 'cnh_ana.pdf',
            'storage_path': 'investidores/inv1/cnh_ana.pdf',
            'status': 'em_analise',
            'uploaded_at': Timestamp.fromDate(now),
          });

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                investidorRepositoryProvider.overrideWithValue(
                  InvestidorRepository(fakeDb),
                ),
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
              child: MaterialApp(
                theme: theme,
                home: const AdminInvestidoresScreen(construtoraId: 'c1'),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(SigoLayout), findsOneWidget);

          final kpiCard = tester.widget<Card>(
            find.descendant(
              of: find.byKey(const ValueKey('kpi-total-captado')),
              matching: find.byType(Card),
            ),
          );
          expect(kpiCard.color, ext.surfaceRaised);

          final kpiValue = tester.widget<Text>(
            find.descendant(
              of: find.byKey(const ValueKey('kpi-total-captado')),
              matching: find.textContaining('100.000,00'),
            ),
          );
          expect(
            kpiValue.style?.fontFeatures,
            contains(const FontFeature.tabularFigures()),
          );

          final chipText = tester.widget<Text>(find.text('Aprovado').last);
          final chipContainer = tester.widget<Container>(
            find
                .ancestor(
                  of: find.text('Aprovado').last,
                  matching: find.byType(Container),
                )
                .first,
          );
          final chipBox = chipContainer.decoration! as BoxDecoration;
          final compositedBg = Color.alphaBlend(
            chipBox.color!,
            ext.surfaceRaised,
          );
          expect(
            _contrastRatio(chipText.style!.color!, compositedBg),
            greaterThanOrEqualTo(4.5),
          );
        },
      );

      testWidgets(
        'AuditoriaDocDrawer usa surfaceRaised, surfaceElevated e actionBlue/onAccent',
        (tester) async {
          tester.view.physicalSize = const Size(1280, 800);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          final fakeDb = FakeFirebaseFirestore();
          final now = DateTime(2026, 4, 10, 14, 30);

          await fakeDb.collection('investidores').doc('inv1').set({
            'uid': 'inv1',
            'nome': 'Ana Silva',
            'email': 'ana@invest.com',
            'cpf': '111.222.333-44',
            'telefone': '11999990001',
            'status_aprovacao': 'pendente',
            'docs_pendentes_count': 1,
            'construtora_id': 'c1',
            'lotes_vinculados': const <String>[],
            'created_at': Timestamp.fromDate(now),
            'updated_at': Timestamp.fromDate(now),
          });

          await fakeDb.collection('documentos_investidor').doc('doc1').set({
            'id': 'doc1',
            'construtora_id': 'c1',
            'investidor_id': 'inv1',
            'tipo': 'cnh',
            'nome_arquivo': 'cnh_ana.pdf',
            'storage_path': 'investidores/inv1/cnh_ana.pdf',
            'status': 'em_analise',
            'uploaded_at': Timestamp.fromDate(now),
          });

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                investidorRepositoryProvider.overrideWithValue(
                  InvestidorRepository(fakeDb),
                ),
                authStateChangesProvider.overrideWith(
                  (ref) => Stream<User?>.value(_FakeUser('admin-1')),
                ),
              ],
              child: MaterialApp(
                theme: theme,
                home: Scaffold(
                  body: AuditoriaDocDrawer(
                    construtoraId: 'c1',
                    resolveUrlOverride: (path) async => 'https://cdn.test/$path',
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final drawerMaterial = tester.widget<Material>(
            find
                .descendant(
                  of: find.byType(AuditoriaDocDrawer),
                  matching: find.byType(Material),
                )
                .first,
          );
          expect(drawerMaterial.color, ext.surfaceRaised);

          final aprovarBtnFinder = find.ancestor(
            of: find.text('Aprovar'),
            matching: find.byWidgetPredicate((w) => w is FilledButton),
          );
          final aprovarBtn = tester.widget<FilledButton>(aprovarBtnFinder);
          expect(
            aprovarBtn.style?.backgroundColor?.resolve({}),
            ext.actionBlue,
          );
          expect(
            aprovarBtn.style?.foregroundColor?.resolve({}),
            ext.onAccent,
          );

          final chip = tester.widget<Chip>(find.byType(Chip).first);
          expect(chip.backgroundColor, ext.lotPausedBg);
          final compositedChipBg = Color.alphaBlend(
            chip.backgroundColor!,
            ext.surfaceElevated,
          );
          expect(
            _contrastRatio(chip.labelStyle!.color!, compositedChipBg),
            greaterThanOrEqualTo(4.5),
          );
        },
      );

      testWidgets(
        'Dialogs de investidor aplicam surfaceRaised e tabularFigures',
        (tester) async {
          final fakeDb = FakeFirebaseFirestore();
          final aporte = Aporte(
            id: 'ap1',
            construtoraId: 'c1',
            investidorId: 'inv1',
            investidorNome: 'Ana Silva',
            empreendimentoId: 'emp1',
            loteId: 'l1',
            loteIdentificacao: 'Q-01 L-01',
            valorAportado: 100000,
            taxaRetornoPercentual: 15,
            lucroEstimado: 15000,
            valorTotalReceber: 115000,
            dataInicio: DateTime(2026, 1, 1),
            prazoMeses: 12,
            dataVencimento: DateTime(2027, 1, 1),
            status: StatusAporte.ativo,
            createdAt: DateTime(2026, 1, 1),
          );
          final lote = Lote(
            id: 'l1',
            construtoraId: 'c1',
            loteamentoId: 'emp1',
            quadraId: 'q1',
            name: 'Lote 01',
            createdAt: DateTime(2026, 1, 1),
            updatedAt: DateTime(2026, 1, 1),
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                investidorRepositoryProvider.overrideWithValue(
                  InvestidorRepository(fakeDb),
                ),
                authStateChangesProvider.overrideWith(
                  (ref) => Stream<User?>.value(_FakeUser('admin-1')),
                ),
              ],
              child: MaterialApp(
                theme: theme,
                home: Scaffold(
                  body: Column(
                    children: [
                      Expanded(
                        child: NovoAporteDialog(
                          construtoraId: 'c1',
                          lotesOverride: [lote],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final novoAlert = tester.widget<AlertDialog>(
            find.byType(AlertDialog),
          );
          expect(novoAlert.backgroundColor, ext.surfaceRaised);

          final simCard = tester.widget<Card>(
            find.byKey(const ValueKey('novo_aporte_calculo_card')),
          );
          expect(simCard.color, ext.surfaceElevated);

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                investidorRepositoryProvider.overrideWithValue(
                  InvestidorRepository(fakeDb),
                ),
                authStateChangesProvider.overrideWith(
                  (ref) => Stream<User?>.value(_FakeUser('admin-1')),
                ),
              ],
              child: MaterialApp(
                theme: theme,
                home: Scaffold(
                  body: RenovarAporteDialog(aporte: aporte),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final renovarAlert = tester.widget<AlertDialog>(
            find.byType(AlertDialog),
          );
          expect(renovarAlert.backgroundColor, ext.surfaceRaised);

          final lucroText = tester.widget<Text>(
            find.textContaining('15.000,00').first,
          );
          expect(
            lucroText.style?.fontFeatures,
            contains(const FontFeature.tabularFigures()),
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                investidorRepositoryProvider.overrideWithValue(
                  InvestidorRepository(fakeDb),
                ),
                authStateChangesProvider.overrideWith(
                  (ref) => Stream<User?>.value(_FakeUser('admin-1')),
                ),
              ],
              child: MaterialApp(
                theme: theme,
                home: Scaffold(
                  body: PublicarMarcoDialog(
                    construtoraId: 'c1',
                    lotesOverride: [lote],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final marcoAlert = tester.widget<AlertDialog>(
            find.byType(AlertDialog),
          );
          expect(marcoAlert.backgroundColor, ext.surfaceRaised);

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                investidorRepositoryProvider.overrideWithValue(
                  InvestidorRepository(fakeDb),
                ),
                authStateChangesProvider.overrideWith(
                  (ref) => Stream<User?>.value(_FakeUser('admin-1')),
                ),
              ],
              child: MaterialApp(
                theme: theme,
                home: const Scaffold(
                  body: CadastrarInvestidorDialog(construtoraId: 'c1'),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final cadDialog = tester.widget<Dialog>(find.byType(Dialog));
          expect(cadDialog.backgroundColor, ext.surfaceRaised);
        },
      );
    });
  }
}
