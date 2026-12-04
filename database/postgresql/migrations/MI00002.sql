-- MI00002 | Estrutura de implantacao
-- Executor owns transaction and history. No seed or application grants.
CREATE TABLE core.implantacao (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    uuid UUID NOT NULL,
    codigo VARCHAR(50) NOT NULL,
    descricao VARCHAR(150) NOT NULL,
    situacao SMALLINT NOT NULL,
    implantado_em_utc TIMESTAMPTZ(6) NULL,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_implantacao PRIMARY KEY (id),
    CONSTRAINT uq_implantacao_uuid UNIQUE (uuid),
    CONSTRAINT uq_implantacao_codigo UNIQUE (codigo),
    CONSTRAINT ck_implantacao_situacao CHECK (situacao BETWEEN 1 AND 7),
    CONSTRAINT ck_implantacao_versao CHECK (versao >= 1)
);
CREATE UNIQUE INDEX ux_implantacao_singleton ON core.implantacao ((1));
CREATE TABLE core.configuracao_implantacao (
    implantacao_id BIGINT NOT NULL,
    perfil_implantacao SMALLINT NOT NULL,
    estrategia_identificacao SMALLINT NOT NULL,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_configuracao_implantacao PRIMARY KEY (implantacao_id),
    CONSTRAINT fk_configuracao_implantacao_implantacao FOREIGN KEY (implantacao_id) REFERENCES core.implantacao(id),
    CONSTRAINT ck_configuracao_implantacao_perfil CHECK (perfil_implantacao IN (1,2,3)),
    CONSTRAINT ck_configuracao_implantacao_estrategia CHECK (estrategia_identificacao IN (1,2) AND (perfil_implantacao = 1 OR estrategia_identificacao = 2)),
    CONSTRAINT ck_configuracao_implantacao_versao CHECK (versao >= 1)
);
CREATE TABLE core.capacidade (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    codigo VARCHAR(50) NOT NULL,
    nome VARCHAR(100) NOT NULL,
    descricao VARCHAR(500) NOT NULL,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_capacidade PRIMARY KEY (id),
    CONSTRAINT uq_capacidade_codigo UNIQUE (codigo),
    CONSTRAINT ck_capacidade_versao CHECK (versao >= 1)
);
CREATE TABLE core.implantacao_capacidade (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    implantacao_id BIGINT NOT NULL,
    capacidade_id BIGINT NOT NULL,
    habilitada BOOLEAN NOT NULL DEFAULT FALSE,
    habilitada_em_utc TIMESTAMPTZ(6) NULL,
    habilitada_por_id BIGINT NULL,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_implantacao_capacidade PRIMARY KEY (id),
    CONSTRAINT fk_implantacao_capacidade_implantacao FOREIGN KEY (implantacao_id) REFERENCES core.implantacao(id),
    CONSTRAINT fk_implantacao_capacidade_capacidade FOREIGN KEY (capacidade_id) REFERENCES core.capacidade(id),
    CONSTRAINT uq_implantacao_capacidade UNIQUE (implantacao_id, capacidade_id),
    CONSTRAINT ck_implantacao_capacidade_versao CHECK (versao >= 1)
);
-- User foreign keys deferred until seguranca.usuario exists.
