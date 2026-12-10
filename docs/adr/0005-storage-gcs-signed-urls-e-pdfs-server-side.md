# ADR-0005 — Armazenamento em Cloud Storage (Signed URLs) e Geração Server-Side de PDFs Imutáveis

- **Status:** Aceito
- **Data:** 2026-12-03
- **Requisitos Relacionados:** `RF-CLI-003`, `RN-CLI-001`, `RF-PAC-006`, `RF-PAC-009`, `RF-DOC-001`, `RF-DOC-002`, `RF-DOC-004`, `RF-DOC-005`, `RF-DOC-007`, `RF-DOC-008`, `RF-DOC-009`, `RF-DOC-010`, `RF-FIN-007`, `RF-LOC-001`, `RF-LOC-002`, `RN-LOC-006`, `RNF-SEG-002`, `RNF-LEG-001`, `MOD-CORE`, `MOD-PAC`, `MOD-CLIN`, `MOD-FIN`, `MOD-LOC-BR`, `EP-07`, `US-07-05`

---

## Contexto

O OdontoBit manipula arquivos sensíveis de saúde e documentos com valor médico-legal e fiscal: anexos de pacientes, exames externos, logomarcas, assinaturas digitalizadas e PDFs emitidos (receitas simples e de controle especial 2 vias, atestados, solicitações de exames, declarações, orçamentos e recibos odontológicos). Esses artefatos exigem:
- criptografia em repouso (`RNF-SEG-002`) e isolamento estrito por tenant (`RNF-SEG-001`);
- guarda legal mínima de 20 anos e imutabilidade pós-emissão (`RF-DOC-009`, `RN-CLI-001`, `RNF-LEG-001`);
- preparação limpa para assinatura digital qualificada ICP-Brasil (A1/A3) na Release 2 (`RF-DOC-008`).

## Decisão

1. **Google Cloud Storage (GCS) privado com separação entre bucket operacional e bucket legal WORM:**
   - Buckets privados em `southamerica-east1` com acesso público bloqueado (*Public Access Prevention enforced*), *Uniform Bucket-Level Access* e criptografia em repouso (AES-256 gerenciado pelo Google, com opção de CMEK via Cloud KMS em planos Enterprise):
     - **Bucket operacional (`odontobit-app-<env>`):** armazena branding, avatares, anexos de pacientes e arquivos de exportação (`staging/` para uploads pendentes de confirmação, `tenants/{tenant_id}/branding/`, `tenants/{tenant_id}/patients/{patient_id}/attachments/{attachment_id}`, `tenants/{tenant_id}/exports/` para pacotes ZIP temporários de `patient_exports` — `RF-PAC-009` — e `tenants/{tenant_id}/tax-exports/` para arquivos regulatórios gerados em `tax_exports`), com versionamento e *Lifecycle* de expurgo automático em **24 horas** tanto para objetos órfãos em `staging/` quanto para pacotes temporários em `exports/`.
     - **Bucket legal imutável (`odontobit-legal-<env>`):** armazena exclusivamente PDFs clínicos e recibos oficiais emitidos (`tenants/{tenant_id}/documents/{document_id}.pdf`) com **Object-Level Retention Lock (WORM por objeto)** habilitado no bucket, calculando `retainUntilTime` dinamicamente na gravação a partir de `pack.CompliancePolicy().RetentionYears` do `CountryPack` vigente na emissão (`RN-LOC-006`, `RNF-LEG-001` — mínimo de **20 anos** no `MOD-LOC-BR`, evitando engessamento global de *Bucket Lock* para países com prazos distintos ou restrições de retenção excessiva tipo GDPR). Regras de *Lifecycle* só transicionam objetos para classes mais econômicas (*Nearline*/*Coldline*) após período de maturação adequado (ex.: ≥ 1 a 3 anos), evitando custos de *early deletion* ou latência/tarifa de leitura em reimpressões recentes.
   - **Acesso exclusivo via Signed URLs V4 de curta duração (5 a 15 minutos) e upload em 2 fases (*Presign → Upload → Confirm*):**
     - O cliente nunca possui credenciais diretas do GCS. Antes de emitir uma URL assinada de download ou upload, o backend Go valida tenant, módulo ativo, permissão RBAC (`sigilo clínico` quando aplicável) e registra auditoria.
     - Para **upload** (anexos e logomarcas), o backend assina `Content-Type` e limite de tamanho (`x-goog-content-length-range`) apontando para `staging/{tenant_id}/{upload_id}`. Após o `PUT`, o cliente chama o endpoint de **confirmação**, no qual o backend verifica existência, tamanho, *magic bytes*/MIME real, calcula/valida o `sha256_hash` (`patient_attachments`), move o objeto para o caminho definitivo e persiste os metadados no PostgreSQL.
     - Para logomarcas (`RF-CLI-003`), o MVP aceita exclusivamente imagens raster **`PNG` (`image/png`) e `JPEG` (`image/jpeg`)** até **`2 MiB`**, **não permitindo upload de `SVG`** por usuários finais (eliminando superfície de ataque XSS/XXE/SSRF e dispensando rasterização vetorial no backend). Na confirmação, o backend valida *magic bytes*/MIME real, integridade de decodificação (`image/png`, `image/jpeg` da stdlib Go) e dimensões máximas contra *image bombs*, consumindo a imagem diretamente na geração de PDFs.
2. **Geração Server-Side de PDFs Imutáveis no Backend Go (in-process, determinística, baixa latência e mínimo custo):**
   - Todos os documentos clínicos e recibos oficiais (`RF-DOC-001..010`, `RF-FIN-007`) são renderizados diretamente **em memória (*in-process*) no próprio binário Go** usando biblioteca nativa leve (ex.: **`maroto/v2` sobre `gofpdf`/`go-pdf/fpdf`**) encapsulada atrás da interface `internal/platform/pdf.Renderer`, com fontes TrueType licenciadas embarcadas via `go:embed` e metadados fixados a partir de `issued_at` (`CreationDate` determinístico — exigido pela `ADR-0007`).
   - Essa abordagem elimina *spawn* de subprocessos ou navegadores *headless*, mantendo geração típica em **1–5 ms por PDF**, baixíssimo consumo de RAM/CPU e **custo monetário mínimo no Cloud Run** (mantendo instâncias com 256–512 MiB sem serviços auxiliares).
   - A renderização combina o snapshot dos dados da clínica, do profissional (nome, registro/licença profissional localizada, assinatura) e do paciente no instante da emissão (`RN-CLI-001`), utilizando rótulos, moeda, formatação de documentos (`CountryPack.FormatDocument`), valor por extenso (`AmountSpeller`, quando disponível) e formato de data do `locale` e do `CountryPack` efetivos da unidade/tenant (`ADR-0008`).
   - Ao emitir um documento, a sequência obrigatória é:
     1. Gerar um `verification_code` opaco e criptograficamente aleatório (`crypto/rand`) e montar a URL pública `GET /public/v1/documents/verify/{verificationCode}`.
     2. Renderizar o PDF nos layouts suportados (**A4**, **A5**, **US Letter**, **Half-Letter** ou **papel timbrado** sem cabeçalho, conforme `SupportedPaperSizes()` do `CountryPack` ativo) **já embutindo o QR Code** de verificação e fixando `CreationDate = issued_at` (garantindo reprodutibilidade binária).
     3. Calcular o **hash SHA-256 dos bytes finais** do PDF renderizado (nunca antes de embutir o QR Code).
     4. Gravar o PDF de forma imutável no bucket legal WORM do GCS (`tenants/{tenant_id}/documents/{document_id}.pdf`), registrar metadados + `sha256_hash` + snapshot JSON na tabela imutável (`clinical_documents` ou `financial_receipts`) e inserir o espelho mínimo não-sigiloso (*append-only*) em `document_verifications`.
     5. Reimpressões posteriores devolvem o PDF original arquivado (ou cópia marcada como *2ª via* quando aplicável), sem jamais recompor o documento com dados alterados posteriormente.

## Alternativas Consideradas

- **Opção A — Geração de PDFs no cliente Flutter (`pdf` package) com upload posterior:** descartada porque permite divergência visual entre navegadores/plataformas, abre brecha para adulteração do PDF antes do upload e impede assinatura digital server-side com certificado A1 na Release 2.
- **Opção B — Firebase Storage com Security Rules no cliente:** descartada porque duplicaria regras complexas de RBAC e sigilo odontológico fora do backend Go e dificultaria auditoria centralizada de leitura/download de prontuários (`RF-AUD-005`).
- **Opção C — Headless Chrome / Puppeteer / Gotenberg no Cloud Run:** descartada por exigir containers pesados (> 500 MB), elevado consumo de RAM/CPU por renderização e maior *cold start*, inflando o custo mensal de Cloud Run.
- **Opção D — Typst CLI embarcado no container Go:** alternativa tecnicamente excelente para tipografia complexa, mas mantida apenas como evolução opcional atrás da interface `pdf.Renderer` caso relatórios futuros exijam diagramação editorial avançada; no MVP, a biblioteca Go nativa *in-process* evita *fork/exec* e reduz ainda mais latência e custo de memória.
- **Opção E — Suporte a upload de `SVG` por usuários finais (com rasterização server-side):** descontinuado nas versões iniciais (MVP) porque arquivos SVG arbitrários enviados por usuários finais ampliam a superfície de ataque (XSS, XXE, referências externas, *billion laughs*) e exigem rasterização para consumo no renderizador de PDF. Caso suporte a `SVG` venha a ser reintroduzido em uma release futura, a abordagem arquitetural recomendada é isolamento via **`resvg` CLI** (`exec.CommandContext` com timeout e limites de recurso) combinado ao recorte/processamento de imagem em Go.

## Consequências

- **Positivas:** garantia criptográfica de integridade (SHA-256), fidelidade absoluta aos requisitos médico-legais (`RF-DOC-009`, `RN-CLI-001`), zero credenciais de storage expostas no browser e base pronta para assinatura PAdES/ICP-Brasil na Release 2 e armazenamento DICOM na Release 4 (`MOD-PER`).
- **Trade-offs / Atenções:** o backend assume o custo de CPU/memória para renderização de PDFs (baixo em Go/Cloud Run para documentos clínicos) e precisa incluir as fontes licenciadas necessárias na imagem do container para garantir renderização determinística.
