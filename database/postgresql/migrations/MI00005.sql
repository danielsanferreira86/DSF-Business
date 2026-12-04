-- MI00005 - Pessoas e organizacao
-- Transaction controlled by DSF Database Migrator.

CREATE TABLE organizacional.organizacao (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    uuid UUID NULL,
    implantacao_id BIGINT NOT NULL,
    codigo VARCHAR(50) NOT NULL,
    nome VARCHAR(150) NOT NULL,
    descricao VARCHAR(500) NULL,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_organizacao PRIMARY KEY (id),
    CONSTRAINT fk_organizacao_implantacao FOREIGN KEY (implantacao_id) REFERENCES core.implantacao (id),
    CONSTRAINT uq_organizacao_1 UNIQUE (implantacao_id,codigo),
    CONSTRAINT ck_organizacao_versao CHECK (versao >= 1)
);

CREATE UNIQUE INDEX ux_organizacao_uuid ON organizacional.organizacao (uuid) WHERE uuid IS NOT NULL;

CREATE TABLE cadastro.pessoa (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    uuid UUID NULL,
    organizacao_id BIGINT NOT NULL,
    codigo VARCHAR(50) NOT NULL,
    tipo_pessoa SMALLINT NOT NULL,
    nome_exibicao VARCHAR(200) NOT NULL,
    observacoes TEXT NULL,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_pessoa PRIMARY KEY (id),
    CONSTRAINT fk_pessoa_organizacao FOREIGN KEY (organizacao_id) REFERENCES organizacional.organizacao (id),
    CONSTRAINT uq_pessoa_1 UNIQUE (organizacao_id,codigo),
    CONSTRAINT uq_pessoa_2 UNIQUE (organizacao_id,id),
    CONSTRAINT ck_pessoa_versao CHECK (versao >= 1),
    CONSTRAINT ck_pessoa_1 CHECK (tipo_pessoa IN (1,2))
);

CREATE UNIQUE INDEX ux_pessoa_uuid ON cadastro.pessoa (uuid) WHERE uuid IS NOT NULL;

CREATE TABLE cadastro.pessoa_fisica (
    pessoa_id BIGINT NOT NULL,
    organizacao_id BIGINT NOT NULL,
    nome_completo VARCHAR(200) NOT NULL,
    cpf VARCHAR(11) NULL,
    nome_social VARCHAR(200) NULL,
    data_nascimento DATE NULL,
    nacionalidade_pais_id BIGINT NULL,
    identidade_genero_id BIGINT NULL,
    identidade_genero_autodeclarada VARCHAR(100) NULL,
    CONSTRAINT pk_pessoa_fisica PRIMARY KEY (pessoa_id),
    CONSTRAINT fk_pessoa_fisica_pessoa FOREIGN KEY (organizacao_id,pessoa_id) REFERENCES cadastro.pessoa (organizacao_id,id),
    CONSTRAINT fk_pessoa_fisica_organizacao FOREIGN KEY (organizacao_id) REFERENCES organizacional.organizacao (id),
    CONSTRAINT fk_pessoa_fisica_nacionalidade_pais FOREIGN KEY (nacionalidade_pais_id) REFERENCES cadastro.pais (id),
    CONSTRAINT fk_pessoa_fisica_identidade_genero FOREIGN KEY (identidade_genero_id) REFERENCES cadastro.identidade_genero (id),
    CONSTRAINT uq_pessoa_fisica_1 UNIQUE (organizacao_id,pessoa_id)
);

CREATE UNIQUE INDEX ux_pessoa_fisica_cpf ON cadastro.pessoa_fisica (organizacao_id,cpf) WHERE cpf IS NOT NULL;

CREATE TABLE cadastro.pessoa_juridica (
    pessoa_id BIGINT NOT NULL,
    organizacao_id BIGINT NOT NULL,
    razao_social VARCHAR(200) NOT NULL,
    nome_fantasia VARCHAR(200) NULL,
    cnpj VARCHAR(14) NULL,
    data_abertura DATE NULL,
    natureza_juridica_id BIGINT NULL,
    CONSTRAINT pk_pessoa_juridica PRIMARY KEY (pessoa_id),
    CONSTRAINT fk_pessoa_juridica_pessoa FOREIGN KEY (organizacao_id,pessoa_id) REFERENCES cadastro.pessoa (organizacao_id,id),
    CONSTRAINT fk_pessoa_juridica_organizacao FOREIGN KEY (organizacao_id) REFERENCES organizacional.organizacao (id),
    CONSTRAINT fk_pessoa_juridica_natureza_juridica FOREIGN KEY (natureza_juridica_id) REFERENCES cadastro.natureza_juridica (id),
    CONSTRAINT uq_pessoa_juridica_1 UNIQUE (organizacao_id,pessoa_id)
);

CREATE UNIQUE INDEX ux_pessoa_juridica_cnpj ON cadastro.pessoa_juridica (organizacao_id,cnpj) WHERE cnpj IS NOT NULL;

CREATE TABLE organizacional.empresa (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    uuid UUID NULL,
    organizacao_id BIGINT NOT NULL,
    pessoa_id BIGINT NOT NULL,
    codigo VARCHAR(50) NOT NULL,
    nome_exibicao VARCHAR(150) NOT NULL,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_empresa PRIMARY KEY (id),
    CONSTRAINT fk_empresa_organizacao FOREIGN KEY (organizacao_id) REFERENCES organizacional.organizacao (id),
    CONSTRAINT fk_empresa_pessoa FOREIGN KEY (organizacao_id,pessoa_id) REFERENCES cadastro.pessoa_juridica (organizacao_id,pessoa_id),
    CONSTRAINT uq_empresa_1 UNIQUE (organizacao_id,codigo),
    CONSTRAINT uq_empresa_2 UNIQUE (organizacao_id,pessoa_id),
    CONSTRAINT uq_empresa_3 UNIQUE (organizacao_id,id),
    CONSTRAINT ck_empresa_versao CHECK (versao >= 1)
);

CREATE UNIQUE INDEX ux_empresa_uuid ON organizacional.empresa (uuid) WHERE uuid IS NOT NULL;

CREATE TABLE organizacional.estabelecimento (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    uuid UUID NULL,
    organizacao_id BIGINT NOT NULL,
    empresa_id BIGINT NOT NULL,
    pessoa_id BIGINT NOT NULL,
    codigo VARCHAR(50) NOT NULL,
    nome_exibicao VARCHAR(150) NOT NULL,
    tipo_estabelecimento SMALLINT NOT NULL,
    fuso_horario VARCHAR(100) NOT NULL,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_estabelecimento PRIMARY KEY (id),
    CONSTRAINT fk_estabelecimento_organizacao FOREIGN KEY (organizacao_id) REFERENCES organizacional.organizacao (id),
    CONSTRAINT fk_estabelecimento_empresa FOREIGN KEY (organizacao_id,empresa_id) REFERENCES organizacional.empresa (organizacao_id,id),
    CONSTRAINT fk_estabelecimento_pessoa FOREIGN KEY (organizacao_id,pessoa_id) REFERENCES cadastro.pessoa_juridica (organizacao_id,pessoa_id),
    CONSTRAINT uq_estabelecimento_1 UNIQUE (empresa_id,codigo),
    CONSTRAINT uq_estabelecimento_2 UNIQUE (organizacao_id,pessoa_id),
    CONSTRAINT uq_estabelecimento_3 UNIQUE (organizacao_id,id),
    CONSTRAINT uq_estabelecimento_4 UNIQUE (empresa_id,id),
    CONSTRAINT ck_estabelecimento_versao CHECK (versao >= 1),
    CONSTRAINT ck_estabelecimento_1 CHECK (tipo_estabelecimento IN (1,2))
);

CREATE UNIQUE INDEX ux_estabelecimento_uuid ON organizacional.estabelecimento (uuid) WHERE uuid IS NOT NULL;

CREATE UNIQUE INDEX ux_estabelecimento_matriz ON organizacional.estabelecimento (empresa_id) WHERE ativo = TRUE AND tipo_estabelecimento = 1;

CREATE TABLE cadastro.pessoa_endereco (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    uuid UUID NULL,
    pessoa_id BIGINT NOT NULL,
    tipo_endereco_id BIGINT NOT NULL,
    pais_id BIGINT NOT NULL,
    cidade_id BIGINT NOT NULL,
    codigo_postal VARCHAR(20) NULL,
    logradouro VARCHAR(200) NOT NULL,
    numero VARCHAR(20) NULL,
    complemento VARCHAR(150) NULL,
    bairro VARCHAR(100) NULL,
    referencia VARCHAR(250) NULL,
    latitude DECIMAL(10,7) NULL,
    longitude DECIMAL(10,7) NULL,
    principal BOOLEAN NOT NULL DEFAULT FALSE,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_pessoa_endereco PRIMARY KEY (id),
    CONSTRAINT fk_pessoa_endereco_pessoa FOREIGN KEY (pessoa_id) REFERENCES cadastro.pessoa (id),
    CONSTRAINT fk_pessoa_endereco_tipo_endereco FOREIGN KEY (tipo_endereco_id) REFERENCES cadastro.tipo_endereco (id),
    CONSTRAINT fk_pessoa_endereco_pais FOREIGN KEY (pais_id) REFERENCES cadastro.pais (id),
    CONSTRAINT fk_pessoa_endereco_cidade FOREIGN KEY (cidade_id) REFERENCES cadastro.cidade (id),
    CONSTRAINT ck_pessoa_endereco_versao CHECK (versao >= 1),
    CONSTRAINT ck_pessoa_endereco_1 CHECK (latitude BETWEEN -90 AND 90),
    CONSTRAINT ck_pessoa_endereco_2 CHECK (longitude BETWEEN -180 AND 180),
    CONSTRAINT fk_pessoa_endereco_pais_cidade FOREIGN KEY (pais_id,cidade_id) REFERENCES cadastro.cidade (pais_id,id)
);

CREATE UNIQUE INDEX ux_pessoa_endereco_uuid ON cadastro.pessoa_endereco (uuid) WHERE uuid IS NOT NULL;

CREATE UNIQUE INDEX ux_pessoa_endereco_principal ON cadastro.pessoa_endereco (pessoa_id,tipo_endereco_id) WHERE ativo = TRUE AND principal = TRUE;

CREATE TABLE cadastro.pessoa_contato (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    uuid UUID NULL,
    pessoa_id BIGINT NOT NULL,
    tipo_contato_id BIGINT NOT NULL,
    descricao VARCHAR(100) NULL,
    valor VARCHAR(250) NOT NULL,
    principal BOOLEAN NOT NULL DEFAULT FALSE,
    verificado_em_utc TIMESTAMPTZ(6) NULL,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_pessoa_contato PRIMARY KEY (id),
    CONSTRAINT fk_pessoa_contato_pessoa FOREIGN KEY (pessoa_id) REFERENCES cadastro.pessoa (id),
    CONSTRAINT fk_pessoa_contato_tipo_contato FOREIGN KEY (tipo_contato_id) REFERENCES cadastro.tipo_contato (id),
    CONSTRAINT ck_pessoa_contato_versao CHECK (versao >= 1)
);

CREATE UNIQUE INDEX ux_pessoa_contato_uuid ON cadastro.pessoa_contato (uuid) WHERE uuid IS NOT NULL;

CREATE TABLE cadastro.pessoa_documento (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    uuid UUID NULL,
    pessoa_id BIGINT NOT NULL,
    tipo_documento_id BIGINT NOT NULL,
    numero VARCHAR(50) NOT NULL,
    orgao_emissor VARCHAR(100) NULL,
    pais_emissor_id BIGINT NULL,
    estado_emissor_id BIGINT NULL,
    cidade_emissora_id BIGINT NULL,
    data_emissao DATE NULL,
    data_validade DATE NULL,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_pessoa_documento PRIMARY KEY (id),
    CONSTRAINT fk_pessoa_documento_pessoa FOREIGN KEY (pessoa_id) REFERENCES cadastro.pessoa (id),
    CONSTRAINT fk_pessoa_documento_tipo_documento FOREIGN KEY (tipo_documento_id) REFERENCES cadastro.tipo_documento (id),
    CONSTRAINT fk_pessoa_documento_pais_emissor FOREIGN KEY (pais_emissor_id) REFERENCES cadastro.pais (id),
    CONSTRAINT fk_pessoa_documento_estado_emissor FOREIGN KEY (estado_emissor_id) REFERENCES cadastro.estado (id),
    CONSTRAINT fk_pessoa_documento_cidade_emissora FOREIGN KEY (cidade_emissora_id) REFERENCES cadastro.cidade (id),
    CONSTRAINT ck_pessoa_documento_versao CHECK (versao >= 1),
    CONSTRAINT ck_pessoa_documento_1 CHECK (data_validade >= data_emissao)
);

CREATE UNIQUE INDEX ux_pessoa_documento_uuid ON cadastro.pessoa_documento (uuid) WHERE uuid IS NOT NULL;

CREATE TABLE cadastro.pessoa_relacionamento (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    uuid UUID NULL,
    organizacao_id BIGINT NOT NULL,
    pessoa_origem_id BIGINT NOT NULL,
    pessoa_destino_id BIGINT NOT NULL,
    tipo_relacionamento_id BIGINT NOT NULL,
    data_inicio DATE NULL,
    data_fim DATE NULL,
    observacoes TEXT NULL,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_pessoa_relacionamento PRIMARY KEY (id),
    CONSTRAINT fk_pessoa_relacionamento_organizacao FOREIGN KEY (organizacao_id) REFERENCES organizacional.organizacao (id),
    CONSTRAINT fk_pessoa_relacionamento_pessoa_origem FOREIGN KEY (organizacao_id,pessoa_origem_id) REFERENCES cadastro.pessoa (organizacao_id,id),
    CONSTRAINT fk_pessoa_relacionamento_pessoa_destino FOREIGN KEY (organizacao_id,pessoa_destino_id) REFERENCES cadastro.pessoa (organizacao_id,id),
    CONSTRAINT fk_pessoa_relacionamento_tipo_relacionamento FOREIGN KEY (tipo_relacionamento_id) REFERENCES cadastro.tipo_relacionamento (id),
    CONSTRAINT ck_pessoa_relacionamento_versao CHECK (versao >= 1),
    CONSTRAINT ck_pessoa_relacionamento_1 CHECK (pessoa_origem_id <> pessoa_destino_id),
    CONSTRAINT ck_pessoa_relacionamento_2 CHECK (data_fim >= data_inicio)
);

CREATE UNIQUE INDEX ux_pessoa_relacionamento_uuid ON cadastro.pessoa_relacionamento (uuid) WHERE uuid IS NOT NULL;

CREATE UNIQUE INDEX ux_pessoa_relacionamento_ativo ON cadastro.pessoa_relacionamento (pessoa_origem_id,pessoa_destino_id,tipo_relacionamento_id) WHERE ativo = TRUE;

CREATE TABLE cadastro.pessoa_papel (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    uuid UUID NULL,
    organizacao_id BIGINT NOT NULL,
    pessoa_id BIGINT NOT NULL,
    papel_pessoa_id BIGINT NOT NULL,
    empresa_id BIGINT NOT NULL,
    data_inicio DATE NOT NULL,
    data_fim DATE NULL,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_pessoa_papel PRIMARY KEY (id),
    CONSTRAINT fk_pessoa_papel_organizacao FOREIGN KEY (organizacao_id) REFERENCES organizacional.organizacao (id),
    CONSTRAINT fk_pessoa_papel_pessoa FOREIGN KEY (organizacao_id,pessoa_id) REFERENCES cadastro.pessoa (organizacao_id,id),
    CONSTRAINT fk_pessoa_papel_papel_pessoa FOREIGN KEY (papel_pessoa_id) REFERENCES cadastro.papel_pessoa (id),
    CONSTRAINT fk_pessoa_papel_empresa FOREIGN KEY (organizacao_id,empresa_id) REFERENCES organizacional.empresa (organizacao_id,id),
    CONSTRAINT ck_pessoa_papel_versao CHECK (versao >= 1),
    CONSTRAINT ck_pessoa_papel_1 CHECK (data_fim >= data_inicio)
);

CREATE UNIQUE INDEX ux_pessoa_papel_uuid ON cadastro.pessoa_papel (uuid) WHERE uuid IS NOT NULL;

CREATE UNIQUE INDEX ux_pessoa_papel_ativo ON cadastro.pessoa_papel (pessoa_id,papel_pessoa_id,empresa_id) WHERE ativo = TRUE;

CREATE TABLE cadastro.pessoa_atividade_economica (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    uuid UUID NULL,
    pessoa_id BIGINT NOT NULL,
    atividade_economica_id BIGINT NOT NULL,
    principal BOOLEAN NOT NULL DEFAULT FALSE,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_pessoa_atividade_economica PRIMARY KEY (id),
    CONSTRAINT fk_pessoa_atividade_economica_pessoa FOREIGN KEY (pessoa_id) REFERENCES cadastro.pessoa (id),
    CONSTRAINT fk_pessoa_atividade_economica_atividade_economica FOREIGN KEY (atividade_economica_id) REFERENCES cadastro.atividade_economica (id),
    CONSTRAINT ck_pessoa_atividade_economica_versao CHECK (versao >= 1)
);

CREATE UNIQUE INDEX ux_pessoa_atividade_economica_uuid ON cadastro.pessoa_atividade_economica (uuid) WHERE uuid IS NOT NULL;

CREATE UNIQUE INDEX ux_pessoa_atividade_economica_ativo ON cadastro.pessoa_atividade_economica (pessoa_id,atividade_economica_id) WHERE ativo = TRUE;

CREATE UNIQUE INDEX ux_pessoa_atividade_economica_principal ON cadastro.pessoa_atividade_economica (pessoa_id) WHERE ativo = TRUE AND principal = TRUE;

ALTER TABLE cadastro.tipo_endereco ADD CONSTRAINT fk_tipo_endereco_organizacao FOREIGN KEY (organizacao_id) REFERENCES organizacional.organizacao (id);

ALTER TABLE cadastro.tipo_contato ADD CONSTRAINT fk_tipo_contato_organizacao FOREIGN KEY (organizacao_id) REFERENCES organizacional.organizacao (id);

ALTER TABLE cadastro.tipo_documento ADD CONSTRAINT fk_tipo_documento_organizacao FOREIGN KEY (organizacao_id) REFERENCES organizacional.organizacao (id);

ALTER TABLE cadastro.tipo_relacionamento ADD CONSTRAINT fk_tipo_relacionamento_organizacao FOREIGN KEY (organizacao_id) REFERENCES organizacional.organizacao (id);

ALTER TABLE cadastro.papel_pessoa ADD CONSTRAINT fk_papel_pessoa_organizacao FOREIGN KEY (organizacao_id) REFERENCES organizacional.organizacao (id);

ALTER TABLE cadastro.unidade_medida ADD CONSTRAINT fk_unidade_medida_organizacao FOREIGN KEY (organizacao_id) REFERENCES organizacional.organizacao (id);

ALTER TABLE cadastro.feriado ADD CONSTRAINT fk_feriado_organizacao FOREIGN KEY (organizacao_id) REFERENCES organizacional.organizacao (id);
