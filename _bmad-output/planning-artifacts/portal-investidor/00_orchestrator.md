# Orchestrator: Portal do Investidor (SIGO - Flutter)
Specs: `_bmad-output/planning-artifacts/portal-investidor/` (`01-spec.md`, `02-stories.md`).
Stack: **100% Dart + Flutter** (`app/lib/src/features/investidor/`), **Riverpod**, **GoRouter** e **Firebase (Firestore, Auth, Storage)**.

## Regras de Execução & Economia de Cota
1. **Roteamento de Modelos:** Use modelo **Pro** apenas para revisar models/regras/providers (`STORY-1.1`); delegue implementação de telas e widgets (`STORY-1.2` a `4.2`) para modelos **Flash**.
2. **Concorrência (Plano Pro):** Execute `STORY-1.1` isolada. Depois, rode **no máximo 2 sub-agentes em paralelo** por vez para preservar o limite de 5h.
3. **Escopo de Leitura:** Instrua cada sub-agente a ler **apenas** `01-spec.md` e os arquivos existentes de referência no Flutter (ex: `app/lib/src/routing/app_router.dart` e `app/lib/src/features/lotes/`), sem varrer o repo inteiro.
4. **Invariantes SIGO (Flutter):**
   - Seguir a arquitetura feature-first já usada em `app/lib/src/features/`.
   - Progresso físico e etapas da obra vêm da coleção `lotes` existente (`visivel_investidor == true`).
   - Isolamento estrito: investidor lê apenas documentos onde `investidor_id == auth.uid`.
   - Design responsivo (Mobile-First para telas `/investidor/*` e Desktop/Web para `/admin/investidores/*`).