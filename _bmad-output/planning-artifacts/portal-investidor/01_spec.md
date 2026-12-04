# Spec Técnica: Portal do Investidor (SIGO - Flutter / Dart)

## 1. Estrutura de Pastas da Feature (`app/lib/src/features/investidor/`)
```text
app/lib/src/features/investidor/
├── domain/
│   └── investidor_models.dart        # Models imutáveis (fromFirestore / toMap)
├── data/
│   └── investidor_repository.dart    # Streams e CRUD Firestore + Firebase Storage
├── application/
│   └── investidor_providers.dart     # Providers Riverpod (StreamProvider / AsyncNotifier)
└── presentation/
    ├── screens/
    │   ├── investidor_cadastro_screen.dart
    │   ├── investidor_aguardando_screen.dart
    │   ├── investidor_dashboard_screen.dart
    │   ├── investidor_lote_detalhe_screen.dart
    │   ├── investidor_documentos_screen.dart
    │   ├── investidor_perfil_screen.dart
    │   └── admin_investidores_screen.dart
    └── widgets/
        ├── aporte_countdown_card.dart
        ├── novo_aporte_dialog.dart
        └── auditoria_doc_drawer.dart
```

## 2. Fluxos e Regras de Negócio
- **RBAC & GoRouter:** `role == 'investidor'` vs `role == 'admin' | 'gestor'`. No redirect do `GoRouter`, se o usuário tem `role == 'investidor'` e `status_aprovacao != 'aprovado'`, redirecionar obrigatoriamente para `/investidor/aguardando-aprovacao`.
- **Onboarding:** Cadastro público cria usuário no Firebase Auth + documento em `investidores/{uid}` com `status_aprovacao: 'pendente'`.
- **Financeiro (`aportes`):** Admin vincula `investidor_id` a `lote_id` (coleção `lotes` existente no SIGO), define `valor_aportado`, `taxa_retorno_percentual`, `data_inicio`, `prazo_meses` e anexa PDF do contrato. O repository/model calcula `lucro_estimado`, `valor_total_receber` e `data_vencimento`.
- **Alertas Admin:** Destacar aportes vencendo em `<= 30 dias` (permitir renovar/liquidar) e docs com `status == 'em_analise'` (badge laranja).
- **Obra & Marcos:** `/investidor/lote/:loteId` lê percentual/etapas da coleção `lotes` + stream de `marcos_lote` (`visivel_investidor == true`).
- **Cofre Documental:** Upload via `file_picker` / `image_picker` (CNH, CPF, Certidão Casamento) para Firebase Storage `investidores/{uid}/`. Admin aprova ou rejeita com `motivo_rejeicao`. Investidor edita senha (`FirebaseAuth.instance.currentUser?.updatePassword`) e `dados_bancarios`.

## 3. Models Dart (`domain/investidor_models.dart`)
```dart
enum StatusAprovacao { pendente, aprovado, bloqueado }
enum StatusAporte { ativo, vencendo, liquidado, renovado }
enum TipoDoc { cnh, cpf, certidaoCasamento, contratoAssinado }
enum StatusDoc { pendente, emAnalise, aprovado, rejeitado }

class DadosBancarios {
  final String banco;
  final String agencia;
  final String conta;
  final String tipoConta; // 'corrente' | 'poupanca'
  final String? chavePix;
  final String titularCpf;

  const DadosBancarios({
    required this.banco,
    required this.agencia,
    required this.conta,
    required this.tipoConta,
    this.chavePix,
    required this.titularCpf,
  });

  factory DadosBancarios.fromMap(Map<String, dynamic> map) => DadosBancarios(
        banco: map['banco'] ?? '',
        agencia: map['agencia'] ?? '',
        conta: map['conta'] ?? '',
        tipoConta: map['tipo_conta'] ?? 'corrente',
        chavePix: map['chave_pix'],
        titularCpf: map['titular_cpf'] ?? '',
      );

  Map<String, dynamic> toMap() => {
        'banco': banco,
        'agencia': agencia,
        'conta': conta,
        'tipo_conta': tipoConta,
        if (chavePix != null) 'chave_pix': chavePix,
        'titular_cpf': titularCpf,
      };
}

class InvestidorProfile {
  final String uid;
  final String nome;
  final String email;
  final String cpf;
  final String telefone;
  final StatusAprovacao statusAprovacao;
  final DadosBancarios? dadosBancarios;
  final int docsPendentesCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  const InvestidorProfile({
    required this.uid,
    required this.nome,
    required this.email,
    required this.cpf,
    required this.telefone,
    required this.statusAprovacao,
    this.dadosBancarios,
    this.docsPendentesCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });
}

class Aporte {
  final String id;
  final String investidorId;
  final String investidorNome;
  final String empreendimentoId;
  final String loteId;
  final String loteIdentificacao;
  final double valorAportado;
  final double taxaRetornoPercentual;
  final double lucroEstimado;
  final double valorTotalReceber;
  final DateTime dataInicio;
  final int prazoMeses;
  final DateTime dataVencimento;
  final StatusAporte status;
  final String? contratoStoragePath;
  final DateTime createdAt;

  const Aporte({
    required this.id,
    required this.investidorId,
    required this.investidorNome,
    required this.empreendimentoId,
    required this.loteId,
    required this.loteIdentificacao,
    required this.valorAportado,
    required this.taxaRetornoPercentual,
    required this.lucroEstimado,
    required this.valorTotalReceber,
    required this.dataInicio,
    required this.prazoMeses,
    required this.dataVencimento,
    required this.status,
    this.contratoStoragePath,
    required this.createdAt,
  });
}

class DocumentoInvestidor {
  final String id;
  final String investidorId;
  final TipoDoc tipo;
  final String nomeArquivo;
  final String storagePath;
  final StatusDoc status;
  final String? motivoRejeicao;
  final DateTime uploadedAt;
  final String? reviewedBy;

  const DocumentoInvestidor({
    required this.id,
    required this.investidorId,
    required this.tipo,
    required this.nomeArquivo,
    required this.storagePath,
    required this.status,
    this.motivoRejeicao,
    required this.uploadedAt,
    this.reviewedBy,
  });
}

class MarcoLoteInvestidor {
  final String id;
  final String loteId;
  final String titulo;
  final String descricao;
  final String categoria; // 'obra' | 'burocratico' | 'comercial'
  final bool visivelInvestidor;
  final DateTime dataEvento;
  final String autorId;

  const MarcoLoteInvestidor({
    required this.id,
    required this.loteId,
    required this.titulo,
    required this.descricao,
    required this.categoria,
    required this.visivelInvestidor,
    required this.dataEvento,
    required this.autorId,
  });
}
```

## 4. Security Rules (Mesclar em `firestore.rules` e `storage.rules` existentes)
```javascript
// Firestore (reutilizar helper isAdmin() já existente no firestore.rules do SIGO)
match /investidores/{userId} {
  allow read: if request.auth.uid == userId || isAdmin();
  allow create: if request.auth.uid == userId && request.resource.data.status_aprovacao == 'pendente';
  allow update: if isAdmin() || (
    request.auth.uid == userId &&
    request.resource.data.status_aprovacao == resource.data.status_aprovacao &&
    request.resource.data.cpf == resource.data.cpf
  );
}
match /aportes/{id} {
  allow read: if isAdmin() || resource.data.investidor_id == request.auth.uid;
  allow write: if isAdmin();
}
match /documentos_investidor/{id} {
  allow read: if isAdmin() || resource.data.investidor_id == request.auth.uid;
  allow create: if isAdmin() || (request.resource.data.investidor_id == request.auth.uid && request.resource.data.status == 'em_analise');
  allow update, delete: if isAdmin();
}
match /marcos_lote/{id} {
  allow read: if isAdmin() || (request.auth != null && resource.data.visivel_investidor == true);
  allow write: if isAdmin();
}

// Storage: /investidores/{userId}/{allPaths=**} -> read/write se auth.uid == userId || isAdmin(), limite 10MB.
```