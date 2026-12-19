# Sprint 1 — Sequenciamento de Fatias Executáveis

Esta pasta reúne as fatias da **Sprint 1** do [Backlog MVP](../../mvp/02-backlog-mvp-nucleo-e-clinica.md) (`EP-01` e início de `EP-02`), seguindo o padrão global de execução, Gherkin atômico, ATDD (*Contract → Red → Green*) e validação humana (*HITL*) definido em [docs/sprints/README.md](../README.md).

> Para criar novas fatias desta sprint, utilize o template oficial em [docs/sprints/_template-fatia.md](../_template-fatia.md).

---

## Sequenciamento da Sprint 1

| Ordem | Arquivo | História-Mãe | Branch Sugerida | Status da Spec |
| :-: | :--- | :---: | :--- | :---: |
| 01 | [01-US-01-05a-scaffolding-api-ambiente-local.md](01-US-01-05a-scaffolding-api-ambiente-local.md) | `US-01-05` *(parte `a`)* | `feat/us-01-05a-scaffolding-api-ambiente-local` | Concluída |
| 02 | [02-US-01-06a-country-pack-nucleo.md](02-US-01-06a-country-pack-nucleo.md) | `US-01-06` | `feat/us-01-06a-country-pack-nucleo` | Concluída |
| 03 | [03-US-01-01a-schema-rls-provisionamento-admin-cli.md](03-US-01-01a-schema-rls-provisionamento-admin-cli.md) | `US-01-01` | `feat/us-01-01a-schema-rls-provisionamento` | Concluída |
| 04 | [04-US-02-04a-auth-sessoes-gates-termos.md](04-US-02-04a-auth-sessoes-gates-termos.md) | `US-02-04`, `US-01-01` | `feat/us-02-04a-auth-sessoes-gates` | Concluída |
| 05 | [05-US-01-02a-entitlements-dependencias-limites.md](05-US-01-02a-entitlements-dependencias-limites.md) | `US-01-02` | `feat/us-01-02a-entitlements-limites` | Concluída |
| 06 | [06-US-01-03a-guards-e-shell-flutter-modular.md](06-US-01-03a-guards-e-shell-flutter-modular.md) | `US-01-03` | `feat/us-01-03a-guards-shell-flutter` | Concluída |
| 07 | [07-US-01-06b-alternancia-regional-clinica.md](07-US-01-06b-alternancia-regional-clinica.md) | `US-01-06` | `feat/us-01-06b-alternancia-regional` | Concluída |
| 08 | [08-US-02-01a-perfil-clinica-branding.md](08-US-02-01a-perfil-clinica-branding.md) | `US-02-01` *(parte `a`)* | `feat/us-02-01a-perfil-clinica-branding` | Concluída |
| 09 | [09-US-02-04b-recuperacao-senha.md](09-US-02-04b-recuperacao-senha.md) | `US-02-04` *(critério 4)* | `feat/us-02-04b-recuperacao-senha` | Pronta |

---

## Matriz de Cobertura de Critérios (RTM Anti-Limbo)

Mapeamento obrigatório de **100% dos critérios de aceite (`AC-1..AC-K`)** das 7 histórias alocadas à Sprint 1 no [Backlog MVP](../../mvp/02-backlog-mvp-nucleo-e-clinica.md) e no [Escopo e Roadmap MVP](../../mvp/01-escopo-e-roadmap-mvp.md). Validada deterministicamente por `validar_cobertura_sprint.py --strict`.

| História | Critério | Status | Fatias / Cenários na Sprint | Destino / Observação |
| :---: | :---: | :---: | :--- | :--- |
| `US-01-01` | `AC-1` | `COBERTO` | `03-US-01-01a` (`CA-06`, `CA-09`, `CA-10`, `CA-11`, `CA-18`) | — |
| `US-01-01` | `AC-2` | `COBERTO` | `03-US-01-01a` (`CA-01`, `CA-02`, `CA-04`, `CA-05`, `CA-17`, `CA-19`) | — |
| `US-01-01` | `AC-3` | `COBERTO` | `04-US-02-04a` (`CA-12`, `CA-13`, `CA-14`, `CA-20`, `CA-21`); `06-US-01-03a` (`CA-08`, `CA-09`) | — |
| `US-01-01` | `AC-4` | `COBERTO` | `03-US-01-01a` (`CA-03`); `04-US-02-04a` (`CA-22`, `CA-23`) | — |
| `US-01-02` | `AC-1` | `COBERTO` | `05-US-01-02a` (`CA-01`, `CA-02`, `CA-24`) | — |
| `US-01-02` | `AC-2` | `COBERTO` | `05-US-01-02a` (`CA-03`, `CA-04`) | — |
| `US-01-02` | `AC-3` | `COBERTO` | `05-US-01-02a` (`CA-06`, `CA-07`) | — |
| `US-01-02` | `AC-4` | `COBERTO` | `05-US-01-02a` (`CA-12`, `CA-13`, `CA-14`, `CA-23`) | — |
| `US-01-02` | `AC-5` | `COBERTO` | `05-US-01-02a` (`CA-09`, `CA-10`, `CA-11`, `CA-22`); `08-US-02-01a` (`CA-11`) | — |
| `US-01-02` | `AC-6` | `COBERTO` | `04-US-02-04a` (`CA-21`); `05-US-01-02a` (`CA-19`); `06-US-01-03a` (`CA-11`) | — |
| `US-01-03` | `AC-1` | `COBERTO` | `06-US-01-03a` (`CA-16`, `CA-17`, `CA-18`, `CA-20`) | — |
| `US-01-03` | `AC-2` | `COBERTO` | `04-US-02-04a` (`CA-19`); `05-US-01-02a` (`CA-15`, `CA-17`); `07-US-01-06b` (`CA-11`); `08-US-02-01a` (`CA-14`) | — |
| `US-01-03` | `AC-3` | `PARCIAL` | `06-US-01-03a` (`CA-16`, `CA-17`, `CA-18`, `CA-20`) | Fluxo E2E clínico com `MOD-FIN`/`MOD-SERV` desativados fecha na Sprint 8 (`EP-09` — hardening modular após Sprints 3–6) |
| `US-01-05` | `AC-1` | `COBERTO` | `01-US-01-05a` (`CA-06`, `CA-08`, `CA-12`, `CA-13`, `CA-14`); `03-US-01-01a` (`CA-18`) | — |
| `US-01-05` | `AC-2` | `PARCIAL` | `01-US-01-05a` (`CA-11`, `CA-15`, `CA-16`) | Diferido: `US-01-05b` (Sprint 5 — CD e Cloud Run Job de migrations em staging mínimo GCP) |
| `US-01-05` | `AC-3` | `DIFERIDO` | — | Diferido: `US-01-05c` (Sprint 8 — IaC Produção HA + backups AES-256/PITR) |
| `US-01-05` | `AC-4` | `DIFERIDO` | — | Diferido: `US-01-05c` (Sprint 8 — validação de restauração PITR em staging + `offboarding-export`) |
| `US-01-05` | `AC-5` | `PARCIAL` | `01-US-01-05a` (`CA-01`, `CA-02`, `CA-03`, `CA-07`, `CA-14`); `03-US-01-01a` (`CA-01`, `CA-07`, `CA-08`) | Diferido: `US-01-05b` (Sprint 5 — adaptador `Mailer` Resend + DNS) e `US-01-05c` (Sprint 8 — alertas operacionais `RN-AUD-003`) |
| `US-01-06` | `AC-1` | `PARCIAL` | `02-US-01-06a` (`CA-13`, `CA-14`); `03-US-01-01a` (`CA-01`, `CA-09`, `CA-10`); `07-US-01-06b` (`CA-01`, `CA-02`) | Consumo visual da detecção/escolha inicial pertence a `apps/landing-page/` (`EP-19` — R1.5 Comercial, fora do escopo de `apps/manager/`) |
| `US-01-06` | `AC-2` | `PARCIAL` | `02-US-01-06a` (`CA-01`, `CA-06`, `CA-09`, `CA-10`, `CA-12`) | Capacidades ISP faseadas em Sprint 2 (`US-02-03`), Sprint 3 (`US-02-01b`), Sprint 6 (`EP-06`/`EP-07`) e Sprint 7 (`EP-08`) |
| `US-01-06` | `AC-3` | `COBERTO` | `05-US-01-02a` (`CA-05`); `07-US-01-06b` (`CA-03`, `CA-04`, `CA-05`, `CA-06`, `CA-16`, `CA-17`, `CA-18`, `CA-19`) | — |
| `US-01-06` | `AC-4` | `PARCIAL` | `02-US-01-06a` (`CA-01`, `CA-02`, `CA-03`, `CA-04`, `CA-05`); `07-US-01-06b` (`CA-03`, `CA-04`) | Extensões BR faseadas em Sprint 3 (`EP-05`), Sprint 6 (`EP-07`) e Sprint 7 (`EP-07`, `EP-08`) |
| `US-01-06` | `AC-5` | `PARCIAL` | `02-US-01-06a` (`CA-07`, `CA-08`, `CA-11`); `04-US-02-04a` (`CA-01`, `CA-04`); `06-US-01-03a` (`CA-22`); `07-US-01-06b` (`CA-22`) | Cadastro de pacientes consumindo `PASSPORT`/`FOREIGN_ID` entra na Sprint 3 (`US-03-01`) |
| `US-02-01` | `AC-1` | `COBERTO` | `08-US-02-01a` (`CA-01`, `CA-02`, `CA-03`, `CA-04`, `CA-19`) | — |
| `US-02-01` | `AC-2` | `PARCIAL` | `08-US-02-01a` (`CA-08`, `CA-09`, `CA-10`, `CA-11`, `CA-12`, `CA-18`, `CA-20`, `CA-23`) | Diferido: `US-02-01b` (Sprint 3 — recorte/crop e redimensionamento automático de logomarca) |
| `US-02-01` | `AC-3` | `PARCIAL` | `08-US-02-01a` (`CA-02`, `CA-03`, `CA-05`) | Diferido: `US-02-01b` (Sprint 3 — `PostalLookupProvider` e `GET /api/v1/localization/postal-lookup`) |
| `US-02-01` | `AC-4` | `COBERTO` | `08-US-02-01a` (`CA-07`) | — |
| `US-02-04` | `AC-1` | `COBERTO` | `04-US-02-04a` (`CA-01`, `CA-02`, `CA-03`, `CA-04`, `CA-05`, `CA-06`, `CA-07`, `CA-18`); `06-US-01-03a` (`CA-01`, `CA-02`, `CA-03`) | — |
| `US-02-04` | `AC-2` | `COBERTO` | `04-US-02-04a` (`CA-08`, `CA-09`, `CA-10`, `CA-11`); `06-US-01-03a` (`CA-06`, `CA-07`) | — |
| `US-02-04` | `AC-3` | `COBERTO` | `04-US-02-04a` (`CA-16`, `CA-17`) | — |
| `US-02-04` | `AC-4` | `COBERTO` | `09-US-02-04b` (`CA-01`, `CA-02`, `CA-06`, `CA-07`, `CA-08`, `CA-12`, `CA-13`, `CA-14`, `CA-15`, `CA-16`) | — |
| `US-02-04` | `AC-5` | `COBERTO` | `04-US-02-04a` (`CA-07`); `06-US-01-03a` (`CA-14`, `CA-15`, `CA-23`, `CA-24`) | — |

---

## Diferimentos Formais da Sprint 1 (`US-01-05b`, `US-01-05c`, `US-02-01b` e `US-01-03` AC-3)

- **`US-01-03` AC-3 (suíte E2E clínica completa diferida para a Sprint 8 — Hardening MVP / `EP-09`):** na Sprint 1 (`06-US-01-03a`), a degradação graciosa de UI e API é validada sobre o shell modular, guards e navegação sem os módulos opcionais. A suíte E2E ponta a ponta cobrindo o fluxo completo *Cadastrar Paciente → Agendar → Atender → Finalizar Consulta* com `MOD-FIN` e `MOD-SERV` desativados depende das entregas das Sprints 3 a 6 (`EP-03`, `EP-04`, `EP-06`) e fecha formalmente na **Sprint 8**, conforme registrado em [01-escopo-e-roadmap-mvp.md](../../mvp/01-escopo-e-roadmap-mvp.md) e [02-backlog-mvp-nucleo-e-clinica.md](../../mvp/02-backlog-mvp-nucleo-e-clinica.md).
- **`US-02-01b` (diferido para a Sprint 3 — aliviando a Sprint 2):** para manter a Sprint 1 enxuta, sem I/O externo no `CountryPack` e sem novas dependências de manipulação/recorte de imagem no Flutter neste ciclo (e evitar sobrecarga da Sprint 2), ficam **formalmente diferidos** para a fatia `US-02-01b` na **Sprint 3**:
  - **CA 2 (parte de recorte e redimensionamento automático de logomarca — `RF-CLI-003`):** na `08-US-02-01a` entram o upload seguro em 2 fases (`PNG`/`JPEG` até `2 MiB`, sem `SVG`), pré-visualização, validação de *magic bytes*/decodificação/dimensões/cota (com `logo_size_bytes`/`logo_mono_size_bytes` e expansão de `storage.Client`/`storage/local`); o editor de recorte (*crop*) e redimensionamento automático entram na `US-02-01b`.
  - **CA 3 (parte de preenchimento automático de endereço — `RF-CLI-004`):** `PostalLookupProvider` + endpoint `GET /api/v1/localization/postal-lookup` (CEP + código IBGE no `MOD-LOC-BR`, com stub determinístico em `APP_ENV=local`) entram na `US-02-01b` (enquanto `MetadataSchemaValidator` entra na Sprint 2 em `US-02-03` para `dentist_profiles.country_metadata_json`, já que `clinic_profiles` usa `CountryPack.ValidateClinicMetadata` na Sprint 1).
- **`US-01-05b` (Sprint 5 — Staging Mínimo GCP) e `US-01-05c` (Sprint 8 — Produção HA e Hardening MVP):** para evitar descobrir incompatibilidades reais de GCP apenas na reta final do MVP sem inflar custos nas Sprints 1–4:
  - **`US-01-05b` (Sprint 5):** CD/promoção automatizada via Cloud Run Job de migrations (`AC-2`), staging mínimo GCP (`min-instances=0`, CORS GCS) e adaptador `Mailer` Resend + SPF/DKIM/DMARC (`AC-5` parcial).
  - **`US-01-05c` (Sprint 8):** perfis IaC Produção HA multi-zona + backups AES-256/PITR com RPO ≤ 15 min / RTO ≤ 2h (`AC-3`), drill de restauração validado em staging + `offboarding-export` (`AC-4`) e alertas operacionais de disponibilidade e falhas de auditoria `RN-AUD-003` (`AC-5`), conforme registrado em [01-escopo-e-roadmap-mvp.md](../../mvp/01-escopo-e-roadmap-mvp.md) e [02-backlog-mvp-nucleo-e-clinica.md](../../mvp/02-backlog-mvp-nucleo-e-clinica.md).
