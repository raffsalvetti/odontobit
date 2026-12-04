# ADR-0006 — Frontend Flutter Web Modular (Firebase Hosting, Riverpod, GoRouter e Cliente OpenAPI)

- **Status:** Aceito
- **Data:** 2026-12-03
- **Requisitos Relacionados:** `RF-MOD-003`, `RF-MOD-004`, `RF-PER-001`, `RF-PER-005`, `RNF-USA-001`, `RNF-USA-002`, `RNF-USA-003`, `RNF-DIS-002`, `RNF-ARQ-001`, `MOD-CORE`, `EP-01`

---

## Contexto

O diretório `apps/manager/` contém atualmente um protótipo inicial em Flutter que será remodelado do zero conforme a especificação funcional. Precisamos definir:
- quais plataformas serão alvo oficial no MVP (Release 1);
- como estruturar o projeto Flutter para espelhar a modularidade do produto (`MOD-*`) com degradação graciosa em tempo real;
- como consumir a API REST do `services/api/` sem duplicar modelos manualmente.

## Decisão

1. **Alvo de Distribuição no MVP — Flutter Web no Firebase Hosting:**
   - Na **Release 1 (MVP)**, o alvo oficial de build, homologação e distribuição será **Flutter Web**, publicado no **Firebase Hosting** (CDN global, HTTPS automático e integração nativa com o SDK oficial do Firebase Auth/Identity Platform).
   - O layout será projetado de forma responsiva (`RNF-USA-001`) e sem acoplamento exclusivo à Web na camada de domínio, permitindo ativar builds **Desktop (Windows/Linux/macOS)** junto com o *OdontoBit Device Bridge* (`MOD-PER` — Release 4) e builds **Mobile (Android/iOS)** nas releases seguintes.
2. **Arquitetura *Feature-First* Espelhando os Módulos (`MOD-*`):**
   ```text
   apps/manager/lib/
   ├── app/                  # Bootstrap, tema, i18n (pt-BR), GoRouter e Shell adaptativo
   ├── core/                 # Auth (Firebase), Entitlements, RBAC, HTTP (Dio), rascunhos locais, widgets base
   ├── generated/            # Cliente REST e DTOs gerados a partir do OpenAPI do services/api
   └── features/
       ├── clinic/           # MOD-CORE (clínica, usuários, perfis, sessões, módulos)
       ├── patients/         # MOD-PAC
       ├── agenda/           # MOD-AGE
       ├── services/         # MOD-SERV
       ├── clinical/         # MOD-CLIN (anamnese, odontograma, evoluções, orçamentos, documentos)
       ├── financial/        # MOD-FIN (contas, livro caixa, recibos, Carnê-Leão)
       └── reports/          # MOD-REL
   ```
3. **Gerenciamento de Estado e Navegação Adaptativa:**
   - **Riverpod** para injeção de dependências e estado reativo, com `sessionBootstrapProvider` carregando perfil, `entitlements` (`MOD-*` ativos) e permissões efetivas (`RBAC`) no login e sempre que invalidado.
   - **GoRouter** com *route guards* declarativos que validam: (1) sessão autenticada, (2) módulo ativo no tenant e (3) permissão RBAC da rota — ocultando menus, abas, botões e cards do dashboard automaticamente quando um módulo é desativado (`RF-MOD-003`).
   - Interceptador **Dio** anexa automaticamente o ID Token (renovando quando próximo da expiração), `X-Session-Id` e `X-Unit-Id`, e trata respostas padronizadas RFC 9457 (incluindo `401` com redirecionamento ao login e `403 MODULE_DISABLED` com atualização do estado de entitlements).
4. **Integração com OpenAPI (`Types-First`):**
   - Os DTOs e cliente HTTP em `lib/generated/` serão gerados a partir do contrato versionado `docs/api/openapi.yaml` (ou de um artefato derivado OpenAPI 3.0.3 via `Huma.Downgrade()` caso o gerador Dart utilizado exija 3.0.3 — conforme `ADR-0004`).
5. **Resiliência Local e Internacionalização (`RNF-DIS-002`, `RNF-USA-003`):**
   - Rascunhos de evolução clínica e formulários longos são persistidos temporariamente em storage local do navegador (IndexedDB / storage seguro por usuário+tenant) até confirmação do servidor, sendo limpos imediatamente no logout ou bloqueio por inatividade.
   - Todas as strings de UI são externalizadas em arquivos `.arb` (`flutter_localizations`, padrão `pt_BR`).

## Alternativas Consideradas

- **Opção A — Entregar Web + Desktop + Mobile já na Release 1 (MVP):** descartada por multiplicar o esforço de QA, empacotamento/assinatura de instaladores, revisão em lojas (App Store/Play Store) e contorno de SDK do Firebase Auth em Linux/Windows antes de o produto validar aderência com os primeiros consultórios.
- **Opção B — Bloc/Cubit + GetIt:** excelente alternativa, mas descartada em favor do Riverpod por menor boilerplate na composição de *providers* condicionais a `entitlements` e RBAC e maior facilidade de invalidação reativa global quando um módulo é alternado.
- **Opção C — Escrever clientes HTTP e modelos JSON manualmente:** descartada pelo alto risco de divergência (*drift*) frente à evolução rápida dos 9 épicos do MVP.

## Consequências

- **Positivas:** entrega mais rápida e contínua via Firebase Hosting (zero instalação nos consultórios piloto), autenticação nativa com Identity Platform, interface 100% aderente aos módulos contratados e tipagem sincronizada com o backend Go.
- **Trade-offs / Atenções:** na Release 4 (`MOD-PER` / sensores de raio-X), será necessário validar a comunicação Web ↔ `localhost` (*OdontoBit Device Bridge*) com certificado/CORS estrito (`RN-DEV-003`) ou habilitar o build Flutter Desktop para as estações de radiologia.
