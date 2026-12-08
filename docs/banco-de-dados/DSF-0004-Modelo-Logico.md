---
id: DSF-0004
title: "Modelo lógico e relacionamentos"
version: "0.1.0"
status: em-conferencia-documental
category: banco-de-dados
created: 2026-12-04
reviewed: 2026-12-04
---
# DSF Business — Modelo lógico e relacionamentos

ST.01.05.12 — baseline para conferência. Não é DDL nem homologação física. Referências: [Arquitetura](../arquitetura/DSF-0001-Arquitetura-e-Requisitos.md), [Padrões](../desenvolvimento/DSF-0002-Padroes-de-Desenvolvimento.md), [Modelo conceitual](DSF-0003-Modelo-Conceitual.md).

## 1. Convenções

63 entidades: core 16, cadastro 23, organizacional 8, seguranca 12, auditoria 4. Campos marcados como propostas devem ser conferidos antes de congelar DDL; detalhes de segurança e parâmetros não integralmente recuperáveis das decisões anteriores foram explicitamente sinalizados. Tipos lógicos conforme DSF-0002. NN = não nulo; opcional inclui condições de negócio; UUID condicional obrigatório na estratégia Hybrid para entidades operacionais. UUID próprio único quando preenchido (exceto correlação). Versão >=1. Autoria nula somente quando justificada por origem técnica. FKs restritivas por padrão. Índices de FK e consultas são candidatos, não DDL aprovado.

## 2. Dicionário de dados

### `core.implantacao`

**Integridade:** UQ codigo; singleton; situacao 1 pendente,2 implantando,3 validando,4 ativa,5 manutencao,6 suspensa,7 falha.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | NN, UQ quando presente |
| `codigo` | VARCHAR(50) | NN |
| `descricao` | VARCHAR(150) | NN |
| `situacao` | SMALLINT | NN |
| `implantado_em_utc` | Instante UTC | Opcional/condicional |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `core.configuracao_implantacao`

**Integridade:** perfil 1 Standalone,2 Corporate,3 Distributed; estrategia 1 Local,2 Hybrid; 2/3 exigem Hybrid.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `implantacao_id` | BIGINT | NN, PK/FK → `core.implantacao` |
| `perfil_implantacao` | SMALLINT | NN |
| `estrategia_identificacao` | SMALLINT | NN |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `core.capacidade`

**Integridade:** UQ codigo; somente capacidades implementadas.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `codigo` | VARCHAR(50) | NN |
| `nome` | VARCHAR(100) | NN |
| `descricao` | VARCHAR(500) | NN |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `versao` | BIGINT | NN, default 1 |

### `core.implantacao_capacidade`

**Integridade:** UQ implantacao_id,capacidade_id.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `implantacao_id` | BIGINT | NN, FK → `core.implantacao` |
| `capacidade_id` | BIGINT | NN, FK → `core.capacidade` |
| `habilitada` | BOOLEAN | NN, default 0 |
| `habilitada_em_utc` | Instante UTC | Opcional/condicional |
| `habilitada_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `core.modulo`

**Integridade:** UQ codigo; modulos obrigatorios protegidos.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `codigo` | VARCHAR(50) | NN |
| `nome` | VARCHAR(100) | NN |
| `descricao` | VARCHAR(500) | NN |
| `nativo` | BOOLEAN | NN |
| `obrigatorio` | BOOLEAN | NN |
| `permite_web` | BOOLEAN | NN |
| `permite_mobile` | BOOLEAN | NN |
| `ativo` | BOOLEAN | NN |
| `criado_em_utc` | Instante UTC | NN |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `versao` | BIGINT | NN, default 1 |

### `core.modulo_dependencia`

**Integridade:** UQ par; sem ciclos ou autorreferencia.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `modulo_id` | BIGINT | NN, FK → `core.modulo` |
| `modulo_requerido_id` | BIGINT | NN, FK → `core.modulo` |
| `criado_em_utc` | Instante UTC | NN |

### `core.implantacao_modulo`

**Integridade:** UQ par; autorizacao Implantador.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `implantacao_id` | BIGINT | NN, FK → `core.implantacao` |
| `modulo_id` | BIGINT | NN, FK → `core.modulo` |
| `autorizado` | BOOLEAN | NN, default 0 |
| `autorizado_em_utc` | Instante UTC | Opcional/condicional |
| `autorizado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `core.historico_script`

**Integridade:** MI sucesso unico por provedor/codigo; categoria 1 MI 2 SE 3 MT 4 VD; resultado 1 executando 2 sucesso 3 falha 4 cancelado 5 interrompido.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | NN, UQ quando presente |
| `codigo_script` | VARCHAR(7) | NN |
| `categoria` | SMALLINT | NN |
| `provedor` | VARCHAR(20) | NN |
| `descricao` | VARCHAR(250) | NN |
| `checksum` | VARCHAR(64) | NN |
| `versao_aplicacao` | VARCHAR(50) | NN |
| `iniciado_em_utc` | Instante UTC | NN |
| `finalizado_em_utc` | Instante UTC | Opcional/condicional |
| `duracao_ms` | BIGINT | Opcional/condicional |
| `resultado` | SMALLINT | NN |
| `usuario_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `identidade_tecnica` | VARCHAR(150) | Opcional/condicional |
| `historico_atualizacao_id` | BIGINT | Opcional, FK → `core.historico_atualizacao` |
| `correlacao_uuid` | UUID | NN |
| `mensagem_erro` | TEXT | Opcional/condicional |

### `core.historico_atualizacao`

**Integridade:** 1:N scripts; erro sanitizado.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | NN, UQ quando presente |
| `implantacao_id` | BIGINT | NN, FK → `core.implantacao` |
| `versao_anterior` | VARCHAR(50) | Opcional/condicional |
| `versao_nova` | VARCHAR(50) | NN |
| `revisao_banco_anterior` | VARCHAR(7) | Opcional/condicional |
| `revisao_banco_nova` | VARCHAR(7) | Opcional/condicional |
| `build` | VARCHAR(50) | Opcional/condicional |
| `commit_hash` | VARCHAR(64) | Opcional/condicional |
| `iniciada_em_utc` | Instante UTC | NN |
| `finalizada_em_utc` | Instante UTC | Opcional/condicional |
| `usuario_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `identidade_tecnica` | VARCHAR(150) | Opcional/condicional |
| `resultado` | SMALLINT | NN |
| `correlacao_uuid` | UUID | NN |
| `mensagem_erro` | TEXT | Opcional/condicional |

### `core.historico_carga_dados`

**Integridade:** tipo 1 SQL 2 API 3 arquivo 4 rotina; contadores nao negativos; resultado parcial pendente.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | NN, UQ quando presente |
| `implantacao_id` | BIGINT | NN, FK → `core.implantacao` |
| `codigo_carga` | VARCHAR(100) | NN |
| `tipo_carga` | SMALLINT | NN |
| `origem` | VARCHAR(150) | NN |
| `entidade` | VARCHAR(150) | NN |
| `criterios` | TEXT | Opcional/condicional |
| `iniciada_em_utc` | Instante UTC | NN |
| `finalizada_em_utc` | Instante UTC | Opcional/condicional |
| `usuario_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `identidade_tecnica` | VARCHAR(150) | Opcional/condicional |
| `quantidade_processada` | BIGINT | NN, default 0 |
| `quantidade_inserida` | BIGINT | NN, default 0 |
| `quantidade_atualizada` | BIGINT | NN, default 0 |
| `quantidade_ignorada` | BIGINT | NN, default 0 |
| `quantidade_falha` | BIGINT | NN, default 0 |
| `resultado` | SMALLINT | NN |
| `historico_script_id` | BIGINT | Opcional, FK → `core.historico_script` |
| `correlacao_uuid` | UUID | NN |
| `mensagem_erro` | TEXT | Opcional/condicional |

### `core.parametro_categoria`

**Integridade:** UQ codigo; proposta de campos a conferir.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `codigo` | VARCHAR(50) | NN |
| `nome` | VARCHAR(100) | NN |
| `descricao` | VARCHAR(500) | Opcional/condicional |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `core.parametro_definicao`

**Integridade:** UQ codigo; tipo canonico; segredos separados.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `modulo_id` | BIGINT | NN, FK → `core.modulo` |
| `categoria_id` | BIGINT | NN, FK → `core.parametro_categoria` |
| `codigo` | VARCHAR(150) | NN |
| `nome` | VARCHAR(150) | NN |
| `descricao` | TEXT | Opcional/condicional |
| `tipo_dado` | SMALLINT | NN |
| `valor_padrao` | TEXT | Opcional/condicional |
| `valor_minimo` | TEXT | Opcional/condicional |
| `valor_maximo` | TEXT | Opcional/condicional |
| `obrigatorio` | BOOLEAN | NN |
| `sensivel` | BOOLEAN | NN |
| `editavel` | BOOLEAN | NN |
| `exige_reinicio` | BOOLEAN | NN |
| `exige_justificativa` | BOOLEAN | NN |
| `permissao_id` | BIGINT | Opcional, FK → `seguranca.permissao` |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `core.parametro_escopo`

**Integridade:** UQ definicao/escopo; proposta de campos a conferir.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `parametro_definicao_id` | BIGINT | NN, FK → `core.parametro_definicao` |
| `tipo_escopo` | SMALLINT | NN |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `core.parametro_valor`

**Integridade:** UQ por escopo efetivo; validar combinacoes e heranca.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | Opcional/condicional, UQ quando presente |
| `parametro_definicao_id` | BIGINT | NN, FK → `core.parametro_definicao` |
| `tipo_escopo` | SMALLINT | NN |
| `implantacao_id` | BIGINT | NN, FK → `core.implantacao` |
| `organizacao_id` | BIGINT | Opcional, FK → `organizacional.organizacao` |
| `empresa_id` | BIGINT | Opcional, FK → `organizacional.empresa` |
| `estabelecimento_id` | BIGINT | Opcional, FK → `organizacional.estabelecimento` |
| `valor` | TEXT | NN |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `core.parametro_opcao`

**Integridade:** UQ definicao/codigo; proposta de campos a conferir.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `parametro_definicao_id` | BIGINT | NN, FK → `core.parametro_definicao` |
| `codigo` | VARCHAR(50) | NN |
| `descricao` | VARCHAR(150) | NN |
| `ordem` | INTEGER | NN |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `core.preferencia_usuario`

**Integridade:** UQ usuario/definicao; somente preferencias; proposta de campos a conferir.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `usuario_id` | BIGINT | NN, FK → `seguranca.usuario` |
| `parametro_definicao_id` | BIGINT | NN, FK → `core.parametro_definicao` |
| `valor` | TEXT | NN |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `cadastro.pais`

**Integridade:** UQ iso2,iso3; numerico/bacen quando presentes.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `nome` | VARCHAR(150) | NN |
| `iso2` | VARCHAR(2) | NN |
| `iso3` | VARCHAR(3) | NN |
| `iso_numerico` | VARCHAR(3) | Opcional/condicional |
| `bacen` | VARCHAR(4) | Opcional/condicional |
| `telefonico` | VARCHAR(10) | Opcional/condicional |
| `origem_dados` | SMALLINT | NN |
| `fonte_referencia` | VARCHAR(100) | Opcional/condicional |
| `validado_em_utc` | Instante UTC | Opcional/condicional |
| `situacao_validacao` | SMALLINT | NN |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |
| `ativo` | BOOLEAN | NN, default 1 |

### `cadastro.estado`

**Integridade:** UQ pais/id; UQ pais/sigla e pais/codigo quando presentes.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `pais_id` | BIGINT | NN, FK → `cadastro.pais` |
| `nome` | VARCHAR(150) | NN |
| `sigla` | VARCHAR(10) | Opcional/condicional |
| `codigo_oficial` | VARCHAR(30) | Opcional/condicional |
| `origem_dados` | SMALLINT | NN |
| `fonte_referencia` | VARCHAR(100) | Opcional/condicional |
| `validado_em_utc` | Instante UTC | Opcional/condicional |
| `situacao_validacao` | SMALLINT | NN |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |
| `ativo` | BOOLEAN | NN, default 1 |

### `cadastro.cidade`

**Integridade:** FK composta pais/estado; UQ pais/id; codigo oficial por classificacao.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `pais_id` | BIGINT | NN, FK → `cadastro.pais` |
| `estado_id` | BIGINT | Opcional, FK → `cadastro.estado` |
| `nome` | VARCHAR(150) | NN |
| `codigo_oficial` | VARCHAR(30) | Opcional/condicional |
| `origem_dados` | SMALLINT | NN |
| `fonte_referencia` | VARCHAR(100) | Opcional/condicional |
| `validado_em_utc` | Instante UTC | Opcional/condicional |
| `situacao_validacao` | SMALLINT | NN |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |
| `ativo` | BOOLEAN | NN, default 1 |

### `cadastro.pessoa`

**Integridade:** UQ org/codigo e org/id; tipo 1 PF 2 PJ; agregado exclusivo.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | Opcional/condicional, UQ quando presente |
| `organizacao_id` | BIGINT | NN, FK → `organizacional.organizacao` |
| `codigo` | VARCHAR(50) | NN |
| `tipo_pessoa` | SMALLINT | NN |
| `nome_exibicao` | VARCHAR(200) | NN |
| `observacoes` | TEXT | Opcional/condicional |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `cadastro.pessoa_fisica`

**Integridade:** UQ org/cpf presente; FK org/pessoa; versao no pai; data nao futura; privacidade.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `pessoa_id` | BIGINT | NN, PK/FK → `cadastro.pessoa` |
| `organizacao_id` | BIGINT | NN, FK → `organizacional.organizacao` |
| `nome_completo` | VARCHAR(200) | NN |
| `cpf` | VARCHAR(11) | Opcional/condicional |
| `nome_social` | VARCHAR(200) | Opcional/condicional |
| `data_nascimento` | DATE | Opcional/condicional |
| `nacionalidade_pais_id` | BIGINT | Opcional, FK → `cadastro.pais` |
| `identidade_genero_id` | BIGINT | Opcional, FK → `cadastro.identidade_genero` |
| `identidade_genero_autodeclarada` | VARCHAR(100) | Opcional/condicional |

### `cadastro.pessoa_juridica`

**Integridade:** UQ org/cnpj presente; FK org/pessoa; versao no pai.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `pessoa_id` | BIGINT | NN, PK/FK → `cadastro.pessoa` |
| `organizacao_id` | BIGINT | NN, FK → `organizacional.organizacao` |
| `razao_social` | VARCHAR(200) | NN |
| `nome_fantasia` | VARCHAR(200) | Opcional/condicional |
| `cnpj` | VARCHAR(14) | Opcional/condicional |
| `data_abertura` | DATE | Opcional/condicional |
| `natureza_juridica_id` | BIGINT | Opcional, FK → `cadastro.natureza_juridica` |

### `cadastro.pessoa_endereco`

**Integridade:** principal ativo unico por pessoa/tipo; FK pais/cidade.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | Opcional/condicional, UQ quando presente |
| `pessoa_id` | BIGINT | NN, FK → `cadastro.pessoa` |
| `tipo_endereco_id` | BIGINT | NN, FK → `cadastro.tipo_endereco` |
| `pais_id` | BIGINT | NN, FK → `cadastro.pais` |
| `cidade_id` | BIGINT | NN, FK → `cadastro.cidade` |
| `codigo_postal` | VARCHAR(20) | Opcional/condicional |
| `logradouro` | VARCHAR(200) | NN |
| `numero` | VARCHAR(20) | Opcional/condicional |
| `complemento` | VARCHAR(150) | Opcional/condicional |
| `bairro` | VARCHAR(100) | Opcional/condicional |
| `referencia` | VARCHAR(250) | Opcional/condicional |
| `latitude` | DECIMAL(10,7) | Opcional/condicional |
| `longitude` | DECIMAL(10,7) | Opcional/condicional |
| `principal` | BOOLEAN | NN, default 0 |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `cadastro.pessoa_contato`

**Integridade:** validacao por tipo; principal ativo por tipo a confirmar.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | Opcional/condicional, UQ quando presente |
| `pessoa_id` | BIGINT | NN, FK → `cadastro.pessoa` |
| `tipo_contato_id` | BIGINT | NN, FK → `cadastro.tipo_contato` |
| `descricao` | VARCHAR(100) | Opcional/condicional |
| `valor` | VARCHAR(250) | NN |
| `principal` | BOOLEAN | NN, default 0 |
| `verificado_em_utc` | Instante UTC | Opcional/condicional |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `cadastro.pessoa_documento`

**Integridade:** unicidade por estrategia; consistencia geografica e datas.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | Opcional/condicional, UQ quando presente |
| `pessoa_id` | BIGINT | NN, FK → `cadastro.pessoa` |
| `tipo_documento_id` | BIGINT | NN, FK → `cadastro.tipo_documento` |
| `numero` | VARCHAR(50) | NN |
| `orgao_emissor` | VARCHAR(100) | Opcional/condicional |
| `pais_emissor_id` | BIGINT | Opcional, FK → `cadastro.pais` |
| `estado_emissor_id` | BIGINT | Opcional, FK → `cadastro.estado` |
| `cidade_emissora_id` | BIGINT | Opcional, FK → `cadastro.cidade` |
| `data_emissao` | DATE | Opcional/condicional |
| `data_validade` | DATE | Opcional/condicional |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `cadastro.pessoa_relacionamento`

**Integridade:** FKs org/pessoa; sem autorreferencia; evitar duplicidade ativa.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | Opcional/condicional, UQ quando presente |
| `organizacao_id` | BIGINT | NN, FK → `organizacional.organizacao` |
| `pessoa_origem_id` | BIGINT | NN, FK → `cadastro.pessoa` |
| `pessoa_destino_id` | BIGINT | NN, FK → `cadastro.pessoa` |
| `tipo_relacionamento_id` | BIGINT | NN, FK → `cadastro.tipo_relacionamento` |
| `data_inicio` | DATE | Opcional/condicional |
| `data_fim` | DATE | Opcional/condicional |
| `observacoes` | TEXT | Opcional/condicional |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `cadastro.pessoa_papel`

**Integridade:** UQ ativo pessoa/papel/empresa; FKs org; historico.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | Opcional/condicional, UQ quando presente |
| `organizacao_id` | BIGINT | NN, FK → `organizacional.organizacao` |
| `pessoa_id` | BIGINT | NN, FK → `cadastro.pessoa` |
| `papel_pessoa_id` | BIGINT | NN, FK → `cadastro.papel_pessoa` |
| `empresa_id` | BIGINT | NN, FK → `organizacional.empresa` |
| `data_inicio` | DATE | NN |
| `data_fim` | DATE | Opcional/condicional |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `cadastro.pessoa_atividade_economica`

**Integridade:** UQ par ativo; um principal ativo.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | Opcional/condicional, UQ quando presente |
| `pessoa_id` | BIGINT | NN, FK → `cadastro.pessoa` |
| `atividade_economica_id` | BIGINT | NN, FK → `cadastro.atividade_economica` |
| `principal` | BOOLEAN | NN, default 0 |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `cadastro.tipo_endereco`

**Integridade:** catalogo nativo/personalizavel.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | Opcional/condicional, UQ quando presente |
| `organizacao_id` | BIGINT | Opcional, FK → `organizacional.organizacao` |
| `codigo` | VARCHAR(50) | NN |
| `nome` | VARCHAR(100) | NN |
| `descricao` | VARCHAR(500) | Opcional/condicional |
| `nativo` | BOOLEAN | NN |
| `protegido` | BOOLEAN | NN |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `cadastro.tipo_contato`

**Integridade:** 1 texto 2 telefone 3 email 4 URL.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | Opcional/condicional, UQ quando presente |
| `organizacao_id` | BIGINT | Opcional, FK → `organizacional.organizacao` |
| `codigo` | VARCHAR(50) | NN |
| `nome` | VARCHAR(100) | NN |
| `descricao` | VARCHAR(500) | Opcional/condicional |
| `nativo` | BOOLEAN | NN |
| `protegido` | BOOLEAN | NN |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |
| `tipo_validacao` | SMALLINT | NN |
| `permite_verificacao` | BOOLEAN | NN |

### `cadastro.tipo_documento`

**Integridade:** unicidade 1 nenhuma adicional 2 org/tipo 3 pais 4 estado 5 municipio.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | Opcional/condicional, UQ quando presente |
| `organizacao_id` | BIGINT | Opcional, FK → `organizacional.organizacao` |
| `codigo` | VARCHAR(50) | NN |
| `nome` | VARCHAR(100) | NN |
| `descricao` | VARCHAR(500) | Opcional/condicional |
| `nativo` | BOOLEAN | NN |
| `protegido` | BOOLEAN | NN |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |
| `permite_pessoa_fisica` | BOOLEAN | NN |
| `permite_pessoa_juridica` | BOOLEAN | NN |
| `exige_pais_emissor` | BOOLEAN | NN |
| `exige_estado_emissor` | BOOLEAN | NN |
| `exige_orgao_emissor` | BOOLEAN | NN |
| `exige_data_emissao` | BOOLEAN | NN |
| `exige_data_validade` | BOOLEAN | NN |
| `estrategia_validacao` | VARCHAR(50) | NN |
| `estrategia_unicidade` | SMALLINT | NN |

### `cadastro.tipo_relacionamento`

**Integridade:** aplicabilidade 1 PF 2 PJ 3 ambas.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | Opcional/condicional, UQ quando presente |
| `organizacao_id` | BIGINT | Opcional, FK → `organizacional.organizacao` |
| `codigo` | VARCHAR(50) | NN |
| `nome` | VARCHAR(100) | NN |
| `descricao` | VARCHAR(500) | Opcional/condicional |
| `nativo` | BOOLEAN | NN |
| `protegido` | BOOLEAN | NN |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |
| `tipo_pessoa_origem` | SMALLINT | NN |
| `tipo_pessoa_destino` | SMALLINT | NN |
| `simetrico` | BOOLEAN | NN, default 0 |

### `cadastro.papel_pessoa`

**Integridade:** somente nativo protegido; org nula.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | Opcional/condicional, UQ quando presente |
| `organizacao_id` | BIGINT | Opcional, FK → `organizacional.organizacao` |
| `codigo` | VARCHAR(50) | NN |
| `nome` | VARCHAR(100) | NN |
| `descricao` | VARCHAR(500) | Opcional/condicional |
| `nativo` | BOOLEAN | NN |
| `protegido` | BOOLEAN | NN |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |
| `modulo_id` | BIGINT | NN, FK → `core.modulo` |
| `permite_pessoa_fisica` | BOOLEAN | NN |
| `permite_pessoa_juridica` | BOOLEAN | NN |

### `cadastro.unidade_medida`

**Integridade:** precisao 0-4; inteiro se nao fracionavel; sem colisao com nativo.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | Opcional/condicional, UQ quando presente |
| `organizacao_id` | BIGINT | Opcional, FK → `organizacional.organizacao` |
| `codigo` | VARCHAR(10) | NN |
| `descricao` | VARCHAR(100) | NN |
| `simbolo` | VARCHAR(10) | NN |
| `grandeza` | SMALLINT | NN |
| `permite_fracionamento` | BOOLEAN | NN |
| `casas_decimais_maximas` | SMALLINT | NN |
| `nativo` | BOOLEAN | NN |
| `protegido` | BOOLEAN | NN |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `cadastro.moeda`

**Integridade:** UQ ISO; BRL obrigatorio.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `codigo_iso` | VARCHAR(3) | NN |
| `codigo_iso_numerico` | VARCHAR(3) | Opcional/condicional |
| `nome` | VARCHAR(100) | NN |
| `simbolo` | VARCHAR(10) | Opcional/condicional |
| `casas_decimais` | SMALLINT | NN |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `cadastro.atividade_economica`

**Integridade:** UQ pais/classificacao/codigo; sem ciclos; nivel e pais coerentes.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `pais_id` | BIGINT | NN, FK → `cadastro.pais` |
| `atividade_superior_id` | BIGINT | Opcional, FK → `cadastro.atividade_economica` |
| `sistema_classificacao` | VARCHAR(30) | NN |
| `codigo` | VARCHAR(20) | NN |
| `descricao` | VARCHAR(500) | NN |
| `nivel` | SMALLINT | NN |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `cadastro.natureza_juridica`

**Integridade:** UQ pais/codigo.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `pais_id` | BIGINT | NN, FK → `cadastro.pais` |
| `codigo` | VARCHAR(20) | NN |
| `descricao` | VARCHAR(250) | NN |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `cadastro.feriado`

**Integridade:** abrangencia 1 nacional 2 estadual 3 municipal 4 org; tipo 1 oficial 2 facultativo 3 interno.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | Opcional/condicional, UQ quando presente |
| `organizacao_id` | BIGINT | Opcional, FK → `organizacional.organizacao` |
| `pais_id` | BIGINT | NN, FK → `cadastro.pais` |
| `estado_id` | BIGINT | Opcional, FK → `cadastro.estado` |
| `cidade_id` | BIGINT | Opcional, FK → `cadastro.cidade` |
| `data_feriado` | DATE | NN |
| `descricao` | VARCHAR(150) | NN |
| `abrangencia` | SMALLINT | NN |
| `tipo_feriado` | SMALLINT | NN |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `cadastro.identidade_genero`

**Integridade:** UQ codigo; HOMEM,MULHER,NAO_BINARIO,OUTRA_IDENTIDADE,PREFERE_NAO_INFORMAR.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `codigo` | VARCHAR(50) | NN |
| `descricao` | VARCHAR(100) | NN |
| `ordem_exibicao` | INTEGER | NN |
| `ativo` | BOOLEAN | NN |
| `criado_em_utc` | Instante UTC | NN |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `versao` | BIGINT | NN, default 1 |

### `organizacional.organizacao`

**Integridade:** UQ implantacao/codigo; capacidade MULTIORGANIZACAO.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | Opcional/condicional, UQ quando presente |
| `implantacao_id` | BIGINT | NN, FK → `core.implantacao` |
| `codigo` | VARCHAR(50) | NN |
| `nome` | VARCHAR(150) | NN |
| `descricao` | VARCHAR(500) | Opcional/condicional |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `organizacional.empresa`

**Integridade:** UQ org/codigo,org/pessoa,org/id; PJ mesma org.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | Opcional/condicional, UQ quando presente |
| `organizacao_id` | BIGINT | NN, FK → `organizacional.organizacao` |
| `pessoa_id` | BIGINT | NN, FK → `cadastro.pessoa` |
| `codigo` | VARCHAR(50) | NN |
| `nome_exibicao` | VARCHAR(150) | NN |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `organizacional.estabelecimento`

**Integridade:** UQ empresa/codigo,org/pessoa,org/id,empresa/id; matriz unica tipo 1; filial 2; FKs org.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | Opcional/condicional, UQ quando presente |
| `organizacao_id` | BIGINT | NN, FK → `organizacional.organizacao` |
| `empresa_id` | BIGINT | NN, FK → `organizacional.empresa` |
| `pessoa_id` | BIGINT | NN, FK → `cadastro.pessoa` |
| `codigo` | VARCHAR(50) | NN |
| `nome_exibicao` | VARCHAR(150) | NN |
| `tipo_estabelecimento` | SMALLINT | NN |
| `fuso_horario` | VARCHAR(100) | NN |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `organizacional.empresa_modulo`

**Integridade:** UQ par; contratacao e dependencias.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `empresa_id` | BIGINT | NN, FK → `organizacional.empresa` |
| `modulo_id` | BIGINT | NN, FK → `core.modulo` |
| `habilitado` | BOOLEAN | NN, default 0 |
| `habilitado_em_utc` | Instante UTC | Opcional/condicional |
| `habilitado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `organizacional.grupo_compartilhamento`

**Integridade:** UQ org/codigo,org/id.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | Opcional/condicional, UQ quando presente |
| `organizacao_id` | BIGINT | NN, FK → `organizacional.organizacao` |
| `codigo` | VARCHAR(50) | NN |
| `nome` | VARCHAR(150) | NN |
| `descricao` | VARCHAR(500) | Opcional/condicional |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `organizacional.grupo_compartilhamento_membro`

**Integridade:** UQ par ativo; FKs org; preservar periodos.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `organizacao_id` | BIGINT | NN, FK → `organizacional.organizacao` |
| `grupo_compartilhamento_id` | BIGINT | NN, FK → `organizacional.grupo_compartilhamento` |
| `estabelecimento_id` | BIGINT | NN, FK → `organizacional.estabelecimento` |
| `inicio_em_utc` | Instante UTC | NN |
| `fim_em_utc` | Instante UTC | Opcional/condicional |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `organizacional.dominio_compartilhamento`

**Integridade:** UQ codigo; somente implementados.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `modulo_id` | BIGINT | NN, FK → `core.modulo` |
| `codigo` | VARCHAR(50) | NN |
| `nome` | VARCHAR(100) | NN |
| `descricao` | VARCHAR(500) | NN |
| `ativo` | BOOLEAN | NN |
| `criado_em_utc` | Instante UTC | NN |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `versao` | BIGINT | NN, default 1 |

### `organizacional.politica_compartilhamento`

**Integridade:** 1 global publico 2 org 3 empresa 4 estabelecimento 5 grupo; escopo coerente; conflito bloqueia.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | Opcional/condicional, UQ quando presente |
| `organizacao_id` | BIGINT | NN, FK → `organizacional.organizacao` |
| `dominio_compartilhamento_id` | BIGINT | NN, FK → `organizacional.dominio_compartilhamento` |
| `estrategia` | SMALLINT | NN |
| `empresa_id` | BIGINT | Opcional, FK → `organizacional.empresa` |
| `estabelecimento_id` | BIGINT | Opcional, FK → `organizacional.estabelecimento` |
| `grupo_compartilhamento_id` | BIGINT | Opcional, FK → `organizacional.grupo_compartilhamento` |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `seguranca.usuario`

**Integridade:** categorias 1 implantador 2 DSF admin 3 cliente admin 4 convencional; limites 1/1/4; PF obrigatoria convencional; login/escopo a conferir.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | Opcional/condicional, UQ quando presente |
| `organizacao_id` | BIGINT | Opcional, FK → `organizacional.organizacao` |
| `pessoa_id` | BIGINT | Opcional, FK → `cadastro.pessoa` |
| `categoria_usuario` | SMALLINT | NN |
| `login` | VARCHAR(100) | NN |
| `nome_exibicao` | VARCHAR(150) | NN |
| `email_autenticacao` | VARCHAR(250) | Opcional/condicional |
| `senha_hash` | VARCHAR(500) | NN |
| `situacao` | SMALLINT | NN |
| `exigir_troca_senha` | BOOLEAN | NN |
| `senha_alterada_em_utc` | Instante UTC | Opcional/condicional |
| `ultimo_acesso_em_utc` | Instante UTC | Opcional/condicional |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `seguranca.perfil`

**Integridade:** nativos protegidos; custom nunca super.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | Opcional/condicional, UQ quando presente |
| `organizacao_id` | BIGINT | Opcional, FK → `organizacional.organizacao` |
| `codigo` | VARCHAR(50) | NN |
| `nome` | VARCHAR(100) | NN |
| `descricao` | VARCHAR(500) | Opcional/condicional |
| `nativo` | BOOLEAN | NN |
| `protegido` | BOOLEAN | NN |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `seguranca.permissao`

**Integridade:** UQ codigo; privilegios nativos nao delegaveis.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `modulo_id` | BIGINT | NN, FK → `core.modulo` |
| `codigo` | VARCHAR(150) | NN |
| `nome` | VARCHAR(150) | NN |
| `descricao` | VARCHAR(500) | Opcional/condicional |
| `permite_web` | BOOLEAN | NN |
| `permite_mobile` | BOOLEAN | NN |
| `sensivel` | BOOLEAN | NN |
| `delegavel` | BOOLEAN | NN |
| `privilegio_nativo` | BOOLEAN | NN |
| `ativo` | BOOLEAN | NN |

### `seguranca.usuario_perfil`

**Integridade:** UQ por escopo; sem escalada.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `usuario_id` | BIGINT | NN, FK → `seguranca.usuario` |
| `perfil_id` | BIGINT | NN, FK → `seguranca.perfil` |
| `empresa_id` | BIGINT | Opcional, FK → `organizacional.empresa` |
| `estabelecimento_id` | BIGINT | Opcional, FK → `organizacional.estabelecimento` |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `seguranca.perfil_permissao`

**Integridade:** UQ par; proteger privilegio nativo.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `perfil_id` | BIGINT | NN, FK → `seguranca.perfil` |
| `permissao_id` | BIGINT | NN, FK → `seguranca.permissao` |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `seguranca.usuario_empresa`

**Integridade:** UQ par; proposta de campos a conferir.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `usuario_id` | BIGINT | NN, FK → `seguranca.usuario` |
| `empresa_id` | BIGINT | NN, FK → `organizacional.empresa` |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `seguranca.usuario_estabelecimento`

**Integridade:** UQ par; acesso empresa nao implica filial; campos a conferir.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `usuario_id` | BIGINT | NN, FK → `seguranca.usuario` |
| `estabelecimento_id` | BIGINT | NN, FK → `organizacional.estabelecimento` |
| `ativo` | BOOLEAN | NN, default 1 |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `seguranca.usuario_sessao`

**Integridade:** revogacao imediata; limites concorrentes.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | NN, UQ quando presente |
| `usuario_id` | BIGINT | NN, FK → `seguranca.usuario` |
| `dispositivo_id` | BIGINT | NN, FK → `seguranca.usuario_dispositivo` |
| `empresa_id` | BIGINT | Opcional, FK → `organizacional.empresa` |
| `estabelecimento_id` | BIGINT | Opcional, FK → `organizacional.estabelecimento` |
| `canal_acesso` | SMALLINT | NN |
| `endereco_ip` | VARCHAR(45) | Opcional/condicional |
| `user_agent` | VARCHAR(500) | Opcional/condicional |
| `iniciada_em_utc` | Instante UTC | NN |
| `ultima_atividade_em_utc` | Instante UTC | NN |
| `expira_em_utc` | Instante UTC | NN |
| `encerrada_em_utc` | Instante UTC | Opcional/condicional |
| `motivo_encerramento` | SMALLINT | Opcional/condicional |
| `revogada_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

### `seguranca.usuario_dispositivo`

**Integridade:** UQ usuario/identificador; tamanhos candidatos.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | NN, UQ quando presente |
| `usuario_id` | BIGINT | NN, FK → `seguranca.usuario` |
| `identificador_dispositivo` | VARCHAR(150) | NN |
| `nome_dispositivo` | VARCHAR(150) | Opcional/condicional |
| `plataforma` | VARCHAR(50) | NN |
| `canal_acesso` | SMALLINT | NN |
| `confiavel` | BOOLEAN | NN |
| `primeiro_acesso_em_utc` | Instante UTC | NN |
| `ultimo_acesso_em_utc` | Instante UTC | NN |
| `revogado_em_utc` | Instante UTC | Opcional/condicional |
| `ativo` | BOOLEAN | NN |

### `seguranca.usuario_mfa`

**Integridade:** proposta tecnica a conferir; segredo cifrado; MFA privilegiado obrigatorio.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `usuario_id` | BIGINT | NN, FK → `seguranca.usuario` |
| `tipo_fator` | SMALLINT | NN |
| `segredo_protegido` | TEXT | Opcional/condicional |
| `ativo` | BOOLEAN | NN |
| `criado_em_utc` | Instante UTC | NN |
| `confirmado_em_utc` | Instante UTC | Opcional/condicional |
| `revogado_em_utc` | Instante UTC | Opcional/condicional |

### `seguranca.usuario_historico_acesso`

**Integridade:** proposta de campos a conferir; append-only; sem segredos.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `usuario_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `sessao_id` | BIGINT | Opcional, FK → `seguranca.usuario_sessao` |
| `dispositivo_id` | BIGINT | Opcional, FK → `seguranca.usuario_dispositivo` |
| `tipo_evento` | SMALLINT | NN |
| `resultado` | SMALLINT | NN |
| `ocorrido_em_utc` | Instante UTC | NN |
| `endereco_ip` | VARCHAR(45) | Opcional/condicional |
| `correlacao_uuid` | UUID | NN |

### `seguranca.usuario_token`

**Integridade:** proposta tecnica a conferir; hash, rotacao, uso unico e revogacao.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `usuario_id` | BIGINT | NN, FK → `seguranca.usuario` |
| `sessao_id` | BIGINT | Opcional, FK → `seguranca.usuario_sessao` |
| `token_anterior_id` | BIGINT | Opcional, FK → `seguranca.usuario_token` |
| `tipo_token` | SMALLINT | NN |
| `token_hash` | VARBINARY(32) / BYTEA | NN, SHA-256 binario de 32 bytes, unico |
| `criado_em_utc` | Instante UTC | NN |
| `expira_em_utc` | Instante UTC | NN |
| `utilizado_em_utc` | Instante UTC | Opcional/condicional |
| `revogado_em_utc` | Instante UTC | Opcional/condicional |

### `auditoria.evento`

**Integridade:** append-only; registro_id sem FK; origem 1 usuario 2 rotina 3 atualizacao 4 migracao 5 integracao 6 sync 7 SQL 8 implantacao; resultado 1 sucesso 2 falha 3 bloqueado 4 cancelado.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | NN, UQ quando presente |
| `correlacao_uuid` | UUID | NN |
| `implantacao_id` | BIGINT | Opcional, FK → `core.implantacao` |
| `organizacao_id` | BIGINT | Opcional, FK → `organizacional.organizacao` |
| `empresa_id` | BIGINT | Opcional, FK → `organizacional.empresa` |
| `estabelecimento_id` | BIGINT | Opcional, FK → `organizacional.estabelecimento` |
| `usuario_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `sessao_id` | BIGINT | Opcional, FK → `seguranca.usuario_sessao` |
| `dispositivo_id` | BIGINT | Opcional, FK → `seguranca.usuario_dispositivo` |
| `modulo_id` | BIGINT | Opcional, FK → `core.modulo` |
| `tipo_evento_id` | BIGINT | NN, FK → `auditoria.tipo_evento` |
| `origem` | SMALLINT | NN |
| `canal_acesso` | SMALLINT | NN |
| `entidade` | VARCHAR(150) | Opcional/condicional |
| `registro_id` | BIGINT | Opcional/condicional |
| `registro_uuid` | UUID | Opcional/condicional |
| `operacao` | VARCHAR(50) | NN |
| `resultado` | SMALLINT | NN |
| `descricao` | TEXT | Opcional/condicional |
| `justificativa` | TEXT | Opcional/condicional |
| `endereco_ip` | VARCHAR(45) | Opcional/condicional |
| `identidade_tecnica` | VARCHAR(150) | Opcional/condicional |
| `versao_aplicacao` | VARCHAR(50) | Opcional/condicional |
| `ocorrido_em_utc` | Instante UTC | NN |

### `auditoria.evento_detalhe`

**Integridade:** append-only; distinguir nulo/vazio/zero.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `evento_id` | BIGINT | NN, FK → `auditoria.evento` |
| `campo` | VARCHAR(150) | NN |
| `tipo_dado` | SMALLINT | NN |
| `valor_anterior` | TEXT | Opcional/condicional |
| `valor_novo` | TEXT | Opcional/condicional |
| `valor_protegido` | BOOLEAN | NN |
| `ordem` | INTEGER | NN |

### `auditoria.tipo_evento`

**Integridade:** UQ codigo; niveis 1 essencial 2 detalhado 3 integral.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `modulo_id` | BIGINT | NN, FK → `core.modulo` |
| `codigo` | VARCHAR(150) | NN |
| `nome` | VARCHAR(150) | NN |
| `descricao` | VARCHAR(500) | Opcional/condicional |
| `nivel_minimo` | SMALLINT | NN |
| `criticidade` | SMALLINT | NN |
| `obrigatorio` | BOOLEAN | NN |
| `ativo` | BOOLEAN | NN |
| `criado_em_utc` | Instante UTC | NN |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `versao` | BIGINT | NN, default 1 |

### `auditoria.politica_auditoria`

**Integridade:** UQ escopo/evento; nunca abaixo do minimo.

| Campo | Tipo lógico | Nulabilidade / restrição |
|---|---|---|
| `id` | BIGINT | NN, PK, identidade |
| `uuid` | UUID | Opcional/condicional, UQ quando presente |
| `implantacao_id` | BIGINT | NN, FK → `core.implantacao` |
| `organizacao_id` | BIGINT | Opcional, FK → `organizacional.organizacao` |
| `tipo_evento_id` | BIGINT | NN, FK → `auditoria.tipo_evento` |
| `nivel_auditoria` | SMALLINT | NN |
| `criado_em_utc` | Instante UTC | NN |
| `criado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `alterado_em_utc` | Instante UTC | Opcional/condicional |
| `alterado_por_id` | BIGINT | Opcional, FK → `seguranca.usuario` |
| `versao` | BIGINT | NN, default 1 |

## 3. Diagramas ER por schema

Incluem FKs de negócio e autoria do dicionário; restrições compostas e exclusividade de subtipos exigem validações adicionais.

### core
```mermaid
erDiagram
    seguranca_usuario o|--o{ core_implantacao : criado_por_id
    seguranca_usuario o|--o{ core_implantacao : alterado_por_id
    core_implantacao ||--o| core_configuracao_implantacao : implantacao_id
    seguranca_usuario o|--o{ core_configuracao_implantacao : criado_por_id
    seguranca_usuario o|--o{ core_configuracao_implantacao : alterado_por_id
    core_implantacao ||--o{ core_implantacao_capacidade : implantacao_id
    core_capacidade ||--o{ core_implantacao_capacidade : capacidade_id
    seguranca_usuario o|--o{ core_implantacao_capacidade : habilitada_por_id
    seguranca_usuario o|--o{ core_implantacao_capacidade : criado_por_id
    seguranca_usuario o|--o{ core_implantacao_capacidade : alterado_por_id
    core_modulo ||--o{ core_modulo_dependencia : modulo_id
    core_modulo ||--o{ core_modulo_dependencia : modulo_requerido_id
    core_implantacao ||--o{ core_implantacao_modulo : implantacao_id
    core_modulo ||--o{ core_implantacao_modulo : modulo_id
    seguranca_usuario o|--o{ core_implantacao_modulo : autorizado_por_id
    seguranca_usuario o|--o{ core_implantacao_modulo : criado_por_id
    seguranca_usuario o|--o{ core_implantacao_modulo : alterado_por_id
    seguranca_usuario o|--o{ core_historico_script : usuario_id
    core_historico_atualizacao o|--o{ core_historico_script : historico_atualizacao_id
    core_implantacao ||--o{ core_historico_atualizacao : implantacao_id
    seguranca_usuario o|--o{ core_historico_atualizacao : usuario_id
    core_implantacao ||--o{ core_historico_carga_dados : implantacao_id
    seguranca_usuario o|--o{ core_historico_carga_dados : usuario_id
    core_historico_script o|--o{ core_historico_carga_dados : historico_script_id
    seguranca_usuario o|--o{ core_parametro_categoria : criado_por_id
    seguranca_usuario o|--o{ core_parametro_categoria : alterado_por_id
    core_modulo ||--o{ core_parametro_definicao : modulo_id
    core_parametro_categoria ||--o{ core_parametro_definicao : categoria_id
    seguranca_permissao o|--o{ core_parametro_definicao : permissao_id
    seguranca_usuario o|--o{ core_parametro_definicao : criado_por_id
    seguranca_usuario o|--o{ core_parametro_definicao : alterado_por_id
    core_parametro_definicao ||--o{ core_parametro_escopo : parametro_definicao_id
    seguranca_usuario o|--o{ core_parametro_escopo : criado_por_id
    seguranca_usuario o|--o{ core_parametro_escopo : alterado_por_id
    core_parametro_definicao ||--o{ core_parametro_valor : parametro_definicao_id
    core_implantacao ||--o{ core_parametro_valor : implantacao_id
    organizacional_organizacao o|--o{ core_parametro_valor : organizacao_id
    organizacional_empresa o|--o{ core_parametro_valor : empresa_id
    organizacional_estabelecimento o|--o{ core_parametro_valor : estabelecimento_id
    seguranca_usuario o|--o{ core_parametro_valor : criado_por_id
    seguranca_usuario o|--o{ core_parametro_valor : alterado_por_id
    core_parametro_definicao ||--o{ core_parametro_opcao : parametro_definicao_id
    seguranca_usuario o|--o{ core_parametro_opcao : criado_por_id
    seguranca_usuario o|--o{ core_parametro_opcao : alterado_por_id
    seguranca_usuario ||--o{ core_preferencia_usuario : usuario_id
    core_parametro_definicao ||--o{ core_preferencia_usuario : parametro_definicao_id
    seguranca_usuario o|--o{ core_preferencia_usuario : criado_por_id
    seguranca_usuario o|--o{ core_preferencia_usuario : alterado_por_id
```

### cadastro
```mermaid
erDiagram
    seguranca_usuario o|--o{ cadastro_pais : criado_por_id
    seguranca_usuario o|--o{ cadastro_pais : alterado_por_id
    cadastro_pais ||--o{ cadastro_estado : pais_id
    seguranca_usuario o|--o{ cadastro_estado : criado_por_id
    seguranca_usuario o|--o{ cadastro_estado : alterado_por_id
    cadastro_pais ||--o{ cadastro_cidade : pais_id
    cadastro_estado o|--o{ cadastro_cidade : estado_id
    seguranca_usuario o|--o{ cadastro_cidade : criado_por_id
    seguranca_usuario o|--o{ cadastro_cidade : alterado_por_id
    organizacional_organizacao ||--o{ cadastro_pessoa : organizacao_id
    seguranca_usuario o|--o{ cadastro_pessoa : criado_por_id
    seguranca_usuario o|--o{ cadastro_pessoa : alterado_por_id
    cadastro_pessoa ||--o| cadastro_pessoa_fisica : pessoa_id
    organizacional_organizacao ||--o{ cadastro_pessoa_fisica : organizacao_id
    cadastro_pais o|--o{ cadastro_pessoa_fisica : nacionalidade_pais_id
    cadastro_identidade_genero o|--o{ cadastro_pessoa_fisica : identidade_genero_id
    cadastro_pessoa ||--o| cadastro_pessoa_juridica : pessoa_id
    organizacional_organizacao ||--o{ cadastro_pessoa_juridica : organizacao_id
    cadastro_natureza_juridica o|--o{ cadastro_pessoa_juridica : natureza_juridica_id
    cadastro_pessoa ||--o{ cadastro_pessoa_endereco : pessoa_id
    cadastro_tipo_endereco ||--o{ cadastro_pessoa_endereco : tipo_endereco_id
    cadastro_pais ||--o{ cadastro_pessoa_endereco : pais_id
    cadastro_cidade ||--o{ cadastro_pessoa_endereco : cidade_id
    seguranca_usuario o|--o{ cadastro_pessoa_endereco : criado_por_id
    seguranca_usuario o|--o{ cadastro_pessoa_endereco : alterado_por_id
    cadastro_pessoa ||--o{ cadastro_pessoa_contato : pessoa_id
    cadastro_tipo_contato ||--o{ cadastro_pessoa_contato : tipo_contato_id
    seguranca_usuario o|--o{ cadastro_pessoa_contato : criado_por_id
    seguranca_usuario o|--o{ cadastro_pessoa_contato : alterado_por_id
    cadastro_pessoa ||--o{ cadastro_pessoa_documento : pessoa_id
    cadastro_tipo_documento ||--o{ cadastro_pessoa_documento : tipo_documento_id
    cadastro_pais o|--o{ cadastro_pessoa_documento : pais_emissor_id
    cadastro_estado o|--o{ cadastro_pessoa_documento : estado_emissor_id
    cadastro_cidade o|--o{ cadastro_pessoa_documento : cidade_emissora_id
    seguranca_usuario o|--o{ cadastro_pessoa_documento : criado_por_id
    seguranca_usuario o|--o{ cadastro_pessoa_documento : alterado_por_id
    organizacional_organizacao ||--o{ cadastro_pessoa_relacionamento : organizacao_id
    cadastro_pessoa ||--o{ cadastro_pessoa_relacionamento : pessoa_origem_id
    cadastro_pessoa ||--o{ cadastro_pessoa_relacionamento : pessoa_destino_id
    cadastro_tipo_relacionamento ||--o{ cadastro_pessoa_relacionamento : tipo_relacionamento_id
    seguranca_usuario o|--o{ cadastro_pessoa_relacionamento : criado_por_id
    seguranca_usuario o|--o{ cadastro_pessoa_relacionamento : alterado_por_id
    organizacional_organizacao ||--o{ cadastro_pessoa_papel : organizacao_id
    cadastro_pessoa ||--o{ cadastro_pessoa_papel : pessoa_id
    cadastro_papel_pessoa ||--o{ cadastro_pessoa_papel : papel_pessoa_id
    organizacional_empresa ||--o{ cadastro_pessoa_papel : empresa_id
    seguranca_usuario o|--o{ cadastro_pessoa_papel : criado_por_id
    seguranca_usuario o|--o{ cadastro_pessoa_papel : alterado_por_id
    cadastro_pessoa ||--o{ cadastro_pessoa_atividade_economica : pessoa_id
    cadastro_atividade_economica ||--o{ cadastro_pessoa_atividade_economica : atividade_economica_id
    seguranca_usuario o|--o{ cadastro_pessoa_atividade_economica : criado_por_id
    seguranca_usuario o|--o{ cadastro_pessoa_atividade_economica : alterado_por_id
    organizacional_organizacao o|--o{ cadastro_tipo_endereco : organizacao_id
    seguranca_usuario o|--o{ cadastro_tipo_endereco : criado_por_id
    seguranca_usuario o|--o{ cadastro_tipo_endereco : alterado_por_id
    organizacional_organizacao o|--o{ cadastro_tipo_contato : organizacao_id
    seguranca_usuario o|--o{ cadastro_tipo_contato : criado_por_id
    seguranca_usuario o|--o{ cadastro_tipo_contato : alterado_por_id
    organizacional_organizacao o|--o{ cadastro_tipo_documento : organizacao_id
    seguranca_usuario o|--o{ cadastro_tipo_documento : criado_por_id
    seguranca_usuario o|--o{ cadastro_tipo_documento : alterado_por_id
    organizacional_organizacao o|--o{ cadastro_tipo_relacionamento : organizacao_id
    seguranca_usuario o|--o{ cadastro_tipo_relacionamento : criado_por_id
    seguranca_usuario o|--o{ cadastro_tipo_relacionamento : alterado_por_id
    organizacional_organizacao o|--o{ cadastro_papel_pessoa : organizacao_id
    seguranca_usuario o|--o{ cadastro_papel_pessoa : criado_por_id
    seguranca_usuario o|--o{ cadastro_papel_pessoa : alterado_por_id
    core_modulo ||--o{ cadastro_papel_pessoa : modulo_id
    organizacional_organizacao o|--o{ cadastro_unidade_medida : organizacao_id
    seguranca_usuario o|--o{ cadastro_unidade_medida : criado_por_id
    seguranca_usuario o|--o{ cadastro_unidade_medida : alterado_por_id
    seguranca_usuario o|--o{ cadastro_moeda : criado_por_id
    seguranca_usuario o|--o{ cadastro_moeda : alterado_por_id
    cadastro_pais ||--o{ cadastro_atividade_economica : pais_id
    cadastro_atividade_economica o|--o{ cadastro_atividade_economica : atividade_superior_id
    seguranca_usuario o|--o{ cadastro_atividade_economica : criado_por_id
    seguranca_usuario o|--o{ cadastro_atividade_economica : alterado_por_id
    cadastro_pais ||--o{ cadastro_natureza_juridica : pais_id
    seguranca_usuario o|--o{ cadastro_natureza_juridica : criado_por_id
    seguranca_usuario o|--o{ cadastro_natureza_juridica : alterado_por_id
    organizacional_organizacao o|--o{ cadastro_feriado : organizacao_id
    cadastro_pais ||--o{ cadastro_feriado : pais_id
    cadastro_estado o|--o{ cadastro_feriado : estado_id
    cadastro_cidade o|--o{ cadastro_feriado : cidade_id
    seguranca_usuario o|--o{ cadastro_feriado : criado_por_id
    seguranca_usuario o|--o{ cadastro_feriado : alterado_por_id
```

### organizacional
```mermaid
erDiagram
    core_implantacao ||--o{ organizacional_organizacao : implantacao_id
    seguranca_usuario o|--o{ organizacional_organizacao : criado_por_id
    seguranca_usuario o|--o{ organizacional_organizacao : alterado_por_id
    organizacional_organizacao ||--o{ organizacional_empresa : organizacao_id
    cadastro_pessoa ||--o{ organizacional_empresa : pessoa_id
    seguranca_usuario o|--o{ organizacional_empresa : criado_por_id
    seguranca_usuario o|--o{ organizacional_empresa : alterado_por_id
    organizacional_organizacao ||--o{ organizacional_estabelecimento : organizacao_id
    organizacional_empresa ||--o{ organizacional_estabelecimento : empresa_id
    cadastro_pessoa ||--o{ organizacional_estabelecimento : pessoa_id
    seguranca_usuario o|--o{ organizacional_estabelecimento : criado_por_id
    seguranca_usuario o|--o{ organizacional_estabelecimento : alterado_por_id
    organizacional_empresa ||--o{ organizacional_empresa_modulo : empresa_id
    core_modulo ||--o{ organizacional_empresa_modulo : modulo_id
    seguranca_usuario o|--o{ organizacional_empresa_modulo : habilitado_por_id
    seguranca_usuario o|--o{ organizacional_empresa_modulo : criado_por_id
    seguranca_usuario o|--o{ organizacional_empresa_modulo : alterado_por_id
    organizacional_organizacao ||--o{ organizacional_grupo_compartilhamento : organizacao_id
    seguranca_usuario o|--o{ organizacional_grupo_compartilhamento : criado_por_id
    seguranca_usuario o|--o{ organizacional_grupo_compartilhamento : alterado_por_id
    organizacional_organizacao ||--o{ organizacional_grupo_compartilhamento_membro : organizacao_id
    organizacional_grupo_compartilhamento ||--o{ organizacional_grupo_compartilhamento_membro : grupo_compartilhamento_id
    organizacional_estabelecimento ||--o{ organizacional_grupo_compartilhamento_membro : estabelecimento_id
    seguranca_usuario o|--o{ organizacional_grupo_compartilhamento_membro : criado_por_id
    seguranca_usuario o|--o{ organizacional_grupo_compartilhamento_membro : alterado_por_id
    core_modulo ||--o{ organizacional_dominio_compartilhamento : modulo_id
    organizacional_organizacao ||--o{ organizacional_politica_compartilhamento : organizacao_id
    organizacional_dominio_compartilhamento ||--o{ organizacional_politica_compartilhamento : dominio_compartilhamento_id
    organizacional_empresa o|--o{ organizacional_politica_compartilhamento : empresa_id
    organizacional_estabelecimento o|--o{ organizacional_politica_compartilhamento : estabelecimento_id
    organizacional_grupo_compartilhamento o|--o{ organizacional_politica_compartilhamento : grupo_compartilhamento_id
    seguranca_usuario o|--o{ organizacional_politica_compartilhamento : criado_por_id
    seguranca_usuario o|--o{ organizacional_politica_compartilhamento : alterado_por_id
```

### seguranca
```mermaid
erDiagram
    organizacional_organizacao o|--o{ seguranca_usuario : organizacao_id
    cadastro_pessoa o|--o{ seguranca_usuario : pessoa_id
    seguranca_usuario o|--o{ seguranca_usuario : criado_por_id
    seguranca_usuario o|--o{ seguranca_usuario : alterado_por_id
    organizacional_organizacao o|--o{ seguranca_perfil : organizacao_id
    seguranca_usuario o|--o{ seguranca_perfil : criado_por_id
    seguranca_usuario o|--o{ seguranca_perfil : alterado_por_id
    core_modulo ||--o{ seguranca_permissao : modulo_id
    seguranca_usuario ||--o{ seguranca_usuario_perfil : usuario_id
    seguranca_perfil ||--o{ seguranca_usuario_perfil : perfil_id
    organizacional_empresa o|--o{ seguranca_usuario_perfil : empresa_id
    organizacional_estabelecimento o|--o{ seguranca_usuario_perfil : estabelecimento_id
    seguranca_usuario o|--o{ seguranca_usuario_perfil : criado_por_id
    seguranca_usuario o|--o{ seguranca_usuario_perfil : alterado_por_id
    seguranca_perfil ||--o{ seguranca_perfil_permissao : perfil_id
    seguranca_permissao ||--o{ seguranca_perfil_permissao : permissao_id
    seguranca_usuario o|--o{ seguranca_perfil_permissao : criado_por_id
    seguranca_usuario o|--o{ seguranca_perfil_permissao : alterado_por_id
    seguranca_usuario ||--o{ seguranca_usuario_empresa : usuario_id
    organizacional_empresa ||--o{ seguranca_usuario_empresa : empresa_id
    seguranca_usuario o|--o{ seguranca_usuario_empresa : criado_por_id
    seguranca_usuario o|--o{ seguranca_usuario_empresa : alterado_por_id
    seguranca_usuario ||--o{ seguranca_usuario_estabelecimento : usuario_id
    organizacional_estabelecimento ||--o{ seguranca_usuario_estabelecimento : estabelecimento_id
    seguranca_usuario o|--o{ seguranca_usuario_estabelecimento : criado_por_id
    seguranca_usuario o|--o{ seguranca_usuario_estabelecimento : alterado_por_id
    seguranca_usuario ||--o{ seguranca_usuario_sessao : usuario_id
    seguranca_usuario_dispositivo ||--o{ seguranca_usuario_sessao : dispositivo_id
    organizacional_empresa o|--o{ seguranca_usuario_sessao : empresa_id
    organizacional_estabelecimento o|--o{ seguranca_usuario_sessao : estabelecimento_id
    seguranca_usuario o|--o{ seguranca_usuario_sessao : revogada_por_id
    seguranca_usuario ||--o{ seguranca_usuario_dispositivo : usuario_id
    seguranca_usuario ||--o{ seguranca_usuario_mfa : usuario_id
    seguranca_usuario o|--o{ seguranca_usuario_historico_acesso : usuario_id
    seguranca_usuario_sessao o|--o{ seguranca_usuario_historico_acesso : sessao_id
    seguranca_usuario_dispositivo o|--o{ seguranca_usuario_historico_acesso : dispositivo_id
    seguranca_usuario ||--o{ seguranca_usuario_token : usuario_id
    seguranca_usuario_sessao o|--o{ seguranca_usuario_token : sessao_id
    seguranca_usuario_token o|--o{ seguranca_usuario_token : token_anterior_id
```

### auditoria
```mermaid
erDiagram
    core_implantacao o|--o{ auditoria_evento : implantacao_id
    organizacional_organizacao o|--o{ auditoria_evento : organizacao_id
    organizacional_empresa o|--o{ auditoria_evento : empresa_id
    organizacional_estabelecimento o|--o{ auditoria_evento : estabelecimento_id
    seguranca_usuario o|--o{ auditoria_evento : usuario_id
    seguranca_usuario_sessao o|--o{ auditoria_evento : sessao_id
    seguranca_usuario_dispositivo o|--o{ auditoria_evento : dispositivo_id
    core_modulo o|--o{ auditoria_evento : modulo_id
    auditoria_tipo_evento ||--o{ auditoria_evento : tipo_evento_id
    auditoria_evento ||--o{ auditoria_evento_detalhe : evento_id
    core_modulo ||--o{ auditoria_tipo_evento : modulo_id
    core_implantacao ||--o{ auditoria_politica_auditoria : implantacao_id
    organizacional_organizacao o|--o{ auditoria_politica_auditoria : organizacao_id
    auditoria_tipo_evento ||--o{ auditoria_politica_auditoria : tipo_evento_id
    seguranca_usuario o|--o{ auditoria_politica_auditoria : criado_por_id
    seguranca_usuario o|--o{ auditoria_politica_auditoria : alterado_por_id
```

## Consolidação ST.01.05 — 04/12/2026

Baseline lógica aprovada por blocos; conferência documental e homologação física pendentes. Inventário: core 16, cadastro 23, organizacional 8, seguranca 12, auditoria 4; total 63. O DSF-0004 é a referência lógica complementar.

- Scripts MI00001.sql, SE00001.sql, MT00001.sql, VD00001.sql: sequências independentes de cinco dígitos, 00000 reservado; equivalência semântica entre provedores, checksum e imutabilidade após publicação. MI estrutural, SE idempotente, MT manual autorizado, VD somente leitura. Manifesto compartilhado com dependências e metadados por provedor quando necessário.
- Renomear historico_migracao para historico_script; acrescentar historico_carga_dados para API, arquivo, SQL e rotina. Cargas seletivas de países, estados e municípios na implantação ou sob demanda; IBGE local primeiro, API quando necessário, persistir seleção e pais necessários, fallback manual pendente de validação. Sem dependência externa para leitura local.
- DsfAutocomplete reutilizável: pesquisa por nome/sigla, três caracteres (UF dois), debounce 300 ms, limite inicial 20, cancelamento de respostas obsoletas; cache de referências públicas, nunca cache integral de pessoas privadas no frontend. Backend autorizado, normalização de acentos e paginação.
- Unidades nativas: UN, KG, G, MG, T, KM, M, CM, MM, M2, HA, M3, L, ML, H, MIN, S. UN inteira; demais até quatro casas conforme unidade e empresa. Outras unidades pelo contratante. API oficial homologada > arquivo oficial > seed > manual autorizado; disponibilidade de API Inmetro ainda não verificada.
- Pessoa física: nome social, identidade de gênero facultativa por catálogo e autodescrição opcional; distinguir ausência de informação de recusa explícita. Minimização e acesso restrito, sem efeitos automáticos sobre permissões ou condições comerciais. Município emissor opcional nos documentos.
- MULTIORGANIZACAO como capacidade; fuso IANA por estabelecimento; membros de grupos com períodos históricos. FKs compostas nos vínculos críticos; conflitos de compartilhamento bloqueiam acesso. Exclusão restritiva por padrão, sem cascata automática; exclusão autorizada explícita e transacional.
- Auditoria: níveis mínimos protegidos, criticidade, ordem de detalhes, evidência explícita de preservação de parâmetros em atualização; logs técnicos separados. Sem segredos. Retenção e proteção externa pendentes.
- Bootstrap: criar tabelas antes de FKs circulares, instalar proteções antes das cargas, registrar primeira MI atomicamente quando possível; autoria técnica sem usuário fictício, bloqueio exclusivo, retomada validada, credenciais estruturais separadas, operação somente após validação final.
- Roadmap pós-Starter Kit: catálogo oficial de tributos nacionais, estaduais e municipais, protegido e versionado; regras do contratante separadas, vigência e fotografia fiscal histórica. Avaliar fontes oficiais e API da Receita Federal; não confirmada API unificada. Nenhuma tabela fiscal nesta baseline.


## 4. Bootstrap e scripts candidatos

MI00001 infraestrutura e histórico; MI00002 core restante; MI00003 cadastro; MI00004 organizacional; MI00005 segurança; MI00006 auditoria; MI00007 FKs; MI00008 índices; MI00009 triggers; MI00010 proteções. Primeira MI e registro na mesma transação quando possível. Tabelas antes das FKs. Não duplicar histórico já criado. Bloqueio exclusivo e recuperação controlada.

SE00001 módulos/capacidades; SE00002 perfis/permissões; SE00003 eventos; SE00004 categorias/definições; SE00005 escopos/opções; SE00006 endereço/contato; SE00007 documento/relacionamento; SE00008 papéis; SE00009 unidades; SE00010 gênero; SE00011 países/moedas. Ajustar dependências reais antes de publicar, especialmente eventos antes de cargas auditadas e perfis globais antes de contas. Cargas externas não exigem SE.

VD00001 estrutura; VD00002 constraints; VD00003 catálogos; VD00004 configuração; VD00005 organização; VD00006 segurança; VD00007 parâmetros; VD00008 auditoria; VD00009 versionamento; VD00010 validação consolidada. Somente leitura. Numeração preliminar.

Implantação: provisionar, migrar, preparar catálogos e auditoria, identificar implantação/configuração, ativar contas protegidas com MFA, autorizar capacidades/módulos, criar organização/PJ/empresa/matriz, importar referências necessárias, configurar parâmetros e administrador contratante, validar e liberar. Referências geográficas necessárias à matriz devem ser importadas antes de seu endereço. Sem credenciais universais. Retomar por estado persistido. Separar credenciais de provisionamento, migration, aplicação, consulta e manutenção.

## 5. Índices e homologação

Candidatos: índices em FKs de consulta, pessoa(org,ativo,nome), estado(pais,ativo,nome), cidade(pais,estado,ativo,nome), empresa(org,ativo,nome), estabelecimento(empresa,ativo,nome), membro(estabelecimento,ativo), politica(org,dominio,ativo), evento(ocorrido_em_utc), evento(org,ocorrido_em_utc), evento(usuario,ocorrido_em_utc), evento(entidade,registro_id), evento(correlacao_uuid), evento(tipo_evento_id,ocorrido_em_utc), detalhe(evento_id). Nomes e composição física a definir. UQ condicionais: SQL Server filtrado e PostgreSQL parcial. Não assumir que UQ com NULL tem semântica idêntica.

| Teste obrigatório nos dois bancos | Resultado esperado |
|---|---|
| Bootstrap limpo, interrompido e concorrente | Uma implantação consistente; recuperação sem duplicidade |
| MI checksum alterado; SE repetido | Bloqueio de MI divergente; SE preserva personalizações |
| CPF/CNPJ duplicado, PF/PJ incompatível | Bloqueio transacional |
| FK entre organizações, módulo não contratado | Bloqueio |
| Matriz duplicada, superusuário excedente concorrente | Bloqueio |
| Perfil customizado com privilégio nativo, admin mobile | Bloqueio |
| Revogação sessão/token, MFA, pool | Sem acesso indevido ou vazamento |
| Atualização concorrente de cadastro | Conflito de versão sem sobrescrita |
| Precisão excedida, unidade inteira fracionada | Rejeição |
| Alteração de parâmetro, atualização preservando valor | Evidência explícita e auditoria integral |
| SQL direto, operação em lote, rollback, trigger duplicado | Contexto correto, atomicidade, sem duplicidade |
| Exclusão autorizada e tentativa de apagar histórico | Auditoria preservada, histórico protegido |
| Importação IBGE repetida, falha externa, pesquisa por nome | Idempotência, fallback e consulta local |
| Gênero facultativo e acesso não autorizado | Cadastro permitido, informação protegida |

## 6. Pendências antes do DDL

Conferir campos candidatos de segurança e parâmetros com decisões detalhadas; definir unicidade de login e slots privilegiados, enums e defaults restantes, política de precedência de compartilhamento, escopo de catálogos personalizados, constraints compostas completas, estratégia de unicidade documental por tipo, estado de carga parcial, retenção e anonimização, propagação de parâmetros, fontes oficiais e compatibilidade de versões. Não tratar propostas de campos como aprovação explícita. Definir mecanismos físicos de singleton, exclusividade PF/PJ e matriz operacional, auditoria de primeira carga, proteção de segredos e recuperação. Nenhum teste de banco executado.

## Histórico

| Versão | Data | Alteração |
|---|---|---|
| 0.1.0 | 04/12/2026 | Primeira consolidação lógica para conferência ST.01.05.12 |
