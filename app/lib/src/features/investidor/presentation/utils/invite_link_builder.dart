bool _hasHttpOrigin(Uri uri) {
  return uri.hasScheme &&
      (uri.scheme == 'http' || uri.scheme == 'https') &&
      uri.host.isNotEmpty;
}

/// Monta o link público de autocadastro do investidor com `construtoraId`.
String buildInvestidorInviteLink(String construtoraId, {Uri? baseUri}) {
  final trimmed = construtoraId.trim();
  final encoded = Uri.encodeQueryComponent(trimmed);
  final originUri = baseUri ?? Uri.base;
  if (_hasHttpOrigin(originUri)) {
    return '${originUri.origin}/#/investidor/cadastro?construtoraId=$encoded';
  }
  return '/investidor/cadastro?construtoraId=$encoded';
}

/// Monta o link de acesso ao portal de login para compartilhar com investidores.
String buildInvestidorPortalLoginLink({Uri? baseUri}) {
  final originUri = baseUri ?? Uri.base;
  if (_hasHttpOrigin(originUri)) {
    return '${originUri.origin}/#/login';
  }
  return '/login';
}
