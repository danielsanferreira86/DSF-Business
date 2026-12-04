 -- Transaction controlled by DSF Database Migrator.

CREATE TABLE core.historico_atualizacao (
    id BIGINT IDENTITY(1,1) NOT NULL,
    uuid UNIQUEIDENTIFIER NOT NULL,
    implantacao_id BIGINT NOT NULL,
    versao_anterior NVARCHAR(50) NULL,
    versao_nova NVARCHAR(50) NOT NULL,
    revisao_banco_anterior NVARCHAR(7) NULL,
    revisao_banco_nova NVARCHAR(7) NULL,
    build NVARCHAR(50) NULL,
    commit_hash NVARCHAR(64) NULL,
    iniciada_em_utc DATETIMEOFFSET(6) NOT NULL,
    finalizada_em_utc DATETIMEOFFSET(6) NULL,
    usuario_id BIGINT NULL,
    identidade_tecnica NVARCHAR(150) NULL,
    resultado SMALLINT NOT NULL,
    correlacao_uuid UNIQUEIDENTIFIER NOT NULL,
    mensagem_erro NVARCHAR(MAX) NULL,
    CONSTRAINT pk_historico_atualizacao PRIMARY KEY (id)
);

CREATE UNIQUE INDEX ux_historico_atualizacao_uuid ON core.historico_atualizacao (uuid);

CREATE TABLE core.historico_carga_dados (
    id BIGINT IDENTITY(1,1) NOT NULL,
    uuid UNIQUEIDENTIFIER NOT NULL,
    implantacao_id BIGINT NOT NULL,
    codigo_carga NVARCHAR(100) NOT NULL,
    tipo_carga SMALLINT NOT NULL,
    origem NVARCHAR(150) NOT NULL,
    entidade NVARCHAR(150) NOT NULL,
    criterios NVARCHAR(MAX) NULL,
    iniciada_em_utc DATETIMEOFFSET(6) NOT NULL,
    finalizada_em_utc DATETIMEOFFSET(6) NULL,
    usuario_id BIGINT NULL,
    identidade_tecnica NVARCHAR(150) NULL,
    quantidade_processada BIGINT NOT NULL DEFAULT 0,
    quantidade_inserida BIGINT NOT NULL DEFAULT 0,
    quantidade_atualizada BIGINT NOT NULL DEFAULT 0,
    quantidade_ignorada BIGINT NOT NULL DEFAULT 0,
    quantidade_falha BIGINT NOT NULL DEFAULT 0,
    resultado SMALLINT NOT NULL,
    historico_script_id BIGINT NULL,
    correlacao_uuid UNIQUEIDENTIFIER NOT NULL,
    mensagem_erro NVARCHAR(MAX) NULL,
    CONSTRAINT pk_historico_carga_dados PRIMARY KEY (id),
    CONSTRAINT ck_historico_carga_tipo CHECK (tipo_carga IN (1,2,3,4)),
    CONSTRAINT ck_historico_carga_quantidades CHECK (quantidade_processada >= 0 AND quantidade_inserida >= 0 AND quantidade_atualizada >= 0 AND quantidade_ignorada >= 0 AND quantidade_falha >= 0)
);

CREATE UNIQUE INDEX ux_historico_carga_dados_uuid ON core.historico_carga_dados (uuid);

CREATE TABLE core.parametro_categoria (
    id BIGINT IDENTITY(1,1) NOT NULL,
    codigo NVARCHAR(50) NOT NULL,
    nome NVARCHAR(100) NOT NULL,
    descricao NVARCHAR(500) NULL,
    ativo BIT NOT NULL DEFAULT 1,
    criado_em_utc DATETIMEOFFSET(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc DATETIMEOFFSET(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_parametro_categoria PRIMARY KEY (id),
    CONSTRAINT ck_parametro_categoria_versao CHECK (versao >= 1),
    CONSTRAINT uq_parametro_categoria_1 UNIQUE (codigo)
);

CREATE TABLE core.parametro_definicao (
    id BIGINT IDENTITY(1,1) NOT NULL,
    modulo_id BIGINT NOT NULL,
    categoria_id BIGINT NOT NULL,
    codigo NVARCHAR(150) NOT NULL,
    nome NVARCHAR(150) NOT NULL,
    descricao NVARCHAR(MAX) NULL,
    tipo_dado SMALLINT NOT NULL,
    valor_padrao NVARCHAR(MAX) NULL,
    valor_minimo NVARCHAR(MAX) NULL,
    valor_maximo NVARCHAR(MAX) NULL,
    obrigatorio BIT NOT NULL,
    sensivel BIT NOT NULL,
    editavel BIT NOT NULL,
    exige_reinicio BIT NOT NULL,
    exige_justificativa BIT NOT NULL,
    permissao_id BIGINT NULL,
    ativo BIT NOT NULL DEFAULT 1,
    criado_em_utc DATETIMEOFFSET(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc DATETIMEOFFSET(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_parametro_definicao PRIMARY KEY (id),
    CONSTRAINT ck_parametro_definicao_versao CHECK (versao >= 1),
    CONSTRAINT uq_parametro_definicao_1 UNIQUE (codigo)
);

CREATE TABLE core.parametro_escopo (
    id BIGINT IDENTITY(1,1) NOT NULL,
    parametro_definicao_id BIGINT NOT NULL,
    tipo_escopo SMALLINT NOT NULL,
    criado_em_utc DATETIMEOFFSET(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc DATETIMEOFFSET(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_parametro_escopo PRIMARY KEY (id),
    CONSTRAINT ck_parametro_escopo_versao CHECK (versao >= 1),
    CONSTRAINT uq_parametro_escopo_1 UNIQUE (parametro_definicao_id,tipo_escopo)
);

CREATE TABLE core.parametro_valor (
    id BIGINT IDENTITY(1,1) NOT NULL,
    uuid UNIQUEIDENTIFIER NULL,
    parametro_definicao_id BIGINT NOT NULL,
    tipo_escopo SMALLINT NOT NULL,
    implantacao_id BIGINT NOT NULL,
    organizacao_id BIGINT NULL,
    empresa_id BIGINT NULL,
    estabelecimento_id BIGINT NULL,
    valor NVARCHAR(MAX) NOT NULL,
    criado_em_utc DATETIMEOFFSET(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc DATETIMEOFFSET(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_parametro_valor PRIMARY KEY (id),
    CONSTRAINT ck_parametro_valor_versao CHECK (versao >= 1)
);

CREATE UNIQUE INDEX ux_parametro_valor_uuid ON core.parametro_valor (uuid) WHERE uuid IS NOT NULL;

CREATE TABLE core.parametro_opcao (
    id BIGINT IDENTITY(1,1) NOT NULL,
    parametro_definicao_id BIGINT NOT NULL,
    codigo NVARCHAR(50) NOT NULL,
    descricao NVARCHAR(150) NOT NULL,
    ordem INT NOT NULL,
    ativo BIT NOT NULL DEFAULT 1,
    criado_em_utc DATETIMEOFFSET(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc DATETIMEOFFSET(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_parametro_opcao PRIMARY KEY (id),
    CONSTRAINT ck_parametro_opcao_versao CHECK (versao >= 1),
    CONSTRAINT uq_parametro_opcao_1 UNIQUE (parametro_definicao_id,codigo)
);

CREATE TABLE core.preferencia_usuario (
    id BIGINT IDENTITY(1,1) NOT NULL,
    usuario_id BIGINT NOT NULL,
    parametro_definicao_id BIGINT NOT NULL,
    valor NVARCHAR(MAX) NOT NULL,
    criado_em_utc DATETIMEOFFSET(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc DATETIMEOFFSET(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_preferencia_usuario PRIMARY KEY (id),
    CONSTRAINT ck_preferencia_usuario_versao CHECK (versao >= 1),
    CONSTRAINT uq_preferencia_usuario_1 UNIQUE (usuario_id,parametro_definicao_id)
);

ALTER TABLE core.historico_atualizacao ADD CONSTRAINT fk_historico_atualizacao_implantacao_id FOREIGN KEY (implantacao_id) REFERENCES core.implantacao (id);

ALTER TABLE core.historico_atualizacao ADD CONSTRAINT fk_historico_atualizacao_usuario_id FOREIGN KEY (usuario_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.historico_carga_dados ADD CONSTRAINT fk_historico_carga_dados_implantacao_id FOREIGN KEY (implantacao_id) REFERENCES core.implantacao (id);

ALTER TABLE core.historico_carga_dados ADD CONSTRAINT fk_historico_carga_dados_usuario_id FOREIGN KEY (usuario_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.historico_carga_dados ADD CONSTRAINT fk_historico_carga_dados_historico_script_id FOREIGN KEY (historico_script_id) REFERENCES core.historico_script (id);

ALTER TABLE core.parametro_categoria ADD CONSTRAINT fk_parametro_categoria_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.parametro_categoria ADD CONSTRAINT fk_parametro_categoria_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.parametro_definicao ADD CONSTRAINT fk_parametro_definicao_modulo_id FOREIGN KEY (modulo_id) REFERENCES core.modulo (id);

ALTER TABLE core.parametro_definicao ADD CONSTRAINT fk_parametro_definicao_categoria_id FOREIGN KEY (categoria_id) REFERENCES core.parametro_categoria (id);

ALTER TABLE core.parametro_definicao ADD CONSTRAINT fk_parametro_definicao_permissao_id FOREIGN KEY (permissao_id) REFERENCES seguranca.permissao (id);

ALTER TABLE core.parametro_definicao ADD CONSTRAINT fk_parametro_definicao_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.parametro_definicao ADD CONSTRAINT fk_parametro_definicao_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.parametro_escopo ADD CONSTRAINT fk_parametro_escopo_parametro_definicao_id FOREIGN KEY (parametro_definicao_id) REFERENCES core.parametro_definicao (id);

ALTER TABLE core.parametro_escopo ADD CONSTRAINT fk_parametro_escopo_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.parametro_escopo ADD CONSTRAINT fk_parametro_escopo_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.parametro_valor ADD CONSTRAINT fk_parametro_valor_parametro_definicao_id FOREIGN KEY (parametro_definicao_id) REFERENCES core.parametro_definicao (id);

ALTER TABLE core.parametro_valor ADD CONSTRAINT fk_parametro_valor_implantacao_id FOREIGN KEY (implantacao_id) REFERENCES core.implantacao (id);

ALTER TABLE core.parametro_valor ADD CONSTRAINT fk_parametro_valor_organizacao_id FOREIGN KEY (organizacao_id) REFERENCES organizacional.organizacao (id);

ALTER TABLE core.parametro_valor ADD CONSTRAINT fk_parametro_valor_empresa_id FOREIGN KEY (empresa_id) REFERENCES organizacional.empresa (id);

ALTER TABLE core.parametro_valor ADD CONSTRAINT fk_parametro_valor_estabelecimento_id FOREIGN KEY (estabelecimento_id) REFERENCES organizacional.estabelecimento (id);

ALTER TABLE core.parametro_valor ADD CONSTRAINT fk_parametro_valor_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.parametro_valor ADD CONSTRAINT fk_parametro_valor_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.parametro_opcao ADD CONSTRAINT fk_parametro_opcao_parametro_definicao_id FOREIGN KEY (parametro_definicao_id) REFERENCES core.parametro_definicao (id);

ALTER TABLE core.parametro_opcao ADD CONSTRAINT fk_parametro_opcao_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.parametro_opcao ADD CONSTRAINT fk_parametro_opcao_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.preferencia_usuario ADD CONSTRAINT fk_preferencia_usuario_usuario_id FOREIGN KEY (usuario_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.preferencia_usuario ADD CONSTRAINT fk_preferencia_usuario_parametro_definicao_id FOREIGN KEY (parametro_definicao_id) REFERENCES core.parametro_definicao (id);

ALTER TABLE core.preferencia_usuario ADD CONSTRAINT fk_preferencia_usuario_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.preferencia_usuario ADD CONSTRAINT fk_preferencia_usuario_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.historico_script ADD CONSTRAINT fk_historico_script_atualizacao FOREIGN KEY (historico_atualizacao_id) REFERENCES core.historico_atualizacao (id);
