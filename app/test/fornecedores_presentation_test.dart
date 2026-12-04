import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/src/design_system/sigo_theme.dart';
import 'package:app/src/features/fornecedores/data/fornecedores_repository.dart';
import 'package:app/src/features/fornecedores/domain/fornecedor.dart';
import 'package:app/src/features/fornecedores/presentation/fornecedores_list_screen.dart';
import 'package:app/src/features/fornecedores/presentation/widgets/fornecedor_autocomplete_field.dart';

void main() {
  group('Fornecedor Presentation & Widgets Tests', () {
    final fornecedoresMock = [
      Fornecedor(
        id: 'f1',
        construtoraId: 'c1',
        tipoPessoa: TipoPessoa.juridica,
        documento: '11222333000181',
        razaoSocial: 'Votorantim Cimentos S/A',
        nomeFantasia: 'Votorantim',
        categorias: ['materiais_basicos'],
        status: StatusFornecedor.ativo,
        dadosBancarios: const DadosBancariosFornecedor(
          chavePix: '11222333000181',
          tipoChavePix: 'cnpj',
        ),
      ),
      Fornecedor(
        id: 'f2',
        construtoraId: 'c1',
        tipoPessoa: TipoPessoa.fisica,
        documento: '52998224725',
        razaoSocial: 'João da Silva Pinturas',
        categorias: ['acabamento', 'servicos_empreiteiro'],
        status: StatusFornecedor.ativo,
      ),
    ];

    testWidgets(
      'FornecedorAutocompleteField exibe e seleciona fornecedor corretamente',
      (tester) async {
        Fornecedor? selecionado;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              fornecedoresStreamProvider.overrideWith((ref, arg) {
                return Stream.value(fornecedoresMock);
              }),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(16),
                  child: FornecedorAutocompleteField(
                    construtoraId: 'c1',
                    onSelected: (f) {
                      selecionado = f;
                    },
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Verifica se o campo foi renderizado
        expect(find.byType(TextFormField), findsOneWidget);
        expect(find.text('Fornecedor / Prestador de Serviço'), findsOneWidget);

        // Clica no campo para abrir o autocomplete
        await tester.tap(find.byType(TextFormField));
        await tester.pumpAndSettle();

        // Digita 'Vot'
        await tester.enterText(find.byType(TextFormField), 'Vot');
        await tester.pumpAndSettle();

        // Deve encontrar a opção no dropdown
        expect(find.text('Votorantim'), findsOneWidget);

        // Clica na opção
        await tester.tap(find.text('Votorantim'));
        await tester.pumpAndSettle();

        // Confirma que o callback foi acionado
        expect(selecionado, isNotNull);
        expect(selecionado!.id, 'f1');
        expect(selecionado!.razaoSocial, 'Votorantim Cimentos S/A');
      },
    );

    testWidgets('FornecedorAutocompleteField busca por CPF de pessoa física', (
      tester,
    ) async {
      Fornecedor? selecionado;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            fornecedoresStreamProvider.overrideWith((ref, arg) {
              return Stream.value(fornecedoresMock);
            }),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: FornecedorAutocompleteField(
                  construtoraId: 'c1',
                  onSelected: (f) => selecionado = f,
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Digita parte do CPF
      await tester.enterText(find.byType(TextFormField), '529982');
      await tester.pumpAndSettle();

      expect(find.text('João da Silva Pinturas'), findsOneWidget);

      await tester.tap(find.text('João da Silva Pinturas'));
      await tester.pumpAndSettle();

      expect(selecionado, isNotNull);
      expect(selecionado!.id, 'f2');
      expect(selecionado!.isPessoaJuridica, isFalse);
    });

    for (final entry in {
      'Aurora Light': SigoTheme.lightTheme,
      'Obsidian Dark': SigoTheme.darkTheme,
    }.entries) {
      final modeName = entry.key;
      final theme = entry.value;
      final ext = theme.extension<SigoThemeExtension>()!;

      testWidgets(
        'FornecedoresListScreen aplica tokens, contraste AA e tabularFigures ($modeName)',
        (tester) async {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                fornecedoresStreamProvider.overrideWith((ref, arg) {
                  return Stream.value(fornecedoresMock);
                }),
              ],
              child: MaterialApp(
                theme: theme,
                home: const FornecedoresListScreen(construtoraId: 'c1'),
              ),
            ),
          );

          await tester.pumpAndSettle();

          expect(find.text('Votorantim'), findsOneWidget);
          expect(find.text('ATIVO'), findsAtLeastNWidgets(1));

          final statusText = tester.widget<Text>(find.text('ATIVO').first);
          final statusContainer = tester.widget<Container>(
            find
                .ancestor(
                  of: find.text('ATIVO').first,
                  matching: find.byType(Container),
                )
                .first,
          );
          final box = statusContainer.decoration! as BoxDecoration;
          final compositedBg = Color.alphaBlend(
            box.color!,
            ext.surfaceRaised,
          );
          final ratio = _contrastRatio(statusText.style!.color!, compositedBg);
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason: 'Contraste insuficiente para ATIVO em $modeName',
          );

          final docText = tester.widget<Text>(
            find.text(fornecedoresMock.first.documentoFormatado),
          );
          expect(
            docText.style?.fontFeatures,
            contains(const FontFeature.tabularFigures()),
          );
        },
      );
    }
  });
}

double _contrastRatio(Color foreground, Color background) {
  final effectiveBg = Color.alphaBlend(background, const Color(0xFF000000));
  final l1 = foreground.computeLuminance();
  final l2 = effectiveBg.computeLuminance();
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}
