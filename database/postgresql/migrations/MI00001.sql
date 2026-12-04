-- MI00001 | Bootstrap estrutural
-- Executor owns transaction, lock and history registration. Do not run manually.
CREATE SCHEMA core;
CREATE SCHEMA seguranca;
CREATE SCHEMA auditoria;
CREATE SCHEMA cadastro;
CREATE SCHEMA organizacional;
CREATE TABLE core.historico_script (
    id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    uuid UUID NOT NULL,
    codigo_script VARCHAR(7) NOT NULL,
    categoria SMALLINT NOT NULL,
    provedor VARCHAR(20) NOT NULL,
    descricao VARCHAR(250) NOT NULL,
    checksum VARCHAR(64) NOT NULL,
    versao_aplicacao VARCHAR(50) NOT NULL,
    iniciado_em_utc TIMESTAMPTZ(6) NOT NULL,
    finalizado_em_utc TIMESTAMPTZ(6) NULL,
    duracao_ms BIGINT NULL,
    resultado SMALLINT NOT NULL,
    usuario_id BIGINT NULL,
    identidade_tecnica VARCHAR(150) NULL,
    historico_atualizacao_id BIGINT NULL,
    correlacao_uuid UUID NOT NULL,
    mensagem_erro TEXT NULL,
    CONSTRAINT pk_historico_script PRIMARY KEY (id),
    CONSTRAINT uq_historico_script_uuid UNIQUE (uuid),
    CONSTRAINT ck_historico_script_categoria CHECK (categoria IN (1,2,3,4)),
    CONSTRAINT ck_historico_script_resultado CHECK (resultado IN (1,2,3,4,5)),
    CONSTRAINT ck_historico_script_provedor CHECK (provedor = 'postgresql'),
    CONSTRAINT ck_historico_script_duracao CHECK (duracao_ms >= 0),
    CONSTRAINT ck_historico_script_periodo CHECK (finalizado_em_utc >= iniciado_em_utc),
    CONSTRAINT ck_historico_script_finalizacao CHECK ((resultado = 1 AND finalizado_em_utc IS NULL AND duracao_ms IS NULL) OR (resultado IN (2,3,4,5) AND finalizado_em_utc IS NOT NULL AND duracao_ms IS NOT NULL)),
    CONSTRAINT ck_historico_script_checksum CHECK (checksum ~ '^[0-9a-f]{64}$'),
    CONSTRAINT ck_historico_script_codigo CHECK (codigo_script ~ ('^' || CASE categoria WHEN 1 THEN 'MI' WHEN 2 THEN 'SE' WHEN 3 THEN 'MT' WHEN 4 THEN 'VD' END || '[0-9]{5}$') AND right(codigo_script,5) <> '00000')
);
CREATE UNIQUE INDEX ux_historico_script_mi_sucesso
    ON core.historico_script (provedor, codigo_script)
    WHERE categoria = 1 AND resultado = 2;
-- Foreign keys usuario_id and historico_atualizacao_id deferred.
