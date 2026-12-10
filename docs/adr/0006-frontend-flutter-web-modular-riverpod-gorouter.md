# ADR-0006 — Frontend Flutter Web Modular (Firebase Hosting, Riverpod, GoRouter e Cliente OpenAPI)

- **Status:** Aceito
- **Data:** 2026-12-03
- **Requisitos Relacionados:** `RF-MOD-003`, `RF-MOD-004`, `RF-LOC-001`, `RF-LOC-003`, `RF-PER-001`, `RF-PER-005`, `RNF-USA-001`, `RNF-USA-002`, `RNF-USA-003`, `RNF-DIS-002`, `RNF-ARQ-001`, `MOD-CORE`, `MOD-LOC-BR`, `EP-01`

---

## Contexto

O diretório `apps/manager/` contém atualmente um protótipo inicial em Flutter que será remodelado do zero conforme a especificação funcional. Precisamos definir:
- quais plataformas serão alvo oficial no MVP (Release 1);
- como estruturar o projeto Flutter para espelhar a modularidade do produto (`MOD-*`) com degradação graciosa em tempo real;
- como consumir a API REST do `services/api/` sem duplicar modelos manualmente.

## Decisão

1. **Alvo de Distribuição no MVP — Flutter Web no Firebase Hosting:**
   - Na **Release 1 (MVP)**, o alvo oficial de build, homologação e distribuição será **Flutter Web** (renderizador **CanvasKit**, evoluindo para **SkWasm/Wasm** quando suportado por todos os plugins e navegadores alvo), publicado no **Firebase Hosting** (CDN global, HTTPS automático, cabeçalhos estritos de **CSP** contra XSS e integração nativa com o SDK oficial do Firebase Auth/Identity Platform).
   - **CORS, Domínio e Controle de Cache/Service Worker:** o backend Go no Cloud Run habilita CORS exclusivamente para as origens autorizadas do Firebase Hosting (domínio de produção e *preview channels*), evitando o limite de 60s e restrições regionais de *Firebase Hosting Rewrites*. O `firebase.json` configura `Cache-Control: no-cache` para `index.html`, `flutter_bootstrap.js` e `version.json`, evitando clientes presos em bundles antigos incompatíveis com novos contratos OpenAPI.
   - O layout será projetado de forma responsiva (`RNF-USA-001`) e sem acoplamento exclusivo à Web na camada de domínio, permitindo ativar builds **Desktop (Windows/Linux/macOS)** junto com o *OdontoBit Device Bridge* (`MOD-PER` — Release 4) e builds **Mobile (Android/iOS)** nas releases seguintes.
2. **Arquitetura *Feature-First* Espelhando os Módulos (`MOD-*`):**
   ```text
   apps/manager/lib/
   ├── app/                  # Bootstrap, tema, i18n (pt-BR), GoRouter e Shell adaptativo
   ├── core/                 # Auth (Firebase), Entitlements, RBAC, HTTP (Dio), rascunhos locais, widgets base
   ├── generated/            # Cliente REST e DTOs gerados a partir do OpenAPI do services/api
   └── features/
       ├── clinic/           # MOD-CORE (clínica, usuários, perfis, sessões, módulos) — nomeado 'clinic' para não colidir com lib/core/
       ├── patients/         # MOD-PAC
       ├── agenda/           # MOD-AGE
       ├── services/         # MOD-SERV
       ├── clinical/         # MOD-CLIN (anamnese, odontograma, evoluções, orçamentos, documentos)
       ├── financial/        # MOD-FIN (contas, livro caixa, recibos, Carnê-Leão)
       └── reports/          # MOD-REL
   ```
   - *Nota de nomenclatura:* o módulo funcional `MOD-CORE` reside em `lib/features/clinic/` (em contraponto a `internal/modules/core/` no backend — `ADR-0004`) para evitar colisão semântica com a camada técnica compartilhada `lib/core/`.
3. **Gerenciamento de Estado e Navegação Adaptativa:**
   - **Riverpod** para injeção de dependências e estado reativo, com `sessionBootstrapProvider` carregando perfil, `tenant_status`, `country_code`, `locale`, `currency_code`, metadados de localização (`localization` do `CountryPack` ativo — `ADR-0008`), `entitlements` (`MOD-*` ativos) e permissões efetivas (`RBAC`) no login e sempre que invalidado.
   - **GoRouter** com *route guards* declarativos que validam: (1) sessão autenticada, (2) módulo ativo no tenant e (3) permissão RBAC da rota — ocultando menus, abas, botões e cards do dashboard automaticamente quando um módulo é desativado (`RF-MOD-003`).
   - Interceptador **Dio** anexa automaticamente o ID Token (renovando quando próximo da expiração), `X-Session-Id`, `X-Unit-Id` e `If-Match` (em mutações sobre recursos versionados), gera `Idempotency-Key` nas operações críticas e trata respostas padronizadas RFC 9457 (incluindo `401` com redirecionamento ao login, `403 PASSWORD_EXPIRED` com redirecionamento para troca de senha, `403 LEGAL_ACCEPTANCE_REQUIRED` com modal bloqueante de aceite de Termos/DPA para o Administrador ou aviso operacional para não-administradores, `403 PLAN_LIMIT_EXCEEDED` com aviso de cota/upgrade, `403 MODULE_DISABLED` com atualização do estado de entitlements, `403 TENANT_READ_ONLY` com ativação do modo somente leitura preservando consulta/exportação de prontuários, `403 TENANT_SUSPENDED` com tela de assinatura suspensa, `412 CONCURRENT_MODIFICATION` com alerta de conflito e recarga do recurso, e `429 RATE_LIMIT_EXCEEDED` respeitando `Retry-After`).
4. **Integração com OpenAPI 3.1 (`Types-First`) via `swagger_parser`:**
   - Os clientes HTTP (**`Retrofit` sobre `Dio`**) e DTOs imutáveis (**`Freezed`**) em `lib/generated/` serão gerados diretamente a partir do contrato canônico **`docs/api/openapi.yaml` (OpenAPI 3.1)** utilizando **`swagger_parser`** (100% Dart, sem dependência de JVM ou Docker):
     ```bash
     dart run swagger_parser
     dart run build_runner build --delete-conflicting-outputs
     ```
   - Os clientes `Retrofit` recebem a instância compartilhada do `Dio` (com interceptors de Auth/Session/RFC 9457) e são facilmente mockáveis com `mocktail` nos Widget Tests (`ADR-0007`). O `Huma.Downgrade()` para 3.0.3 (`ADR-0004`) permanece apenas como fallback opcional de segurança caso algum *edge case* de schema surja.
5. **Resiliência Local Segura (LGPD) e Internacionalização (`RNF-DIS-002`, `RNF-SEG-003`, `RNF-USA-003`):**
   - Como navegadores **não** oferecem storage persistente criptografado nativo e consultórios frequentemente compartilham estações de trabalho, rascunhos temporários de evolução clínica e formulários longos **não** devem ser salvos em texto claro no `IndexedDB`/`localStorage`. Na Web, rascunhos são mantidos em **`sessionStorage`** (ou cifrados via **WebCrypto AES-GCM** com chave efêmera mantida apenas na sessão/memória + TTL curto), segregados por `tenant_id + user_id`, descartados ao fechar a aba e limpos imediatamente no logout ou bloqueio por inatividade (`RF-CLI-007`).
   - Todas as strings de UI são externalizadas em arquivos `.arb` (`flutter_localizations`, iniciando com `pt_BR` no MVP e estruturado para adicionar novos idiomas como `es`, `en` e `fr` sem refatoração). Toda formatação de data, hora e moeda usa `intl` parametrizado pelo `locale` e `currency_code` do tenant/usuário, e toda máscara/rótulo de documento é dirigida pelos metadados do `CountryPack` (`ADR-0008`, sem referências fixas ao Brasil nas telas).
6. **Seleção de Arquivos Portável (`file_selector`) e Pickers Nativos do Material:**
   - Para seleção de arquivos (logomarcas `PNG`/`JPEG` e anexos de pacientes), a aplicação adota o plugin oficial **`file_selector`**, operando exclusivamente sobre **`XFile`** (`readAsBytes()` / `openRead()`) — **proibido** usar `File(path)` de `dart:io` ou `dart:html` em `core/` e `features/` — enviando o stream/bytes diretamente para a Signed URL do backend e validando tipo/tamanho no cliente (UX) e no servidor (segurança).
   - Para seleção de data, hora e calendário em formulários, utilizam-se os **pickers nativos do Material** (`showDatePicker`, `showTimePicker`, `CalendarDatePicker`), parametrizados pelo `locale` efetivo do `CountryPack`.

## Alternativas Consideradas

- **Opção A — Entregar Web + Desktop + Mobile já na Release 1 (MVP):** descartada por multiplicar o esforço de QA, empacotamento/assinatura de instaladores, revisão em lojas (App Store/Play Store) e contorno de SDK do Firebase Auth em Linux/Windows antes de o produto validar aderência com os primeiros consultórios.
- **Opção B — Bloc/Cubit + GetIt:** excelente alternativa, mas descartada em favor do Riverpod por menor boilerplate na composição de *providers* condicionais a `entitlements` e RBAC e maior facilidade de invalidação reativa global quando um módulo é alternado.
- **Opção C — Escrever clientes HTTP e modelos JSON manualmente:** descartada pelo alto risco de divergência (*drift*) frente à evolução rápida dos 9 épicos do MVP.
- **Opção D — `openapi-generator` (`-g dart-dio`):** descartada no MVP por exigir JVM/Docker no ambiente de desenvolvimento e CI, usar `built_value` verboso por padrão (ou `json_serializable` em beta) e apresentar maior atrito com schemas OpenAPI 3.1 emitidos pelo Huma v2, exigindo artefato intermediário 3.0.3 no dia a dia.

## Consequências

- **Positivas:** entrega mais rápida e contínua via Firebase Hosting (zero instalação nos consultórios piloto), autenticação nativa com Identity Platform, interface 100% aderente aos módulos contratados e tipagem sincronizada com o backend Go.
- **Trade-offs / Atenções:** na Release 4 (`MOD-PER` / sensores de raio-X), será necessário validar a comunicação Web ↔ `localhost` (*OdontoBit Device Bridge*) com certificado/CORS estrito (`RN-DEV-003`) ou habilitar o build Flutter Desktop para as estações de radiologia.
