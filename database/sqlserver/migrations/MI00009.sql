-- Transaction controlled by DSF Database Migrator.

CREATE TABLE auditoria.tipo_evento (
    id BIGINT IDENTITY(1,1) NOT NULL,
    modulo_id BIGINT NOT NULL,
    codigo NVARCHAR(150) NOT NULL,
    nome NVARCHAR(150) NOT NULL,
    descricao NVARCHAR(500) NULL,
    nivel_minimo SMALLINT NOT NULL,
    criticidade SMALLINT NOT NULL,
    obrigatorio BIT NOT NULL,
    ativo BIT NOT NULL,
    criado_em_utc DATETIMEOFFSET(6) NOT NULL,
    alterado_em_utc DATETIMEOFFSET(6) NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_tipo_evento PRIMARY KEY (id),
    CONSTRAINT ck_tipo_evento_1 CHECK (nivel_minimo IN (1,2,3)),
    CONSTRAINT ck_tipo_evento_2 CHECK (versao >= 1)
);

CREATE TABLE auditoria.politica_auditoria (
    id BIGINT IDENTITY(1,1) NOT NULL,
    uuid UNIQUEIDENTIFIER NULL,
    implantacao_id BIGINT NOT NULL,
    organizacao_id BIGINT NULL,
    tipo_evento_id BIGINT NOT NULL,
    nivel_auditoria SMALLINT NOT NULL,
    criado_em_utc DATETIMEOFFSET(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc DATETIMEOFFSET(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_politica_auditoria PRIMARY KEY (id),
    CONSTRAINT ck_politica_auditoria_1 CHECK (nivel_auditoria IN (1,2,3)),
    CONSTRAINT ck_politica_auditoria_2 CHECK (versao >= 1)
);

CREATE TABLE auditoria.evento (
    id BIGINT IDENTITY(1,1) NOT NULL,
    uuid UNIQUEIDENTIFIER NOT NULL,
    correlacao_uuid UNIQUEIDENTIFIER NOT NULL,
    implantacao_id BIGINT NULL,
    organizacao_id BIGINT NULL,
    empresa_id BIGINT NULL,
    estabelecimento_id BIGINT NULL,
    usuario_id BIGINT NULL,
    sessao_id BIGINT NULL,
    dispositivo_id BIGINT NULL,
    modulo_id BIGINT NULL,
    tipo_evento_id BIGINT NOT NULL,
    origem SMALLINT NOT NULL,
    canal_acesso SMALLINT NOT NULL,
    entidade NVARCHAR(150) NULL,
    registro_id BIGINT NULL,
    registro_uuid UNIQUEIDENTIFIER NULL,
    operacao NVARCHAR(50) NOT NULL,
    resultado SMALLINT NOT NULL,
    descricao NVARCHAR(MAX) NULL,
    justificativa NVARCHAR(MAX) NULL,
    endereco_ip NVARCHAR(45) NULL,
    identidade_tecnica NVARCHAR(150) NULL,
    versao_aplicacao NVARCHAR(50) NULL,
    ocorrido_em_utc DATETIMEOFFSET(6) NOT NULL,
    CONSTRAINT pk_evento PRIMARY KEY (id),
    CONSTRAINT ck_evento_1 CHECK (origem IN (1,2,3,4,5,6,7,8)),
    CONSTRAINT ck_evento_2 CHECK (resultado IN (1,2,3,4))
);

CREATE TABLE auditoria.evento_detalhe (
    id BIGINT IDENTITY(1,1) NOT NULL,
    evento_id BIGINT NOT NULL,
    campo NVARCHAR(150) NOT NULL,
    tipo_dado SMALLINT NOT NULL,
    valor_anterior NVARCHAR(MAX) NULL,
    valor_novo NVARCHAR(MAX) NULL,
    valor_protegido BIT NOT NULL,
    ordem INT NOT NULL,
    CONSTRAINT pk_evento_detalhe PRIMARY KEY (id)
);

ALTER TABLE auditoria.tipo_evento ADD CONSTRAINT fk_tipo_evento_modulo_id FOREIGN KEY (modulo_id) REFERENCES core.modulo (id);

ALTER TABLE auditoria.politica_auditoria ADD CONSTRAINT fk_politica_auditoria_implantacao_id FOREIGN KEY (implantacao_id) REFERENCES core.implantacao (id);

ALTER TABLE auditoria.politica_auditoria ADD CONSTRAINT fk_politica_auditoria_organizacao_id FOREIGN KEY (organizacao_id) REFERENCES organizacional.organizacao (id);

ALTER TABLE auditoria.politica_auditoria ADD CONSTRAINT fk_politica_auditoria_tipo_evento_id FOREIGN KEY (tipo_evento_id) REFERENCES auditoria.tipo_evento (id);

ALTER TABLE auditoria.politica_auditoria ADD CONSTRAINT fk_politica_auditoria_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE auditoria.politica_auditoria ADD CONSTRAINT fk_politica_auditoria_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE auditoria.evento ADD CONSTRAINT fk_evento_implantacao_id FOREIGN KEY (implantacao_id) REFERENCES core.implantacao (id);

ALTER TABLE auditoria.evento ADD CONSTRAINT fk_evento_organizacao_id FOREIGN KEY (organizacao_id) REFERENCES organizacional.organizacao (id);

ALTER TABLE auditoria.evento ADD CONSTRAINT fk_evento_empresa_id FOREIGN KEY (empresa_id) REFERENCES organizacional.empresa (id);

ALTER TABLE auditoria.evento ADD CONSTRAINT fk_evento_estabelecimento_id FOREIGN KEY (estabelecimento_id) REFERENCES organizacional.estabelecimento (id);

ALTER TABLE auditoria.evento ADD CONSTRAINT fk_evento_usuario_id FOREIGN KEY (usuario_id) REFERENCES seguranca.usuario (id);

ALTER TABLE auditoria.evento ADD CONSTRAINT fk_evento_sessao_id FOREIGN KEY (sessao_id) REFERENCES seguranca.usuario_sessao (id);

ALTER TABLE auditoria.evento ADD CONSTRAINT fk_evento_dispositivo_id FOREIGN KEY (dispositivo_id) REFERENCES seguranca.usuario_dispositivo (id);

ALTER TABLE auditoria.evento ADD CONSTRAINT fk_evento_modulo_id FOREIGN KEY (modulo_id) REFERENCES core.modulo (id);

ALTER TABLE auditoria.evento ADD CONSTRAINT fk_evento_tipo_evento_id FOREIGN KEY (tipo_evento_id) REFERENCES auditoria.tipo_evento (id);

ALTER TABLE auditoria.evento_detalhe ADD CONSTRAINT fk_evento_detalhe_evento_id FOREIGN KEY (evento_id) REFERENCES auditoria.evento (id);

CREATE UNIQUE INDEX ux_tipo_evento_codigo ON auditoria.tipo_evento (codigo);

CREATE UNIQUE INDEX ux_evento_uuid ON auditoria.evento (uuid);

CREATE UNIQUE INDEX ux_politica_auditoria_uuid ON auditoria.politica_auditoria (uuid) WHERE uuid IS NOT NULL;

CREATE UNIQUE INDEX ux_politica_auditoria_implantacao ON auditoria.politica_auditoria (implantacao_id, tipo_evento_id) WHERE organizacao_id IS NULL;

CREATE UNIQUE INDEX ux_politica_auditoria_organizacao ON auditoria.politica_auditoria (implantacao_id, organizacao_id, tipo_evento_id) WHERE organizacao_id IS NOT NULL;
