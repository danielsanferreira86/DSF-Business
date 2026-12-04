-- MI00001 | Bootstrap estrutural
-- Executor owns transaction, lock and history registration. Do not run manually.
IF @@TRANCOUNT = 0 THROW 51000, 'MI00001 requires an active transaction.', 1;
EXEC(N'CREATE SCHEMA core');
EXEC(N'CREATE SCHEMA seguranca');
EXEC(N'CREATE SCHEMA auditoria');
EXEC(N'CREATE SCHEMA cadastro');
EXEC(N'CREATE SCHEMA organizacional');
EXEC(N'CREATE TABLE core.historico_script (
    id BIGINT IDENTITY(1,1) NOT NULL,
    uuid UNIQUEIDENTIFIER NOT NULL,
    codigo_script NVARCHAR(7) NOT NULL,
    categoria SMALLINT NOT NULL,
    provedor NVARCHAR(20) NOT NULL,
    descricao NVARCHAR(250) NOT NULL,
    checksum NVARCHAR(64) NOT NULL,
    versao_aplicacao NVARCHAR(50) NOT NULL,
    iniciado_em_utc DATETIMEOFFSET(6) NOT NULL,
    finalizado_em_utc DATETIMEOFFSET(6) NULL,
    duracao_ms BIGINT NULL,
    resultado SMALLINT NOT NULL,
    usuario_id BIGINT NULL,
    identidade_tecnica NVARCHAR(150) NULL,
    historico_atualizacao_id BIGINT NULL,
    correlacao_uuid UNIQUEIDENTIFIER NOT NULL,
    mensagem_erro NVARCHAR(MAX) NULL,
    CONSTRAINT pk_historico_script PRIMARY KEY (id),
    CONSTRAINT uq_historico_script_uuid UNIQUE (uuid),
    CONSTRAINT ck_historico_script_categoria CHECK (categoria IN (1,2,3,4)),
    CONSTRAINT ck_historico_script_resultado CHECK (resultado IN (1,2,3,4,5)),
    CONSTRAINT ck_historico_script_provedor CHECK (provedor COLLATE Latin1_General_100_BIN2 = ''sqlserver''),
    CONSTRAINT ck_historico_script_duracao CHECK (duracao_ms >= 0),
    CONSTRAINT ck_historico_script_periodo CHECK (finalizado_em_utc >= iniciado_em_utc),
    CONSTRAINT ck_historico_script_finalizacao CHECK ((resultado = 1 AND finalizado_em_utc IS NULL AND duracao_ms IS NULL) OR (resultado IN (2,3,4,5) AND finalizado_em_utc IS NOT NULL AND duracao_ms IS NOT NULL)),
    CONSTRAINT ck_historico_script_checksum CHECK (DATALENGTH(checksum) = 128 AND checksum COLLATE Latin1_General_100_BIN2 NOT LIKE ''%[^0-9a-f]%''),
    CONSTRAINT ck_historico_script_codigo CHECK (DATALENGTH(codigo_script) = 14 AND codigo_script COLLATE Latin1_General_100_BIN2 LIKE (CASE categoria WHEN 1 THEN ''MI'' WHEN 2 THEN ''SE'' WHEN 3 THEN ''MT'' WHEN 4 THEN ''VD'' END + ''[0-9][0-9][0-9][0-9][0-9]'') AND RIGHT(codigo_script,5) <> ''00000''),
    CONSTRAINT ck_historico_script_utc CHECK (DATEPART(TZOFFSET,iniciado_em_utc) = 0 AND (finalizado_em_utc IS NULL OR DATEPART(TZOFFSET,finalizado_em_utc) = 0))
);
CREATE UNIQUE INDEX ux_historico_script_mi_sucesso
    ON core.historico_script (provedor, codigo_script)
    WHERE categoria = 1 AND resultado = 2;');
-- Foreign keys usuario_id and historico_atualizacao_id deferred.
