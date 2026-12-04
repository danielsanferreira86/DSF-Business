-- MI00004 - Cadastros auxiliares e geograficos
-- Transaction controlled by DSF Database Migrator.

CREATE TABLE cadastro.pais (
    id BIGINT IDENTITY(1,1) NOT NULL,
    nome NVARCHAR(150) NOT NULL,
    iso2 NVARCHAR(2) NOT NULL,
    iso3 NVARCHAR(3) NOT NULL,
    iso_numerico NVARCHAR(3) NULL,
    bacen NVARCHAR(4) NULL,
    telefonico NVARCHAR(10) NULL,
    origem_dados SMALLINT NOT NULL,
    fonte_referencia NVARCHAR(100) NULL,
    validado_em_utc DATETIMEOFFSET(6) NULL,
    situacao_validacao SMALLINT NOT NULL,
    criado_em_utc DATETIMEOFFSET(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc DATETIMEOFFSET(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    ativo BIT NOT NULL DEFAULT 1,
    CONSTRAINT pk_pais PRIMARY KEY (id),
    CONSTRAINT ck_pais_versao CHECK (versao >= 1),
    CONSTRAINT uq_pais_iso2 UNIQUE (iso2),
    CONSTRAINT uq_pais_iso3 UNIQUE (iso3)
);
CREATE UNIQUE INDEX ux_pais_iso_numerico ON cadastro.pais (iso_numerico) WHERE iso_numerico IS NOT NULL;
CREATE UNIQUE INDEX ux_pais_bacen ON cadastro.pais (bacen) WHERE bacen IS NOT NULL;

CREATE TABLE cadastro.estado (
    id BIGINT IDENTITY(1,1) NOT NULL,
    pais_id BIGINT NOT NULL,
    nome NVARCHAR(150) NOT NULL,
    sigla NVARCHAR(10) NULL,
    codigo_oficial NVARCHAR(30) NULL,
    origem_dados SMALLINT NOT NULL,
    fonte_referencia NVARCHAR(100) NULL,
    validado_em_utc DATETIMEOFFSET(6) NULL,
    situacao_validacao SMALLINT NOT NULL,
    criado_em_utc DATETIMEOFFSET(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc DATETIMEOFFSET(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    ativo BIT NOT NULL DEFAULT 1,
    CONSTRAINT pk_estado PRIMARY KEY (id),
    CONSTRAINT fk_estado_pais FOREIGN KEY (pais_id) REFERENCES cadastro.pais (id),
    CONSTRAINT ck_estado_versao CHECK (versao >= 1),
    CONSTRAINT uq_estado_pais_id UNIQUE (pais_id, id)
);
CREATE UNIQUE INDEX ux_estado_codigo ON cadastro.estado (pais_id, codigo_oficial) WHERE codigo_oficial IS NOT NULL;
CREATE UNIQUE INDEX ux_estado_sigla ON cadastro.estado (pais_id, sigla) WHERE sigla IS NOT NULL;

CREATE TABLE cadastro.cidade (
    id BIGINT IDENTITY(1,1) NOT NULL,
    pais_id BIGINT NOT NULL,
    estado_id BIGINT NULL,
    nome NVARCHAR(150) NOT NULL,
    codigo_oficial NVARCHAR(30) NULL,
    origem_dados SMALLINT NOT NULL,
    fonte_referencia NVARCHAR(100) NULL,
    validado_em_utc DATETIMEOFFSET(6) NULL,
    situacao_validacao SMALLINT NOT NULL,
    criado_em_utc DATETIMEOFFSET(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc DATETIMEOFFSET(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    ativo BIT NOT NULL DEFAULT 1,
    CONSTRAINT pk_cidade PRIMARY KEY (id),
    CONSTRAINT fk_cidade_pais FOREIGN KEY (pais_id) REFERENCES cadastro.pais (id),
    CONSTRAINT ck_cidade_versao CHECK (versao >= 1),
    CONSTRAINT uq_cidade_pais_id UNIQUE (pais_id, id),
    CONSTRAINT fk_cidade_pais_estado FOREIGN KEY (pais_id, estado_id) REFERENCES cadastro.estado (pais_id, id)
);
CREATE UNIQUE INDEX ux_cidade_codigo ON cadastro.cidade (pais_id, codigo_oficial) WHERE codigo_oficial IS NOT NULL;

CREATE TABLE cadastro.tipo_endereco (
    id BIGINT IDENTITY(1,1) NOT NULL,
    uuid UNIQUEIDENTIFIER NULL,
    organizacao_id BIGINT NULL,
    codigo NVARCHAR(50) NOT NULL,
    nome NVARCHAR(100) NOT NULL,
    descricao NVARCHAR(500) NULL,
    nativo BIT NOT NULL,
    protegido BIT NOT NULL,
    ativo BIT NOT NULL DEFAULT 1,
    criado_em_utc DATETIMEOFFSET(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc DATETIMEOFFSET(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_tipo_endereco PRIMARY KEY (id),
    CONSTRAINT ck_tipo_endereco_versao CHECK (versao >= 1)
);
CREATE UNIQUE INDEX ux_tipo_endereco_uuid ON cadastro.tipo_endereco (uuid) WHERE uuid IS NOT NULL;
CREATE UNIQUE INDEX ux_tipo_endereco_codigo_global ON cadastro.tipo_endereco (codigo) WHERE organizacao_id IS NULL;
CREATE UNIQUE INDEX ux_tipo_endereco_codigo_org ON cadastro.tipo_endereco (organizacao_id, codigo) WHERE organizacao_id IS NOT NULL;

CREATE TABLE cadastro.tipo_contato (
    id BIGINT IDENTITY(1,1) NOT NULL,
    uuid UNIQUEIDENTIFIER NULL,
    organizacao_id BIGINT NULL,
    codigo NVARCHAR(50) NOT NULL,
    nome NVARCHAR(100) NOT NULL,
    descricao NVARCHAR(500) NULL,
    nativo BIT NOT NULL,
    protegido BIT NOT NULL,
    ativo BIT NOT NULL DEFAULT 1,
    criado_em_utc DATETIMEOFFSET(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc DATETIMEOFFSET(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    tipo_validacao SMALLINT NOT NULL,
    permite_verificacao BIT NOT NULL,
    CONSTRAINT pk_tipo_contato PRIMARY KEY (id),
    CONSTRAINT ck_tipo_contato_versao CHECK (versao >= 1),
    CONSTRAINT ck_tipo_contato_tipo_validacao CHECK (tipo_validacao BETWEEN 1 AND 4)
);
CREATE UNIQUE INDEX ux_tipo_contato_uuid ON cadastro.tipo_contato (uuid) WHERE uuid IS NOT NULL;
CREATE UNIQUE INDEX ux_tipo_contato_codigo_global ON cadastro.tipo_contato (codigo) WHERE organizacao_id IS NULL;
CREATE UNIQUE INDEX ux_tipo_contato_codigo_org ON cadastro.tipo_contato (organizacao_id, codigo) WHERE organizacao_id IS NOT NULL;

CREATE TABLE cadastro.tipo_documento (
    id BIGINT IDENTITY(1,1) NOT NULL,
    uuid UNIQUEIDENTIFIER NULL,
    organizacao_id BIGINT NULL,
    codigo NVARCHAR(50) NOT NULL,
    nome NVARCHAR(100) NOT NULL,
    descricao NVARCHAR(500) NULL,
    nativo BIT NOT NULL,
    protegido BIT NOT NULL,
    ativo BIT NOT NULL DEFAULT 1,
    criado_em_utc DATETIMEOFFSET(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc DATETIMEOFFSET(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    permite_pessoa_fisica BIT NOT NULL,
    permite_pessoa_juridica BIT NOT NULL,
    exige_pais_emissor BIT NOT NULL,
    exige_estado_emissor BIT NOT NULL,
    exige_orgao_emissor BIT NOT NULL,
    exige_data_emissao BIT NOT NULL,
    exige_data_validade BIT NOT NULL,
    estrategia_validacao NVARCHAR(50) NOT NULL,
    estrategia_unicidade SMALLINT NOT NULL,
    CONSTRAINT pk_tipo_documento PRIMARY KEY (id),
    CONSTRAINT ck_tipo_documento_versao CHECK (versao >= 1),
    CONSTRAINT ck_tipo_documento_estrategia_unicidade CHECK (estrategia_unicidade BETWEEN 1 AND 5)
);
CREATE UNIQUE INDEX ux_tipo_documento_uuid ON cadastro.tipo_documento (uuid) WHERE uuid IS NOT NULL;
CREATE UNIQUE INDEX ux_tipo_documento_codigo_global ON cadastro.tipo_documento (codigo) WHERE organizacao_id IS NULL;
CREATE UNIQUE INDEX ux_tipo_documento_codigo_org ON cadastro.tipo_documento (organizacao_id, codigo) WHERE organizacao_id IS NOT NULL;

CREATE TABLE cadastro.tipo_relacionamento (
    id BIGINT IDENTITY(1,1) NOT NULL,
    uuid UNIQUEIDENTIFIER NULL,
    organizacao_id BIGINT NULL,
    codigo NVARCHAR(50) NOT NULL,
    nome NVARCHAR(100) NOT NULL,
    descricao NVARCHAR(500) NULL,
    nativo BIT NOT NULL,
    protegido BIT NOT NULL,
    ativo BIT NOT NULL DEFAULT 1,
    criado_em_utc DATETIMEOFFSET(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc DATETIMEOFFSET(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    tipo_pessoa_origem SMALLINT NOT NULL,
    tipo_pessoa_destino SMALLINT NOT NULL,
    simetrico BIT NOT NULL DEFAULT 0,
    CONSTRAINT pk_tipo_relacionamento PRIMARY KEY (id),
    CONSTRAINT ck_tipo_relacionamento_versao CHECK (versao >= 1),
    CONSTRAINT ck_tipo_relacionamento_tipo_pessoa CHECK (tipo_pessoa_origem BETWEEN 1 AND 3 AND tipo_pessoa_destino BETWEEN 1 AND 3)
);
CREATE UNIQUE INDEX ux_tipo_relacionamento_uuid ON cadastro.tipo_relacionamento (uuid) WHERE uuid IS NOT NULL;
CREATE UNIQUE INDEX ux_tipo_relacionamento_codigo_global ON cadastro.tipo_relacionamento (codigo) WHERE organizacao_id IS NULL;
CREATE UNIQUE INDEX ux_tipo_relacionamento_codigo_org ON cadastro.tipo_relacionamento (organizacao_id, codigo) WHERE organizacao_id IS NOT NULL;

CREATE TABLE cadastro.papel_pessoa (
    id BIGINT IDENTITY(1,1) NOT NULL,
    uuid UNIQUEIDENTIFIER NULL,
    organizacao_id BIGINT NULL,
    codigo NVARCHAR(50) NOT NULL,
    nome NVARCHAR(100) NOT NULL,
    descricao NVARCHAR(500) NULL,
    nativo BIT NOT NULL,
    protegido BIT NOT NULL,
    ativo BIT NOT NULL DEFAULT 1,
    criado_em_utc DATETIMEOFFSET(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc DATETIMEOFFSET(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    modulo_id BIGINT NOT NULL,
    permite_pessoa_fisica BIT NOT NULL,
    permite_pessoa_juridica BIT NOT NULL,
    CONSTRAINT pk_papel_pessoa PRIMARY KEY (id),
    CONSTRAINT ck_papel_pessoa_versao CHECK (versao >= 1),
    CONSTRAINT fk_papel_pessoa_modulo FOREIGN KEY (modulo_id) REFERENCES core.modulo (id),
    CONSTRAINT ck_papel_pessoa_nativo CHECK (nativo = 1 AND protegido = 1 AND organizacao_id IS NULL)
);
CREATE UNIQUE INDEX ux_papel_pessoa_uuid ON cadastro.papel_pessoa (uuid) WHERE uuid IS NOT NULL;
CREATE UNIQUE INDEX ux_papel_pessoa_codigo_global ON cadastro.papel_pessoa (codigo) WHERE organizacao_id IS NULL;
CREATE UNIQUE INDEX ux_papel_pessoa_codigo_org ON cadastro.papel_pessoa (organizacao_id, codigo) WHERE organizacao_id IS NOT NULL;

CREATE TABLE cadastro.unidade_medida (
    id BIGINT IDENTITY(1,1) NOT NULL,
    uuid UNIQUEIDENTIFIER NULL,
    organizacao_id BIGINT NULL,
    codigo NVARCHAR(10) NOT NULL,
    descricao NVARCHAR(100) NOT NULL,
    simbolo NVARCHAR(10) NOT NULL,
    grandeza SMALLINT NOT NULL,
    permite_fracionamento BIT NOT NULL,
    casas_decimais_maximas SMALLINT NOT NULL,
    nativo BIT NOT NULL,
    protegido BIT NOT NULL,
    ativo BIT NOT NULL DEFAULT 1,
    criado_em_utc DATETIMEOFFSET(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc DATETIMEOFFSET(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_unidade_medida PRIMARY KEY (id),
    CONSTRAINT ck_unidade_medida_versao CHECK (versao >= 1),
    CONSTRAINT ck_unidade_medida_precisao CHECK (casas_decimais_maximas BETWEEN 0 AND 4 AND (permite_fracionamento = 1 OR casas_decimais_maximas = 0))
);
CREATE UNIQUE INDEX ux_unidade_medida_uuid ON cadastro.unidade_medida (uuid) WHERE uuid IS NOT NULL;
CREATE UNIQUE INDEX ux_unidade_medida_codigo_global ON cadastro.unidade_medida (codigo) WHERE organizacao_id IS NULL;
CREATE UNIQUE INDEX ux_unidade_medida_codigo_org ON cadastro.unidade_medida (organizacao_id, codigo) WHERE organizacao_id IS NOT NULL;

CREATE TABLE cadastro.moeda (
    id BIGINT IDENTITY(1,1) NOT NULL,
    codigo_iso NVARCHAR(3) NOT NULL,
    codigo_iso_numerico NVARCHAR(3) NULL,
    nome NVARCHAR(100) NOT NULL,
    simbolo NVARCHAR(10) NULL,
    casas_decimais SMALLINT NOT NULL,
    ativo BIT NOT NULL DEFAULT 1,
    criado_em_utc DATETIMEOFFSET(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc DATETIMEOFFSET(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_moeda PRIMARY KEY (id),
    CONSTRAINT ck_moeda_versao CHECK (versao >= 1),
    CONSTRAINT uq_moeda_iso UNIQUE (codigo_iso)
);


CREATE TABLE cadastro.atividade_economica (
    id BIGINT IDENTITY(1,1) NOT NULL,
    pais_id BIGINT NOT NULL,
    atividade_superior_id BIGINT NULL,
    sistema_classificacao NVARCHAR(30) NOT NULL,
    codigo NVARCHAR(20) NOT NULL,
    descricao NVARCHAR(500) NOT NULL,
    nivel SMALLINT NOT NULL,
    ativo BIT NOT NULL DEFAULT 1,
    criado_em_utc DATETIMEOFFSET(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc DATETIMEOFFSET(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_atividade_economica PRIMARY KEY (id),
    CONSTRAINT fk_atividade_economica_pais FOREIGN KEY (pais_id) REFERENCES cadastro.pais (id),
    CONSTRAINT ck_atividade_economica_versao CHECK (versao >= 1),
    CONSTRAINT uq_atividade_economica_codigo UNIQUE (pais_id, sistema_classificacao, codigo),
    CONSTRAINT uq_atividade_economica_hierarquia UNIQUE (pais_id, sistema_classificacao, id),
    CONSTRAINT fk_atividade_economica_superior FOREIGN KEY (pais_id, sistema_classificacao, atividade_superior_id) REFERENCES cadastro.atividade_economica (pais_id, sistema_classificacao, id),
    CONSTRAINT ck_atividade_economica_autorreferencia CHECK (atividade_superior_id IS NULL OR atividade_superior_id <> id)
);


CREATE TABLE cadastro.natureza_juridica (
    id BIGINT IDENTITY(1,1) NOT NULL,
    pais_id BIGINT NOT NULL,
    codigo NVARCHAR(20) NOT NULL,
    descricao NVARCHAR(250) NOT NULL,
    ativo BIT NOT NULL DEFAULT 1,
    criado_em_utc DATETIMEOFFSET(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc DATETIMEOFFSET(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_natureza_juridica PRIMARY KEY (id),
    CONSTRAINT fk_natureza_juridica_pais FOREIGN KEY (pais_id) REFERENCES cadastro.pais (id),
    CONSTRAINT ck_natureza_juridica_versao CHECK (versao >= 1),
    CONSTRAINT uq_natureza_juridica_codigo UNIQUE (pais_id, codigo)
);


CREATE TABLE cadastro.feriado (
    id BIGINT IDENTITY(1,1) NOT NULL,
    uuid UNIQUEIDENTIFIER NULL,
    organizacao_id BIGINT NULL,
    pais_id BIGINT NOT NULL,
    estado_id BIGINT NULL,
    cidade_id BIGINT NULL,
    data_feriado DATE NOT NULL,
    descricao NVARCHAR(150) NOT NULL,
    abrangencia SMALLINT NOT NULL,
    tipo_feriado SMALLINT NOT NULL,
    ativo BIT NOT NULL DEFAULT 1,
    criado_em_utc DATETIMEOFFSET(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc DATETIMEOFFSET(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_feriado PRIMARY KEY (id),
    CONSTRAINT fk_feriado_pais FOREIGN KEY (pais_id) REFERENCES cadastro.pais (id),
    CONSTRAINT ck_feriado_versao CHECK (versao >= 1),
    CONSTRAINT fk_feriado_pais_estado FOREIGN KEY (pais_id, estado_id) REFERENCES cadastro.estado (pais_id, id),
    CONSTRAINT fk_feriado_pais_cidade FOREIGN KEY (pais_id, cidade_id) REFERENCES cadastro.cidade (pais_id, id),
    CONSTRAINT ck_feriado_abrangencia CHECK (abrangencia BETWEEN 1 AND 4),
    CONSTRAINT ck_feriado_tipo CHECK (tipo_feriado BETWEEN 1 AND 3)
);
CREATE UNIQUE INDEX ux_feriado_uuid ON cadastro.feriado (uuid) WHERE uuid IS NOT NULL;

CREATE TABLE cadastro.identidade_genero (
    id BIGINT IDENTITY(1,1) NOT NULL,
    codigo NVARCHAR(50) NOT NULL,
    descricao NVARCHAR(100) NOT NULL,
    ordem_exibicao INT NOT NULL,
    ativo BIT NOT NULL,
    criado_em_utc DATETIMEOFFSET(6) NOT NULL,
    alterado_em_utc DATETIMEOFFSET(6) NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_identidade_genero PRIMARY KEY (id),
    CONSTRAINT ck_identidade_genero_versao CHECK (versao >= 1),
    CONSTRAINT uq_identidade_genero_codigo UNIQUE (codigo)
);

