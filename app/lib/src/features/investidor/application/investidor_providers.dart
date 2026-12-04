import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../authentication/data/auth_repository.dart';
import '../../etapas/domain/etapa.dart';
import '../../lotes/domain/lote.dart';
import '../data/investidor_repository.dart';
import '../domain/investidor_models.dart';

/// Escopo composto para consultas de lote e etapas da construtora.
typedef LoteInvestidorScope = ({String construtoraId, String loteId});

/// Escopo composto para listagem administrativa de documentos com filtro opcional.
typedef AdminDocumentosScope = ({String construtoraId, StatusDoc? status});

double _round2(double value) {
  final rounded = (value * 100).roundToDouble() / 100;
  return rounded == 0 ? 0.0 : rounded;
}

bool _isAporteVigente(Aporte aporte) =>
    aporte.status == StatusAporte.ativo ||
    aporte.status == StatusAporte.vencendo;

/// Instância principal do [InvestidorRepository].
final investidorRepositoryProvider = Provider<InvestidorRepository>((ref) {
  return InvestidorRepository(FirebaseFirestore.instance);
});

/// Lista pública de construtoras disponíveis para onboarding de investidores.
final construtorasPublicasProvider =
    FutureProvider.autoDispose<List<ConstrutoraPublica>>(
      (ref) =>
          ref.watch(investidorRepositoryProvider).listarConstrutorasPublicas(),
    );

/// Perfil em tempo real do investidor autenticado.
final currentInvestidorProfileProvider = StreamProvider<InvestidorProfile?>((
  ref,
) {
  final repo = ref.watch(investidorRepositoryProvider);
  return ref.watch(authStateChangesProvider).when(
    data: (user) =>
        user == null ? Stream.value(null) : repo.watchInvestidorProfile(user.uid),
    loading: () => const Stream<InvestidorProfile?>.empty(),
    error: Stream<InvestidorProfile?>.error,
  );
});

/// Stream de aportes pertencentes ao investidor autenticado.
final meusAportesProvider = StreamProvider<List<Aporte>>((ref) {
  final repo = ref.watch(investidorRepositoryProvider);
  return ref.watch(authStateChangesProvider).when(
    data: (user) => user == null
        ? Stream.value(const [])
        : repo.watchAportesDoInvestidor(user.uid),
    loading: () => const Stream<List<Aporte>>.empty(),
    error: Stream<List<Aporte>>.error,
  );
});

/// Stream de documentos enviados pelo investidor autenticado.
final meusDocumentosInvestidorProvider =
    StreamProvider<List<DocumentoInvestidor>>((ref) {
      final repo = ref.watch(investidorRepositoryProvider);
      return ref.watch(authStateChangesProvider).when(
        data: (user) => user == null
            ? Stream.value(const [])
            : repo.watchDocumentosDoInvestidor(user.uid),
        loading: () => const Stream<List<DocumentoInvestidor>>.empty(),
        error: Stream<List<DocumentoInvestidor>>.error,
      );
    });

/// Resumo financeiro consolidado dos aportes vigentes do investidor.
final investidorResumoFinanceiroProvider = Provider<InvestidorResumoFinanceiro>(
  (ref) {
    final aportes = ref.watch(meusAportesProvider).value ?? const <Aporte>[];
    final vigentes = aportes.where(_isAporteVigente).toList();
    if (vigentes.isEmpty) return const InvestidorResumoFinanceiro();

    var totalAportado = 0.0;
    var totalLucro = 0.0;
    var totalReceber = 0.0;
    var vencendo30d = 0;
    DateTime? proximoVencimento;

    for (final aporte in vigentes) {
      totalAportado += aporte.valorAportado;
      totalLucro += aporte.lucroEstimado;
      totalReceber += aporte.valorTotalReceber;
      if (aporte.isVencendoEm30Dias()) {
        vencendo30d++;
      }
      if (proximoVencimento == null ||
          aporte.dataVencimento.isBefore(proximoVencimento)) {
        proximoVencimento = aporte.dataVencimento;
      }
    }

    return InvestidorResumoFinanceiro(
      totalAportadoAtivo: _round2(totalAportado),
      lucroEstimadoTotal: _round2(totalLucro),
      totalAReceber: _round2(totalReceber),
      aportesAtivosCount: vigentes.length,
      aportesVencendo30dCount: vencendo30d,
      proximoVencimento: proximoVencimento,
    );
  },
);

/// Stream do documento `lotes/{loteId}` para acompanhamento pelo investidor.
final loteInvestidorProvider = StreamProvider.autoDispose.family<Lote?, String>(
  (ref, loteId) {
    if (loteId.trim().isEmpty) return Stream.value(null);
    return ref
        .watch(investidorRepositoryProvider)
        .watchLoteParaInvestidor(loteId);
  },
);

/// Stream das etapas construtivas de um lote ordenadas por `ordem`.
final etapasLoteInvestidorProvider = StreamProvider.autoDispose
    .family<List<Etapa>, LoteInvestidorScope>((ref, scope) {
      if (scope.construtoraId.trim().isEmpty || scope.loteId.trim().isEmpty) {
        return Stream.value(const []);
      }
      return ref
          .watch(investidorRepositoryProvider)
          .watchEtapasDoLoteParaInvestidor(scope.construtoraId, scope.loteId);
    });

/// Stream dos marcos visíveis para o investidor em um lote.
final marcosLoteInvestidorProvider = StreamProvider.autoDispose
    .family<List<MarcoLoteInvestidor>, LoteInvestidorScope>((ref, scope) {
      if (scope.construtoraId.trim().isEmpty || scope.loteId.trim().isEmpty) {
        return Stream.value(const []);
      }
      return ref
          .watch(investidorRepositoryProvider)
          .watchMarcosDoLote(
            scope.construtoraId,
            scope.loteId,
            apenasVisiveisInvestidor: true,
          );
    });

/// Lista de investidores vinculados a uma construtora (visão admin).
final adminInvestidoresProvider = StreamProvider.autoDispose
    .family<List<InvestidorProfile>, String>((ref, construtoraId) {
      if (construtoraId.trim().isEmpty) return Stream.value(const []);
      return ref
          .watch(investidorRepositoryProvider)
          .watchInvestidoresByConstrutora(construtoraId);
    });

/// Lista de aportes de uma construtora (visão admin).
final adminAportesProvider = StreamProvider.autoDispose
    .family<List<Aporte>, String>((ref, construtoraId) {
      if (construtoraId.trim().isEmpty) return Stream.value(const []);
      return ref
          .watch(investidorRepositoryProvider)
          .watchAportesByConstrutora(construtoraId);
    });

/// Lista de documentos de investidores de uma construtora com filtro opcional.
final adminDocumentosInvestidorProvider = StreamProvider.autoDispose
    .family<List<DocumentoInvestidor>, AdminDocumentosScope>((ref, scope) {
      if (scope.construtoraId.trim().isEmpty) return Stream.value(const []);
      return ref
          .watch(investidorRepositoryProvider)
          .watchDocumentosByConstrutora(
            scope.construtoraId,
            status: scope.status,
          );
    });

/// Stream dos documentos aguardando análise (`status == 'em_analise'`).
final adminDocumentosEmAnaliseProvider = StreamProvider.autoDispose
    .family<List<DocumentoInvestidor>, String>((ref, construtoraId) {
      if (construtoraId.trim().isEmpty) return Stream.value(const []);
      return ref
          .watch(investidorRepositoryProvider)
          .watchDocumentosByConstrutora(
            construtoraId,
            status: StatusDoc.emAnalise,
          );
    });

/// KPIs agregados do Portal do Investidor para o painel administrativo.
final adminInvestidorKpisProvider = Provider.autoDispose
    .family<AdminInvestidorKpis, String>((ref, construtoraId) {
      if (construtoraId.trim().isEmpty) return const AdminInvestidorKpis();

      final investidores =
          ref.watch(adminInvestidoresProvider(construtoraId)).value ??
          const <InvestidorProfile>[];
      final aportes =
          ref.watch(adminAportesProvider(construtoraId)).value ??
          const <Aporte>[];
      final docsEmAnalise =
          ref.watch(adminDocumentosEmAnaliseProvider(construtoraId)).value ??
          const <DocumentoInvestidor>[];

      var totalCaptado = 0.0;
      var totalAPagar = 0.0;
      var vencendo30d = 0;

      for (final aporte in aportes.where(_isAporteVigente)) {
        totalCaptado += aporte.valorAportado;
        totalAPagar += aporte.valorTotalReceber;
        if (aporte.isVencendoEm30Dias()) {
          vencendo30d++;
        }
      }

      var ativos = 0;
      var pendentes = 0;
      for (final inv in investidores) {
        if (inv.statusAprovacao == StatusAprovacao.aprovado) {
          ativos++;
        } else if (inv.statusAprovacao == StatusAprovacao.pendente) {
          pendentes++;
        }
      }

      return AdminInvestidorKpis(
        totalCaptado: _round2(totalCaptado),
        totalAPagar: _round2(totalAPagar),
        investidoresAtivosCount: ativos,
        investidoresPendentesCount: pendentes,
        docsEmAnaliseCount: docsEmAnalise.length,
        aportesVencendo30dCount: vencendo30d,
      );
    });

/// Controller de ações mutáveis do Portal do Investidor (perfil, aportes, docs, marcos).
final investidorActionControllerProvider =
    AsyncNotifierProvider<InvestidorActionController, void>(
      InvestidorActionController.new,
    );

class InvestidorActionController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {
    // Estado inicial ocioso (AsyncData(null)).
  }

  Future<bool> _runGuarded(Future<void> Function() action) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(action);
    if (!ref.mounted) return !result.hasError;
    state = result;
    return !result.hasError;
  }

  Future<bool> criarPerfilInvestidor(InvestidorProfile profile) {
    return _runGuarded(
      () => ref.read(investidorRepositoryProvider).criarPerfilInvestidor(profile),
    );
  }

  Future<CadastroInvestidorAdminResult?> cadastrarInvestidorPeloAdmin({
    required String construtoraId,
    required String nome,
    required String email,
    required String cpf,
    required String telefone,
    StatusAprovacao statusAprovacao = StatusAprovacao.aprovado,
    String? senhaProvisoria,
  }) async {
    state = const AsyncLoading();
    CadastroInvestidorAdminResult? created;
    final result = await AsyncValue.guard(() async {
      created = await ref
          .read(investidorRepositoryProvider)
          .cadastrarInvestidorPeloAdmin(
            construtoraId: construtoraId,
            nome: nome,
            email: email,
            cpf: cpf,
            telefone: telefone,
            statusAprovacao: statusAprovacao,
            senhaProvisoria: senhaProvisoria,
          );
    });
    if (!ref.mounted) {
      return result.hasError ? null : created;
    }
    state = result;
    return result.hasError ? null : created;
  }

  Future<bool> atualizarDadosBancarios({
    required String uid,
    required DadosBancarios dadosBancarios,
  }) {
    return _runGuarded(
      () => ref
          .read(investidorRepositoryProvider)
          .atualizarDadosBancarios(uid, dadosBancarios),
    );
  }

  Future<bool> atualizarPerfilBasico({
    required String uid,
    required String nome,
    required String telefone,
    DadosBancarios? dadosBancarios,
  }) {
    return _runGuarded(
      () => ref
          .read(investidorRepositoryProvider)
          .atualizarPerfilBasico(
            uid,
            nome,
            telefone,
            dadosBancarios: dadosBancarios,
          ),
    );
  }

  Future<bool> atualizarStatusAprovacao({
    required String uid,
    required StatusAprovacao status,
  }) {
    return _runGuarded(
      () => ref
          .read(investidorRepositoryProvider)
          .atualizarStatusAprovacao(uid, status),
    );
  }

  Future<bool> criarAporte({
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
  }) {
    return _runGuarded(
      () => ref.read(investidorRepositoryProvider).criarAporte(
            id: id,
            construtoraId: construtoraId,
            investidorId: investidorId,
            investidorNome: investidorNome,
            empreendimentoId: empreendimentoId,
            loteId: loteId,
            loteIdentificacao: loteIdentificacao,
            valorAportado: valorAportado,
            taxaRetornoPercentual: taxaRetornoPercentual,
            dataInicio: dataInicio,
            prazoMeses: prazoMeses,
            contratoStoragePath: contratoStoragePath,
          ),
    );
  }

  Future<bool> liquidarAporte(String aporteId) {
    return _runGuarded(
      () => ref.read(investidorRepositoryProvider).liquidarAporte(aporteId),
    );
  }

  Future<bool> renovarAporte({
    required String aporteAnteriorId,
    String? novoAporteId,
    double? novoValorAportado,
    double? novaTaxaRetornoPercentual,
    DateTime? novaDataInicio,
    int? novoPrazoMeses,
    String? novoContratoStoragePath,
  }) {
    return _runGuarded(
      () => ref.read(investidorRepositoryProvider).renovarAporte(
            aporteAnteriorId: aporteAnteriorId,
            novoAporteId: novoAporteId,
            novoValorAportado: novoValorAportado,
            novaTaxaRetornoPercentual: novaTaxaRetornoPercentual,
            novaDataInicio: novaDataInicio,
            novoPrazoMeses: novoPrazoMeses,
            novoContratoStoragePath: novoContratoStoragePath,
          ),
    );
  }

  Future<bool> atualizarContratoAporte({
    required String aporteId,
    required String contratoStoragePath,
  }) {
    return _runGuarded(
      () => ref
          .read(investidorRepositoryProvider)
          .atualizarContratoAporte(aporteId, contratoStoragePath),
    );
  }

  Future<bool> enviarDocumentoInvestidor({
    required String construtoraId,
    required String investidorId,
    required TipoDoc tipo,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
    String subfolder = 'documentos',
    StatusDoc status = StatusDoc.emAnalise,
  }) {
    return _runGuarded(() async {
      final repo = ref.read(investidorRepositoryProvider);
      final storagePath = await repo.uploadArquivoInvestidor(
        investidorId: investidorId,
        subfolder: subfolder,
        fileName: fileName,
        bytes: bytes,
        contentType: contentType,
      );
      try {
        await repo.registrarDocumentoInvestidor(
          construtoraId: construtoraId,
          investidorId: investidorId,
          tipo: tipo,
          nomeArquivo: fileName,
          storagePath: storagePath,
          status: status,
        );
      } catch (_) {
        try {
          await repo.deleteArquivoInvestidor(storagePath);
        } catch (_) {
          // Ignora falha no cleanup para preservar o erro original.
        }
        rethrow;
      }
    });
  }

  Future<bool> revisarDocumento({
    required String documentoId,
    required StatusDoc novoStatus,
    required String reviewerUid,
    String? motivoRejeicao,
  }) {
    return _runGuarded(
      () => ref.read(investidorRepositoryProvider).revisarDocumento(
            documentoId,
            novoStatus,
            reviewerUid,
            motivoRejeicao: motivoRejeicao,
          ),
    );
  }

  Future<bool> publicarMarcoLote({
    String? id,
    required String construtoraId,
    required String loteId,
    required String titulo,
    required String descricao,
    required String categoria,
    bool visivelInvestidor = true,
    required DateTime dataEvento,
    required String autorId,
  }) {
    return _runGuarded(
      () => ref.read(investidorRepositoryProvider).publicarMarcoLote(
            id: id,
            construtoraId: construtoraId,
            loteId: loteId,
            titulo: titulo,
            descricao: descricao,
            categoria: categoria,
            visivelInvestidor: visivelInvestidor,
            dataEvento: dataEvento,
            autorId: autorId,
          ),
    );
  }
}
