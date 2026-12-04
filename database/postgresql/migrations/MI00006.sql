-- MI00006 - Compartilhamento e modulos empresariais
-- Transaction controlled by DSF Database Migrator.

CREATE TABLE organizacional.empresa_modulo (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    empresa_id BIGINT NOT NULL,
    modulo_id BIGINT NOT NULL,
    habilitado BOOLEAN NOT NULL DEFAULT FALSE,
    habilitado_em_utc TIMESTAMPTZ(6) NULL,
    habilitado_por_id BIGINT NULL,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_empresa_modulo PRIMARY KEY (id),
    CONSTRAINT fk_empresa_modulo_empresa FOREIGN KEY (empresa_id) REFERENCES organizacional.empresa (id),
    CONSTRAINT fk_empresa_modulo_modulo FOREIGN KEY (modulo_id) REFERENCES core.modulo (id),
    CONSTRAINT uq_empresa_modulo_1 UNIQUE (empresa_id,modulo_id),
    CONSTRAINT ck_empresa_modulo_versao CHECK (versao >= 1)
);

CREATE TABLE organizacional.grupo_compartilhamento (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    uuid UUID NULL,
    organizacao_id BIGINT NOT NULL,
    codigo VARCHAR(50) NOT NULL,
    nome VARCHAR(150) NOT NULL,
    descricao VARCHAR(500) NULL,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_grupo_compartilhamento PRIMARY KEY (id),
    CONSTRAINT fk_grupo_compartilhamento_organizacao FOREIGN KEY (organizacao_id) REFERENCES organizacional.organizacao (id),
    CONSTRAINT uq_grupo_compartilhamento_1 UNIQUE (organizacao_id,codigo),
    CONSTRAINT uq_grupo_compartilhamento_2 UNIQUE (organizacao_id,id),
    CONSTRAINT ck_grupo_compartilhamento_versao CHECK (versao >= 1)
);

CREATE UNIQUE INDEX ux_grupo_compartilhamento_uuid ON organizacional.grupo_compartilhamento (uuid) WHERE uuid IS NOT NULL;

CREATE TABLE organizacional.grupo_compartilhamento_membro (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    organizacao_id BIGINT NOT NULL,
    grupo_compartilhamento_id BIGINT NOT NULL,
    estabelecimento_id BIGINT NOT NULL,
    inicio_em_utc TIMESTAMPTZ(6) NOT NULL,
    fim_em_utc TIMESTAMPTZ(6) NULL,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_grupo_compartilhamento_membro PRIMARY KEY (id),
    CONSTRAINT fk_grupo_compartilhamento_membro_organizacao FOREIGN KEY (organizacao_id) REFERENCES organizacional.organizacao (id),
    CONSTRAINT fk_grupo_compartilhamento_membro_grupo_compartilhamento FOREIGN KEY (organizacao_id,grupo_compartilhamento_id) REFERENCES organizacional.grupo_compartilhamento (organizacao_id,id),
    CONSTRAINT fk_grupo_compartilhamento_membro_estabelecimento FOREIGN KEY (organizacao_id,estabelecimento_id) REFERENCES organizacional.estabelecimento (organizacao_id,id),
    CONSTRAINT ck_grupo_compartilhamento_membro_versao CHECK (versao >= 1),
    CONSTRAINT ck_grupo_compartilhamento_membro_1 CHECK (fim_em_utc >= inicio_em_utc)
);

CREATE UNIQUE INDEX ux_grupo_compartilhamento_membro_ativo ON organizacional.grupo_compartilhamento_membro (grupo_compartilhamento_id,estabelecimento_id) WHERE ativo = TRUE;

CREATE TABLE organizacional.dominio_compartilhamento (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    modulo_id BIGINT NOT NULL,
    codigo VARCHAR(50) NOT NULL,
    nome VARCHAR(100) NOT NULL,
    descricao VARCHAR(500) NOT NULL,
    ativo BOOLEAN NOT NULL,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_dominio_compartilhamento PRIMARY KEY (id),
    CONSTRAINT fk_dominio_compartilhamento_modulo FOREIGN KEY (modulo_id) REFERENCES core.modulo (id),
    CONSTRAINT uq_dominio_compartilhamento_1 UNIQUE (codigo),
    CONSTRAINT ck_dominio_compartilhamento_versao CHECK (versao >= 1)
);

CREATE TABLE organizacional.politica_compartilhamento (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    uuid UUID NULL,
    organizacao_id BIGINT NOT NULL,
    dominio_compartilhamento_id BIGINT NOT NULL,
    estrategia SMALLINT NOT NULL,
    empresa_id BIGINT NULL,
    estabelecimento_id BIGINT NULL,
    grupo_compartilhamento_id BIGINT NULL,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_politica_compartilhamento PRIMARY KEY (id),
    CONSTRAINT fk_politica_compartilhamento_organizacao FOREIGN KEY (organizacao_id) REFERENCES organizacional.organizacao (id),
    CONSTRAINT fk_politica_compartilhamento_dominio_compartilhamento FOREIGN KEY (dominio_compartilhamento_id) REFERENCES organizacional.dominio_compartilhamento (id),
    CONSTRAINT fk_politica_compartilhamento_empresa FOREIGN KEY (organizacao_id,empresa_id) REFERENCES organizacional.empresa (organizacao_id,id),
    CONSTRAINT fk_politica_compartilhamento_estabelecimento FOREIGN KEY (organizacao_id,estabelecimento_id) REFERENCES organizacional.estabelecimento (organizacao_id,id),
    CONSTRAINT fk_politica_compartilhamento_grupo_compartilhamento FOREIGN KEY (organizacao_id,grupo_compartilhamento_id) REFERENCES organizacional.grupo_compartilhamento (organizacao_id,id),
    CONSTRAINT ck_politica_compartilhamento_versao CHECK (versao >= 1),
    CONSTRAINT ck_politica_compartilhamento_1 CHECK ((estrategia IN (1,2) AND empresa_id IS NULL AND estabelecimento_id IS NULL AND grupo_compartilhamento_id IS NULL) OR (estrategia = 3 AND empresa_id IS NOT NULL AND estabelecimento_id IS NULL AND grupo_compartilhamento_id IS NULL) OR (estrategia = 4 AND empresa_id IS NULL AND estabelecimento_id IS NOT NULL AND grupo_compartilhamento_id IS NULL) OR (estrategia = 5 AND empresa_id IS NULL AND estabelecimento_id IS NULL AND grupo_compartilhamento_id IS NOT NULL))
);

CREATE UNIQUE INDEX ux_politica_compartilhamento_uuid ON organizacional.politica_compartilhamento (uuid) WHERE uuid IS NOT NULL;
