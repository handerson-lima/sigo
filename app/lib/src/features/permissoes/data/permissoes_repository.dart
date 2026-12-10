import 'package:cloud_functions/cloud_functions.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Mensagem exibida quando o dispositivo está sem conexão antes de salvar permissões.
const mensagemSemConexaoPermissoes =
    'Sem conexão. Verifique sua internet e tente novamente.';

/// Traduz códigos de [FirebaseFunctionsException] de `setMemberPermissions` para pt-br.
String traduzirErroSetPermissoes(FirebaseFunctionsException e) {
  switch (e.code) {
    case 'permission-denied':
      return 'Você não tem permissão para alterar estes acessos.';
    case 'failed-precondition':
      return (e.message?.isNotEmpty ?? false)
          ? e.message!
          : 'O membro precisa estar ativo na construtora primeiro.';
    default:
      return (e.message?.isNotEmpty ?? false)
          ? e.message!
          : 'Erro ao salvar permissões.';
  }
}

/// Configuração de permissões de um membro em uma obra específica.
class ObraPermissionPatch {
  final String role;
  final List<String> modules;
  final bool isActive;

  const ObraPermissionPatch({
    required this.role,
    required this.modules,
    this.isActive = true,
  });

  Map<String, dynamic> toJson() => {
    'role': role,
    'modules': modules,
    'isActive': isActive,
  };
}

/// Repositório responsável por gravar permissões via Cloud Function `setMemberPermissions`.
class PermissoesRepository {
  final FirebaseFunctions? _functions;
  final Future<List<ConnectivityResult>> Function() _checkConnectivity;
  final Future<dynamic> Function(Map<String, dynamic> data)?
  callSetPermissions;

  PermissoesRepository(
    this._functions, {
    Future<List<ConnectivityResult>> Function()? checkConnectivity,
    this.callSetPermissions,
  }) : _checkConnectivity = checkConnectivity ?? _defaultCheckConnectivity;

  static Future<List<ConnectivityResult>> _defaultCheckConnectivity() =>
      Connectivity().checkConnectivity();

  /// Salva módulos da organização e/ou módulos por obra em uma transação única.
  Future<void> setMemberPermissions({
    required String construtoraId,
    required String userId,
    List<String>? construtoraModules,
    Map<String, ObraPermissionPatch>? obraPermissions,
  }) async {
    if (!await _temConectividade()) {
      throw Exception(mensagemSemConexaoPermissoes);
    }

    final payload = <String, dynamic>{
      'construtoraId': construtoraId,
      'userId': userId,
      'construtoraModules': ?construtoraModules,
      if (obraPermissions != null && obraPermissions.isNotEmpty)
        'obraPermissions': {
          for (final entry in obraPermissions.entries)
            entry.key: entry.value.toJson(),
        },
    };

    try {
      final call = callSetPermissions;
      if (call != null) {
        await call(payload);
      } else {
        await _functions!.httpsCallable('setMemberPermissions').call(payload);
      }
    } on FirebaseFunctionsException catch (e) {
      throw Exception(traduzirErroSetPermissoes(e));
    } catch (e) {
      if ('$e'.contains('SocketException')) {
        throw Exception(mensagemSemConexaoPermissoes);
      }
      throw Exception('Erro ao salvar permissões: $e');
    }
  }

  Future<bool> _temConectividade() async {
    try {
      final results = await _checkConnectivity();
      return results.any((r) => r != ConnectivityResult.none);
    } catch (_) {
      return true;
    }
  }
}

final permissoesRepositoryProvider = Provider<PermissoesRepository>((ref) {
  return PermissoesRepository(FirebaseFunctions.instance);
});
