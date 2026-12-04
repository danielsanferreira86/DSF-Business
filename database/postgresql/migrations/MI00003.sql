-- MI00003 - Modulos e dependencias
-- Transaction controlled by DSF Database Migrator.

CREATE TABLE core.modulo (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    codigo VARCHAR(50) NOT NULL,
    nome VARCHAR(100) NOT NULL,
    descricao VARCHAR(500) NOT NULL,
    nativo BOOLEAN NOT NULL,
    obrigatorio BOOLEAN NOT NULL,
    permite_web BOOLEAN NOT NULL,
    permite_mobile BOOLEAN NOT NULL,
    ativo BOOLEAN NOT NULL,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_modulo PRIMARY KEY (id),
    CONSTRAINT ck_modulo_versao CHECK (versao >= 1),
    CONSTRAINT uq_modulo_codigo UNIQUE (codigo)
);


CREATE TABLE core.modulo_dependencia (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    modulo_id BIGINT NOT NULL,
    modulo_requerido_id BIGINT NOT NULL,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    CONSTRAINT pk_modulo_dependencia PRIMARY KEY (id),
    CONSTRAINT fk_modulo_dependencia_modulo FOREIGN KEY (modulo_id) REFERENCES core.modulo (id),
    CONSTRAINT fk_modulo_dependencia_modulo_requerido FOREIGN KEY (modulo_requerido_id) REFERENCES core.modulo (id),
    CONSTRAINT uq_modulo_dependencia_par UNIQUE (modulo_id, modulo_requerido_id),
    CONSTRAINT ck_modulo_dependencia_autorreferencia CHECK (modulo_id <> modulo_requerido_id)
);


CREATE TABLE core.implantacao_modulo (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    implantacao_id BIGINT NOT NULL,
    modulo_id BIGINT NOT NULL,
    autorizado BOOLEAN NOT NULL DEFAULT FALSE,
    autorizado_em_utc TIMESTAMPTZ(6) NULL,
    autorizado_por_id BIGINT NULL,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_implantacao_modulo PRIMARY KEY (id),
    CONSTRAINT fk_implantacao_modulo_implantacao FOREIGN KEY (implantacao_id) REFERENCES core.implantacao (id),
    CONSTRAINT fk_implantacao_modulo_modulo FOREIGN KEY (modulo_id) REFERENCES core.modulo (id),
    CONSTRAINT ck_implantacao_modulo_versao CHECK (versao >= 1),
    CONSTRAINT uq_implantacao_modulo_par UNIQUE (implantacao_id, modulo_id)
);

