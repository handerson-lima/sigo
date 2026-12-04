import 'dart:math' as math;

import 'package:app/src/design_system/sigo_theme.dart';
import 'package:app/src/features/authentication/data/user_repository.dart';
import 'package:app/src/features/construtoras/domain/membro.dart';
import 'package:app/src/features/construtoras/presentation/add_membro_dialog.dart';
import 'package:app/src/features/construtoras/presentation/membros_providers.dart';
import 'package:app/src/features/construtoras/presentation/widgets/atribuir_obra_dialog.dart';
import 'package:app/src/features/construtoras/presentation/widgets/member_row.dart';
import 'package:app/src/features/construtoras/presentation/widgets/obra_vinculo_row.dart';
import 'package:app/src/features/construtoras/presentation/widgets/role_chip.dart';
import 'package:app/src/features/construtoras/presentation/widgets/trocar_cargo_dialog.dart';
import 'package:app/src/features/construtoras/presentation/widgets/trocar_papel_dialog.dart';
import 'package:app/src/features/obras/domain/obra.dart';
import 'package:app/src/features/obras/domain/obra_member.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrastRatio(Color foreground, Color background) {
  final effectiveBg = Color.alphaBlend(background, const Color(0xFF000000));
  final l1 = foreground.computeLuminance();
  final l2 = effectiveBg.computeLuminance();
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('Tema Obsidian/Aurora em construtoras', () {
    for (final entry in {
      'Aurora Light': SigoTheme.lightTheme,
      'Obsidian Dark': SigoTheme.darkTheme,
    }.entries) {
      final modeName = entry.key;
      final theme = entry.value;
      final ext = theme.extension<SigoThemeExtension>()!;

      testWidgets(
        'RoleChip e MemberRow usam tokens e contraste WCAG AA ($modeName)',
        (tester) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Scaffold(
                body: Column(
                  children: [
                    RoleChip.proprietario(),
                    RoleChip.administrador(),
                    RoleChip.operario(),
                    RoleChip.pendente('Operário'),
                    const MemberRow(
                      nome: 'ana@sigo.app',
                      subtitle: 'Proprietário · 2 loteamentos',
                      semanticsLabel: 'ana@sigo.app',
                      papel: PapelChip.proprietario,
                      chipLabel: 'Proprietário',
                    ),
                  ],
                ),
              ),
            ),
          );

          final containers = tester
              .widgetList<Container>(find.byType(Container))
              .where((c) => c.decoration is BoxDecoration)
              .toList();
          expect(containers.length, greaterThanOrEqualTo(4));

          for (final chipText in [
            'Proprietário',
            'Administrador',
            'Operário',
            'Pendente · Operário',
          ]) {
            final textWidget = tester.widget<Text>(find.text(chipText).first);
            final container = tester.widget<Container>(
              find
                  .ancestor(
                    of: find.text(chipText).first,
                    matching: find.byType(Container),
                  )
                  .first,
            );
            final box = container.decoration! as BoxDecoration;
            final compositedBg = Color.alphaBlend(
              box.color!,
              ext.surfaceRaised,
            );
            final ratio = _contrastRatio(
              textWidget.style!.color!,
              compositedBg,
            );
            expect(
              ratio,
              greaterThanOrEqualTo(4.5),
              reason:
                  'Contraste insuficiente para $chipText em $modeName ($ratio)',
            );
          }
        },
      );

      testWidgets(
        'ObraVinculoRow aplica tokens de status com WCAG AA ($modeName)',
        (tester) async {
          final obra = Obra(
            id: 'o1',
            construtoraId: 'c1',
            name: 'Loteamento Aurora',
            createdAt: DateTime(2026, 1, 1),
          );
          final ativo = ObraMember(
            userId: 'u1',
            isAdmin: true,
            modules: const ['diario'],
            joinedAt: DateTime(2026, 1, 1),
            isActive: true,
          );
          final inativo = ObraMember(
            userId: 'u2',
            isAdmin: false,
            modules: const [],
            joinedAt: DateTime(2026, 1, 1),
            isActive: false,
          );

          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Scaffold(
                body: Column(
                  children: [
                    ObraVinculoRow(obra: obra, vinculo: ativo),
                    ObraVinculoRow(obra: obra, vinculo: inativo),
                  ],
                ),
              ),
            ),
          );

          expect(find.text('Ativo'), findsOneWidget);
          expect(find.text('Inativo'), findsOneWidget);

          final ativoText = tester.widget<Text>(find.text('Ativo'));
          final ativoBox =
              tester
                      .widget<Container>(
                        find
                            .ancestor(
                              of: find.text('Ativo'),
                              matching: find.byType(Container),
                            )
                            .first,
                      )
                      .decoration!
                  as BoxDecoration;
          expect(
            _contrastRatio(
              ativoText.style!.color!,
              Color.alphaBlend(ativoBox.color!, ext.surfaceRaised),
            ),
            greaterThanOrEqualTo(4.5),
          );
        },
      );

      testWidgets(
        'Dialogs usam surfaceRaised e botão primário com onAccent ($modeName)',
        (tester) async {
          final membro = Membro(
            uid: 'u1',
            isAdmin: false,
            email: 'u1@sigo.app',
          );
          final obra = Obra(
            id: 'o1',
            construtoraId: 'c1',
            name: 'Loteamento Alpha',
            createdAt: DateTime(2026, 1, 1),
          );

          await tester.pumpWidget(
            ProviderScope(
              key: ValueKey('add-membro-$modeName'),
              overrides: [
                trustedDevProvider.overrideWith((ref) => Stream.value(false)),
                obrasELoteamentosAtivosProvider(
                  'c1',
                ).overrideWith((ref) => Stream.value([obra])),
                obrasVinculadasProvider((
                  construtoraId: 'c1',
                  uid: 'u1',
                )).overrideWith((ref) => []),
              ],
              child: MaterialApp(
                theme: theme,
                home: Scaffold(
                  body: Column(
                    children: [
                      Expanded(child: AddMembroDialog(construtoraId: 'c1')),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final addDialog = tester.widget<AlertDialog>(
            find.byType(AlertDialog),
          );
          expect(addDialog.backgroundColor, ext.surfaceRaised);

          final btnRatio = _contrastRatio(ext.onAccent, ext.actionBlue);
          expect(btnRatio, greaterThanOrEqualTo(ext.isDark ? 4.5 : 4.0));

          await tester.pumpWidget(
            ProviderScope(
              key: ValueKey('atribuir-$modeName'),
              overrides: [
                obrasELoteamentosAtivosProvider(
                  'c1',
                ).overrideWith((ref) => Stream.value([obra])),
                obrasVinculadasProvider((
                  construtoraId: 'c1',
                  uid: 'u1',
                )).overrideWith((ref) => []),
              ],
              child: MaterialApp(
                theme: theme,
                home: AtribuirObraDialog(construtoraId: 'c1', membro: membro),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            tester.widget<Dialog>(find.byType(Dialog)).backgroundColor,
            ext.surfaceRaised,
          );

          await tester.pumpWidget(
            ProviderScope(
              key: ValueKey('cargo-$modeName'),
              child: MaterialApp(
                theme: theme,
                home: const TrocarCargoDialog(
                  construtoraId: 'c1',
                  userId: 'u1',
                  membroIdentificador: 'u1@sigo.app',
                  cargoAtual: 'operario',
                  isDev: false,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            tester.widget<Dialog>(find.byType(Dialog)).backgroundColor,
            ext.surfaceRaised,
          );

          await tester.pumpWidget(
            ProviderScope(
              key: ValueKey('papel-$modeName'),
              child: MaterialApp(
                theme: theme,
                home: const TrocarPapelDialog(
                  construtoraId: 'c1',
                  obraId: 'o1',
                  obraNome: 'Loteamento Alpha',
                  userId: 'u1',
                  membroIdentificador: 'u1@sigo.app',
                  isAdminAtual: false,
                  modulesAtuais: ['diario'],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            tester.widget<Dialog>(find.byType(Dialog)).backgroundColor,
            ext.surfaceRaised,
          );
        },
      );
    }
  });
}
