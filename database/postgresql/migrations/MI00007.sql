 -- Transaction controlled by DSF Database Migrator.

CREATE TABLE seguranca.usuario (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    uuid UUID NULL,
    organizacao_id BIGINT NULL,
    pessoa_id BIGINT NULL,
    categoria_usuario SMALLINT NOT NULL,
    login VARCHAR(100) NOT NULL,
    nome_exibicao VARCHAR(150) NOT NULL,
    email_autenticacao VARCHAR(250) NULL,
    senha_hash VARCHAR(500) NOT NULL,
    situacao SMALLINT NOT NULL,
    exigir_troca_senha BOOLEAN NOT NULL,
    senha_alterada_em_utc TIMESTAMPTZ(6) NULL,
    ultimo_acesso_em_utc TIMESTAMPTZ(6) NULL,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_usuario PRIMARY KEY (id),
    CONSTRAINT ck_usuario_versao CHECK (versao >= 1),
    CONSTRAINT ck_usuario_categoria CHECK (categoria_usuario IN (1,2,3,4)),
    CONSTRAINT ck_usuario_pessoa CHECK (categoria_usuario <> 4 OR (pessoa_id IS NOT NULL AND organizacao_id IS NOT NULL))
);

CREATE UNIQUE INDEX ux_usuario_uuid ON seguranca.usuario (uuid) WHERE uuid IS NOT NULL;

CREATE TABLE seguranca.perfil (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    uuid UUID NULL,
    organizacao_id BIGINT NULL,
    codigo VARCHAR(50) NOT NULL,
    nome VARCHAR(100) NOT NULL,
    descricao VARCHAR(500) NULL,
    nativo BOOLEAN NOT NULL,
    protegido BOOLEAN NOT NULL,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_perfil PRIMARY KEY (id),
    CONSTRAINT ck_perfil_versao CHECK (versao >= 1)
);

CREATE UNIQUE INDEX ux_perfil_uuid ON seguranca.perfil (uuid) WHERE uuid IS NOT NULL;

CREATE TABLE seguranca.permissao (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    modulo_id BIGINT NOT NULL,
    codigo VARCHAR(150) NOT NULL,
    nome VARCHAR(150) NOT NULL,
    descricao VARCHAR(500) NULL,
    permite_web BOOLEAN NOT NULL,
    permite_mobile BOOLEAN NOT NULL,
    sensivel BOOLEAN NOT NULL,
    delegavel BOOLEAN NOT NULL,
    privilegio_nativo BOOLEAN NOT NULL,
    ativo BOOLEAN NOT NULL,
    CONSTRAINT pk_permissao PRIMARY KEY (id),
    CONSTRAINT uq_permissao_1 UNIQUE (codigo)
);

CREATE TABLE seguranca.usuario_perfil (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    usuario_id BIGINT NOT NULL,
    perfil_id BIGINT NOT NULL,
    empresa_id BIGINT NULL,
    estabelecimento_id BIGINT NULL,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_usuario_perfil PRIMARY KEY (id),
    CONSTRAINT ck_usuario_perfil_versao CHECK (versao >= 1)
);

CREATE TABLE seguranca.perfil_permissao (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    perfil_id BIGINT NOT NULL,
    permissao_id BIGINT NOT NULL,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_perfil_permissao PRIMARY KEY (id),
    CONSTRAINT ck_perfil_permissao_versao CHECK (versao >= 1),
    CONSTRAINT uq_perfil_permissao_1 UNIQUE (perfil_id,permissao_id)
);

CREATE TABLE seguranca.usuario_empresa (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    usuario_id BIGINT NOT NULL,
    empresa_id BIGINT NOT NULL,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_usuario_empresa PRIMARY KEY (id),
    CONSTRAINT ck_usuario_empresa_versao CHECK (versao >= 1),
    CONSTRAINT uq_usuario_empresa_1 UNIQUE (usuario_id,empresa_id)
);

CREATE TABLE seguranca.usuario_estabelecimento (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    usuario_id BIGINT NOT NULL,
    estabelecimento_id BIGINT NOT NULL,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    criado_por_id BIGINT NULL,
    alterado_em_utc TIMESTAMPTZ(6) NULL,
    alterado_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_usuario_estabelecimento PRIMARY KEY (id),
    CONSTRAINT ck_usuario_estabelecimento_versao CHECK (versao >= 1),
    CONSTRAINT uq_usuario_estabelecimento_1 UNIQUE (usuario_id,estabelecimento_id)
);

CREATE TABLE seguranca.usuario_dispositivo (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    uuid UUID NOT NULL,
    usuario_id BIGINT NOT NULL,
    identificador_dispositivo VARCHAR(150) NOT NULL,
    nome_dispositivo VARCHAR(150) NULL,
    plataforma VARCHAR(50) NOT NULL,
    canal_acesso SMALLINT NOT NULL,
    confiavel BOOLEAN NOT NULL,
    primeiro_acesso_em_utc TIMESTAMPTZ(6) NOT NULL,
    ultimo_acesso_em_utc TIMESTAMPTZ(6) NOT NULL,
    revogado_em_utc TIMESTAMPTZ(6) NULL,
    ativo BOOLEAN NOT NULL,
    CONSTRAINT pk_usuario_dispositivo PRIMARY KEY (id),
    CONSTRAINT uq_usuario_dispositivo_1 UNIQUE (usuario_id,identificador_dispositivo)
);

CREATE UNIQUE INDEX ux_usuario_dispositivo_uuid ON seguranca.usuario_dispositivo (uuid);

CREATE TABLE seguranca.usuario_sessao (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    uuid UUID NOT NULL,
    usuario_id BIGINT NOT NULL,
    dispositivo_id BIGINT NOT NULL,
    empresa_id BIGINT NULL,
    estabelecimento_id BIGINT NULL,
    canal_acesso SMALLINT NOT NULL,
    endereco_ip VARCHAR(45) NULL,
    user_agent VARCHAR(500) NULL,
    iniciada_em_utc TIMESTAMPTZ(6) NOT NULL,
    ultima_atividade_em_utc TIMESTAMPTZ(6) NOT NULL,
    expira_em_utc TIMESTAMPTZ(6) NOT NULL,
    encerrada_em_utc TIMESTAMPTZ(6) NULL,
    motivo_encerramento SMALLINT NULL,
    revogada_por_id BIGINT NULL,
    versao BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT pk_usuario_sessao PRIMARY KEY (id),
    CONSTRAINT ck_usuario_sessao_versao CHECK (versao >= 1)
);

CREATE UNIQUE INDEX ux_usuario_sessao_uuid ON seguranca.usuario_sessao (uuid);

CREATE TABLE seguranca.usuario_mfa (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    usuario_id BIGINT NOT NULL,
    tipo_fator SMALLINT NOT NULL,
    segredo_protegido TEXT NULL,
    ativo BOOLEAN NOT NULL,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    confirmado_em_utc TIMESTAMPTZ(6) NULL,
    revogado_em_utc TIMESTAMPTZ(6) NULL,
    CONSTRAINT pk_usuario_mfa PRIMARY KEY (id)
);

CREATE TABLE seguranca.usuario_historico_acesso (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    usuario_id BIGINT NULL,
    sessao_id BIGINT NULL,
    dispositivo_id BIGINT NULL,
    tipo_evento SMALLINT NOT NULL,
    resultado SMALLINT NOT NULL,
    ocorrido_em_utc TIMESTAMPTZ(6) NOT NULL,
    endereco_ip VARCHAR(45) NULL,
    correlacao_uuid UUID NOT NULL,
    CONSTRAINT pk_usuario_historico_acesso PRIMARY KEY (id)
);

CREATE TABLE seguranca.usuario_token (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    usuario_id BIGINT NOT NULL,
    sessao_id BIGINT NULL,
    token_anterior_id BIGINT NULL,
    tipo_token SMALLINT NOT NULL,
    token_hash VARCHAR(500) NOT NULL,
    criado_em_utc TIMESTAMPTZ(6) NOT NULL,
    expira_em_utc TIMESTAMPTZ(6) NOT NULL,
    utilizado_em_utc TIMESTAMPTZ(6) NULL,
    revogado_em_utc TIMESTAMPTZ(6) NULL,
    CONSTRAINT pk_usuario_token PRIMARY KEY (id)
);

ALTER TABLE seguranca.usuario ADD CONSTRAINT fk_usuario_organizacao_id FOREIGN KEY (organizacao_id) REFERENCES organizacional.organizacao (id);

ALTER TABLE seguranca.usuario ADD CONSTRAINT fk_usuario_pessoa_id FOREIGN KEY (pessoa_id) REFERENCES cadastro.pessoa (id);

ALTER TABLE seguranca.usuario ADD CONSTRAINT fk_usuario_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE seguranca.usuario ADD CONSTRAINT fk_usuario_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE seguranca.usuario ADD CONSTRAINT fk_usuario_pessoa_fisica FOREIGN KEY (organizacao_id,pessoa_id) REFERENCES cadastro.pessoa_fisica (organizacao_id,pessoa_id);

ALTER TABLE seguranca.perfil ADD CONSTRAINT fk_perfil_organizacao_id FOREIGN KEY (organizacao_id) REFERENCES organizacional.organizacao (id);

ALTER TABLE seguranca.perfil ADD CONSTRAINT fk_perfil_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE seguranca.perfil ADD CONSTRAINT fk_perfil_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE seguranca.permissao ADD CONSTRAINT fk_permissao_modulo_id FOREIGN KEY (modulo_id) REFERENCES core.modulo (id);

ALTER TABLE seguranca.usuario_perfil ADD CONSTRAINT fk_usuario_perfil_usuario_id FOREIGN KEY (usuario_id) REFERENCES seguranca.usuario (id);

ALTER TABLE seguranca.usuario_perfil ADD CONSTRAINT fk_usuario_perfil_perfil_id FOREIGN KEY (perfil_id) REFERENCES seguranca.perfil (id);

ALTER TABLE seguranca.usuario_perfil ADD CONSTRAINT fk_usuario_perfil_empresa_id FOREIGN KEY (empresa_id) REFERENCES organizacional.empresa (id);

ALTER TABLE seguranca.usuario_perfil ADD CONSTRAINT fk_usuario_perfil_estabelecimento_id FOREIGN KEY (estabelecimento_id) REFERENCES organizacional.estabelecimento (id);

ALTER TABLE seguranca.usuario_perfil ADD CONSTRAINT fk_usuario_perfil_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE seguranca.usuario_perfil ADD CONSTRAINT fk_usuario_perfil_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE seguranca.perfil_permissao ADD CONSTRAINT fk_perfil_permissao_perfil_id FOREIGN KEY (perfil_id) REFERENCES seguranca.perfil (id);

ALTER TABLE seguranca.perfil_permissao ADD CONSTRAINT fk_perfil_permissao_permissao_id FOREIGN KEY (permissao_id) REFERENCES seguranca.permissao (id);

ALTER TABLE seguranca.perfil_permissao ADD CONSTRAINT fk_perfil_permissao_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE seguranca.perfil_permissao ADD CONSTRAINT fk_perfil_permissao_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE seguranca.usuario_empresa ADD CONSTRAINT fk_usuario_empresa_usuario_id FOREIGN KEY (usuario_id) REFERENCES seguranca.usuario (id);

ALTER TABLE seguranca.usuario_empresa ADD CONSTRAINT fk_usuario_empresa_empresa_id FOREIGN KEY (empresa_id) REFERENCES organizacional.empresa (id);

ALTER TABLE seguranca.usuario_empresa ADD CONSTRAINT fk_usuario_empresa_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE seguranca.usuario_empresa ADD CONSTRAINT fk_usuario_empresa_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE seguranca.usuario_estabelecimento ADD CONSTRAINT fk_usuario_estabelecimento_usuario_id FOREIGN KEY (usuario_id) REFERENCES seguranca.usuario (id);

ALTER TABLE seguranca.usuario_estabelecimento ADD CONSTRAINT fk_usuario_estabelecimento_estabelecimento_id FOREIGN KEY (estabelecimento_id) REFERENCES organizacional.estabelecimento (id);

ALTER TABLE seguranca.usuario_estabelecimento ADD CONSTRAINT fk_usuario_estabelecimento_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE seguranca.usuario_estabelecimento ADD CONSTRAINT fk_usuario_estabelecimento_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE seguranca.usuario_dispositivo ADD CONSTRAINT fk_usuario_dispositivo_usuario_id FOREIGN KEY (usuario_id) REFERENCES seguranca.usuario (id);

ALTER TABLE seguranca.usuario_sessao ADD CONSTRAINT fk_usuario_sessao_usuario_id FOREIGN KEY (usuario_id) REFERENCES seguranca.usuario (id);

ALTER TABLE seguranca.usuario_sessao ADD CONSTRAINT fk_usuario_sessao_dispositivo_id FOREIGN KEY (dispositivo_id) REFERENCES seguranca.usuario_dispositivo (id);

ALTER TABLE seguranca.usuario_sessao ADD CONSTRAINT fk_usuario_sessao_empresa_id FOREIGN KEY (empresa_id) REFERENCES organizacional.empresa (id);

ALTER TABLE seguranca.usuario_sessao ADD CONSTRAINT fk_usuario_sessao_estabelecimento_id FOREIGN KEY (estabelecimento_id) REFERENCES organizacional.estabelecimento (id);

ALTER TABLE seguranca.usuario_sessao ADD CONSTRAINT fk_usuario_sessao_revogada_por_id FOREIGN KEY (revogada_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE seguranca.usuario_mfa ADD CONSTRAINT fk_usuario_mfa_usuario_id FOREIGN KEY (usuario_id) REFERENCES seguranca.usuario (id);

ALTER TABLE seguranca.usuario_historico_acesso ADD CONSTRAINT fk_usuario_historico_acesso_usuario_id FOREIGN KEY (usuario_id) REFERENCES seguranca.usuario (id);

ALTER TABLE seguranca.usuario_historico_acesso ADD CONSTRAINT fk_usuario_historico_acesso_sessao_id FOREIGN KEY (sessao_id) REFERENCES seguranca.usuario_sessao (id);

ALTER TABLE seguranca.usuario_historico_acesso ADD CONSTRAINT fk_usuario_historico_acesso_dispositivo_id FOREIGN KEY (dispositivo_id) REFERENCES seguranca.usuario_dispositivo (id);

ALTER TABLE seguranca.usuario_token ADD CONSTRAINT fk_usuario_token_usuario_id FOREIGN KEY (usuario_id) REFERENCES seguranca.usuario (id);

ALTER TABLE seguranca.usuario_token ADD CONSTRAINT fk_usuario_token_sessao_id FOREIGN KEY (sessao_id) REFERENCES seguranca.usuario_sessao (id);

ALTER TABLE seguranca.usuario_token ADD CONSTRAINT fk_usuario_token_token_anterior_id FOREIGN KEY (token_anterior_id) REFERENCES seguranca.usuario_token (id);

ALTER TABLE core.implantacao ADD CONSTRAINT fk_implantacao_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.implantacao ADD CONSTRAINT fk_implantacao_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.configuracao_implantacao ADD CONSTRAINT fk_configuracao_implantacao_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.configuracao_implantacao ADD CONSTRAINT fk_configuracao_implantacao_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.implantacao_capacidade ADD CONSTRAINT fk_implantacao_capacidade_habilitada_por_id FOREIGN KEY (habilitada_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.implantacao_capacidade ADD CONSTRAINT fk_implantacao_capacidade_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.implantacao_capacidade ADD CONSTRAINT fk_implantacao_capacidade_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.implantacao_modulo ADD CONSTRAINT fk_implantacao_modulo_autorizado_por_id FOREIGN KEY (autorizado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.implantacao_modulo ADD CONSTRAINT fk_implantacao_modulo_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.implantacao_modulo ADD CONSTRAINT fk_implantacao_modulo_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE core.historico_script ADD CONSTRAINT fk_historico_script_usuario_id FOREIGN KEY (usuario_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.pais ADD CONSTRAINT fk_pais_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.pais ADD CONSTRAINT fk_pais_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.estado ADD CONSTRAINT fk_estado_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.estado ADD CONSTRAINT fk_estado_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.cidade ADD CONSTRAINT fk_cidade_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.cidade ADD CONSTRAINT fk_cidade_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.pessoa ADD CONSTRAINT fk_pessoa_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.pessoa ADD CONSTRAINT fk_pessoa_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.pessoa_endereco ADD CONSTRAINT fk_pessoa_endereco_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.pessoa_endereco ADD CONSTRAINT fk_pessoa_endereco_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.pessoa_contato ADD CONSTRAINT fk_pessoa_contato_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.pessoa_contato ADD CONSTRAINT fk_pessoa_contato_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.pessoa_documento ADD CONSTRAINT fk_pessoa_documento_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.pessoa_documento ADD CONSTRAINT fk_pessoa_documento_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.pessoa_relacionamento ADD CONSTRAINT fk_pessoa_relacionamento_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.pessoa_relacionamento ADD CONSTRAINT fk_pessoa_relacionamento_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.pessoa_papel ADD CONSTRAINT fk_pessoa_papel_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.pessoa_papel ADD CONSTRAINT fk_pessoa_papel_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.pessoa_atividade_economica ADD CONSTRAINT fk_pessoa_atividade_economica_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.pessoa_atividade_economica ADD CONSTRAINT fk_pessoa_atividade_economica_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.tipo_endereco ADD CONSTRAINT fk_tipo_endereco_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.tipo_endereco ADD CONSTRAINT fk_tipo_endereco_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.tipo_contato ADD CONSTRAINT fk_tipo_contato_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.tipo_contato ADD CONSTRAINT fk_tipo_contato_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.tipo_documento ADD CONSTRAINT fk_tipo_documento_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.tipo_documento ADD CONSTRAINT fk_tipo_documento_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.tipo_relacionamento ADD CONSTRAINT fk_tipo_relacionamento_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.tipo_relacionamento ADD CONSTRAINT fk_tipo_relacionamento_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.papel_pessoa ADD CONSTRAINT fk_papel_pessoa_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.papel_pessoa ADD CONSTRAINT fk_papel_pessoa_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.unidade_medida ADD CONSTRAINT fk_unidade_medida_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.unidade_medida ADD CONSTRAINT fk_unidade_medida_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.moeda ADD CONSTRAINT fk_moeda_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.moeda ADD CONSTRAINT fk_moeda_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.atividade_economica ADD CONSTRAINT fk_atividade_economica_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.atividade_economica ADD CONSTRAINT fk_atividade_economica_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.natureza_juridica ADD CONSTRAINT fk_natureza_juridica_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.natureza_juridica ADD CONSTRAINT fk_natureza_juridica_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.feriado ADD CONSTRAINT fk_feriado_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE cadastro.feriado ADD CONSTRAINT fk_feriado_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE organizacional.organizacao ADD CONSTRAINT fk_organizacao_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE organizacional.organizacao ADD CONSTRAINT fk_organizacao_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE organizacional.empresa ADD CONSTRAINT fk_empresa_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE organizacional.empresa ADD CONSTRAINT fk_empresa_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE organizacional.estabelecimento ADD CONSTRAINT fk_estabelecimento_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE organizacional.estabelecimento ADD CONSTRAINT fk_estabelecimento_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE organizacional.empresa_modulo ADD CONSTRAINT fk_empresa_modulo_habilitado_por_id FOREIGN KEY (habilitado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE organizacional.empresa_modulo ADD CONSTRAINT fk_empresa_modulo_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE organizacional.empresa_modulo ADD CONSTRAINT fk_empresa_modulo_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE organizacional.grupo_compartilhamento ADD CONSTRAINT fk_grupo_compartilhamento_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE organizacional.grupo_compartilhamento ADD CONSTRAINT fk_grupo_compartilhamento_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE organizacional.grupo_compartilhamento_membro ADD CONSTRAINT fk_grupo_compartilhamento_membro_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE organizacional.grupo_compartilhamento_membro ADD CONSTRAINT fk_grupo_compartilhamento_membro_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE organizacional.politica_compartilhamento ADD CONSTRAINT fk_politica_compartilhamento_criado_por_id FOREIGN KEY (criado_por_id) REFERENCES seguranca.usuario (id);

ALTER TABLE organizacional.politica_compartilhamento ADD CONSTRAINT fk_politica_compartilhamento_alterado_por_id FOREIGN KEY (alterado_por_id) REFERENCES seguranca.usuario (id);
