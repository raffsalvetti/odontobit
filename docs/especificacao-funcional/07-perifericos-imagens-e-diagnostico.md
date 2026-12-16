# 07 — Periféricos Tecnológicos, Imagens e Diagnóstico

**Módulo abrangido:** `MOD-PER` (Opcional — Gestão de Drivers, Periféricos Clínicos e Imagens).

> **Independência Modular:** Este módulo depende apenas de `MOD-PAC` (para vincular imagens capturadas ou importadas à galeria do paciente). As imagens **não precisam** ser associadas a dentes específicos em um odontograma; o operador pode mantê-las de forma livre na galeria do paciente e, opcionalmente, utilizar o mecanismo de marcação de dentes diretamente sobre a imagem, além de atribuir título e texto explicativo. Quando `MOD-CLIN` também estiver ativo, as imagens podem opcionalmente ser referenciadas em evoluções clínicas ou consultadas por dente marcado. Se `MOD-PER` estiver desativado, o sistema segue operando normalmente com upload manual de imagens como anexos.

---

## 1. Arquitetura de Gestão de Drivers e Ponte Local (Device Bridge)

Consultórios odontológicos utilizam equipamentos físicos conectados via USB, rede local ou protocolos médicos específicos (TWAIN, WIA, DICOM, UVC, SDKs proprietários) que navegadores web e sistemas isolados em nuvem não acessam diretamente. Para viabilizar uma experiência fluida e desacoplada, o sistema adota uma arquitetura de **Agente Local de Periféricos (OdontoBit Device Bridge)**.

```mermaid
flowchart LR
    UI["Aplicação OdontoBit<br/>(Desktop / Web)"] <-- "WebSocket / HTTPS Local<br/>(Token Pareado)" --> BRIDGE["OdontoBit Device Bridge<br/>(Serviço Local na Estação)"]
    BRIDGE --> D1["Adaptador TWAIN / WIA<br/>(Sensores Raio-X Intraoral)"]
    BRIDGE --> D2["Adaptador SDK / Plugin<br/>(Fabricantes Específicos)"]
    BRIDGE --> D3["Adaptador DICOM / Watch Folder<br/>(Panorâmico / CBCT / Scanner 3D)"]
    BRIDGE --> D4["Adaptador UVC / HID<br/>(Câmera Intraoral + Pedal)"]
    BRIDGE --> D5["Adaptador Impressão / Leitores<br/>(Térmica ESC/POS, Etiquetas, Código de Barras)"]
    UI -- "Upload Criptografado" --> CLOUD["Backend / Storage Clínico<br/>(Prontuário + DICOM)"]
```

### 1.1. Requisitos Funcionais — Gestão de Drivers e Dispositivos

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-DEV-001` | **Catálogo e Gerenciador de Drivers/Plugins:** Disponibilizar tela centralizada para listar, instalar, habilitar, desabilitar e atualizar **adaptadores/drivers** homologados por categoria de periférico, exibindo versão instalada, compatibilidade de sistema operacional (Windows, Linux, macOS) e status de assinatura/integridade do plugin. | Essencial |
| `RF-DEV-002` | **Cadastro de Estações de Trabalho e Pareamento:** Permitir registrar cada computador de consultório/sala (ex.: *Sala 01 — Estação RX*, *Recepção 01*), vincular à unidade/sala da clínica (`MOD-CORE`) e realizar pareamento seguro com o **OdontoBit Device Bridge** local via código/token temporário. | Essencial |
| `RF-DEV-003` | **Descoberta Automática e Configuração de Periféricos:** Detectar automaticamente dispositivos conectados na estação local (sensores USB, fontes TWAIN/WIA instaladas no SO, câmeras UVC, impressoras e portas seriais/USB) e permitir configurar perfis de captura (resolução, bits de profundidade de cor, orientação padrão, pasta monitorada, IP/AE Title DICOM). | Essencial |
| `RF-DEV-004` | **Monitoramento de Saúde e Diagnóstico (Health Check):** Exibir em tempo real o status de cada periférico da estação (`Online / Pronto`, `Aguardando Disparo`, `Ocupado`, `Offline / Desconectado`, `Erro de Driver`), oferecer rotina de **teste de conectividade/captura simulada** e consultar logs técnicos locais para suporte rápido. | Essencial |
| `RF-DEV-005` | **Calibração e Manutenção de Sensores:** Permitir importar ou executar rotinas de calibração suportadas pelo driver do fabricante (ex.: arquivos de calibração *flat-field* / *gain* de sensores CMOS de raio-X), registrando data da última calibração e associando o dispositivo ao item correspondente no inventário patrimonial (`MOD-EST`, quando ativo). | Importante |
| `RF-DEV-006` | **Isolamento de Falhas (Sandbox de Drivers):** Falhas, travamentos ou desconexões inesperadas de um driver proprietário de terceiro devem ser isolados no processo do adaptador local, **nunca** derrubando a aplicação principal do OdontoBit nem causando perda de dados do prontuário aberto. | Essencial |

---

## 2. Categorias de Periféricos Suportados

| Categoria | Equipamentos Típicos | Protocolos / Interfaces | Caso de Uso Principal |
| :--- | :--- | :--- | :--- |
| **Sensores de Raio-X Intraoral (RVG)** | Sensores digitais CMOS/CCD e scanners de placas de fósforo (ex.: Dabi Atlante/Alliage, Micro Imagem, Carestream, Vatech, Saevo, Woodpecker, Dexis) | TWAIN, WIA, DICOM, SDK nativo encapsulado via plugin | Captura instantânea de radiografias periapicais, interproximais (*bite-wing*) e oclusais diretamente na galeria do paciente, com marcação opcional de dentes e descrição. |
| **Radiologia Extraoral e Tomografia** | Aparelhos panorâmicos, telerradiografia e tomógrafos Cone Beam (CBCT) | DICOM (`C-STORE` / `Modality Worklist`), Pasta Monitorada (*Watch Folder*) | Recebimento automático de exames panorâmicos e volumes DICOM associados ao paciente via ID/CPF. |
| **Câmeras Intraorais** | Câmeras intraorais USB de alta definição | UVC (*USB Video Class*) + botão/pedal HID | Visualização ao vivo (*live preview*) e captura de fotografias intraorais para documentação clínica e comunicação com o paciente. |
| **Scanners Intraorais 3D** | Scanners ópticos intraorais | Pasta Monitorada / API local (arquivos `.STL`, `.PLY`, `.OBJ`) | Vinculação de modelos 3D ao prontuário e envio direto nas Ordens de Serviço de laboratório (`MOD-PROT`). |
| **Impressoras Especializadas** | Impressoras térmicas (58/80mm), impressoras de etiquetas e impressoras A4/A5 | ESC/POS, ZPL/EPL, spooler nativo do SO | Impressão rápida de recibos, comprovantes de agendamento/senhas, receitas A5 e etiquetas de pacotes de esterilização/lotes (`MOD-EST`). |
| **Dispositivos de Apoio** | Leitores de código de barras/QR Code, mesas digitalizadoras de assinatura (*signature pads*), leitores biométricos | HID / SDK local | Leitura ágil de insumos no estoque (`MOD-EST`), assinatura de TCLE/orçamentos (`MOD-CLIN`) e identificação de pacientes/funcionários. |

---

## 3. Captura, Armazenamento e Visualizador Clínico de Imagens (`MOD-PER`)

### 3.1. Requisitos Funcionais

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-IMG-001` | **Captura Direta e Importação de Imagens no Fluxo Clínico:** A partir da ficha do paciente ou da tela de atendimento, permitir acionar o sensor de raio-X ou câmera intraoral em 1 clique — ou importar imagens externas (JPEG, PNG, TIFF, DICOM) — salvando-as diretamente na galeria do paciente com data/hora e categoria opcional (ex.: *Periapical*, *Interproximal*, *Foto Intraoral*, *Panorâmica*), **sem exigir** vinculação obrigatória a dentes de um odontograma. | Essencial |
| `RF-IMG-002` | **Templates de Séries Radiográficas (Mounts):** Disponibilizar gabaritos padronizados opcionais de aquisição sequencial (ex.: *Levantamento Periapical Completo — 14 ou 18 tomadas*, *Série Bite-Wing — 4 tomadas*, *Protocolo Fotográfico Ortodôntico*), avançando automaticamente para o próximo slot após cada disparo do sensor. | Importante |
| `RF-IMG-003` | **Visualizador Odontológico Integrado:** Abrir imagens capturadas por periféricos ou importadas em visualizador dedicado com ferramentas essenciais de diagnóstico: ajuste de **brilho, contraste e gama**, **inversão (negativo)**, **filtros de realce** (nitidez, endodôntico, periodontal, pseudocor), **zoom/pan**, **rotação/espelhamento** e **comparação lado a lado** (ex.: radiografia pré-operatória vs. pós-operatória ou acompanhamento de osseointegração). Recursos gerais de galeria de fotos comuns importadas — pastas multi-nível, favoritos, seleção em massa e montagem comparativa *"Antes & Depois"* — pertencem à galeria base do paciente (`RF-PAC-006` / `MOD-PAC`, sem exigir ativação de `MOD-PER`), integrando-se automaticamente às imagens capturadas quando `MOD-PER` estiver ativo (preservando sempre os originais imutáveis `RF-IMG-005`). | Essencial |
| `RF-IMG-004` | **Ferramentas de Medição Calibrada e Anotação:** Permitir traçar medições lineares (em milímetros, calibradas pelo espaçamento de pixel do sensor DICOM/calibrado — fundamental para odontometria endodôntica e planejamento de implantes), medições angulares, setas, círculos e notas textuais sobre a imagem em **camada não-destrutiva** (ativável/ocultável). | Importante |
| `RF-IMG-005` | **Preservação do Original Imutável (Integridade Diagnóstica):** Armazenar sempre a imagem original bruta (preferencialmente em **DICOM** ou PNG sem perda — 16 bits quando suportado pelo sensor) de forma imutável; ajustes visuais, marcações de dentes e anotações são salvos separadamente como metadados/camadas, permitindo restaurar o original a qualquer momento. | Essencial |
| `RF-IMG-006` | **Exportação e Compartilhamento Clínico:** Permitir exportar imagens individuais ou séries radiográficas montadas em **PDF de laudo/exame** (com cabeçalho da clínica, identificação do paciente/dentista e, quando preenchidos, título, texto explicativo e legenda dos dentes marcados), **JPEG/PNG** ou **DICOM original** (para envio a outros especialistas ou perícias de convênio no `MOD-CONV`). | Essencial |
| `RF-IMG-007` | **Fila Local Resiliente (Offline Buffer):** Caso a conexão com a internet oscile durante a captura no consultório, o Device Bridge deve armazenar a imagem localmente de forma temporária e criptografada, sincronizando automaticamente com o servidor assim que a conexão for restabelecida — evitando repetir exposição do paciente à radiação. | Essencial |
| `RF-IMG-008` | **Marcação Opcional de Dentes, Título e Texto Explicativo:** Disponibilizar, tanto para imagens capturadas por periféricos quanto para imagens importadas: (a) **mecanismo opcional de marcação de dentes na própria imagem**, permitindo ao operador sinalizar um ou mais dentes específicos (via marcadores/pinos posicionáveis diretamente sobre a imagem e/ou tags em numeração FDI) de forma totalmente independente do odontograma; e (b) campos opcionais de **Título** (ex.: *"Radiografia de controle pós-endodontia"*) e **Texto Explicativo / Observações Clínicas**, pesquisáveis na galeria de imagens do paciente e editáveis a qualquer momento por perfis autorizados. | Essencial |

### 3.2. Regras de Negócio de Periféricos e Imagens

- **`RN-DEV-001` (Segurança Radiológica / Proteção contra Perda):** Nenhuma imagem capturada por sensor de raio-X pode ser descartada silenciosamente em caso de falha de rede ou fechamento acidental da tela; capturas não associadas devem ir para uma caixa de "Capturas Pendentes de Vínculo" na estação para associação posterior ao paciente correto.
- **`RN-DEV-002` (Controle de Armazenamento):** O consumo de armazenamento de imagens/exames deve ser contabilizado por tenant conforme cota do plano contratado, com avisos preventivos ao administrador ao atingir 80% e 95% do limite (sem bloquear capturas clínicas emergenciais).
- **`RN-DEV-003` (Segurança da Ponte Local):** O *OdontoBit Device Bridge* deve aceitar conexões exclusivamente da interface de loopback (`127.0.0.1` / `localhost`), autenticadas por token pareado e com validação de origem (*CORS/Origin*) estrita para impedir acesso indevido por páginas externas.
- **`RN-DEV-004` (Desacoplamento do Odontograma e Metadados Opcionais):** Nenhuma imagem — seja capturada por periférico conectado ou importada manualmente — exige vínculo obrigatório a dentes de um odontograma. O vínculo mínimo obrigatório é apenas com o paciente (`MOD-PAC`); a marcação de dentes diretamente na imagem, o título e o texto explicativo são recursos inteiramente opcionais, armazenados de forma não-destrutiva e atualizáveis posteriormente (com registro em log de auditoria).
