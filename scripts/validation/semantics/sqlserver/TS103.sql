SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;
SET NOCOUNT ON;
SET XACT_ABORT OFF;
IF DB_NAME() COLLATE Latin1_General_100_BIN2 <> 'dsf_business_test'
    OR ORIGINAL_LOGIN() <> 'dsf_test_migrator'
    OR SUSER_SNAME() <> 'dsf_test_migrator'
    OR USER_NAME() <> 'dsf_test_migrator'
    OR ISNULL(CONVERT(nvarchar(128), SERVERPROPERTY('InstanceName')), '') <> 'SQLEXPRESS'
    OR ISNULL(IS_SRVROLEMEMBER('sysadmin'), 1) <> 0
    OR ISNULL(IS_MEMBER('db_owner'), 1) <> 0
    THROW 51000, 'Wrong target', 1;
IF (
    SELECT COUNT(*)
    FROM core.historico_script
    WHERE categoria = 1 AND resultado = 2
) <> 25 OR EXISTS (
    SELECT 1
    FROM core.implantacao
)
    THROW 51001, 'Unexpected TEST baseline', 1;

DECLARE @module bigint;
DECLARE @event_type bigint;
DECLARE @correlation uniqueidentifier = NEWID();
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO core.modulo (
        codigo,
        nome,
        descricao,
        nativo,
        obrigatorio,
        permite_web,
        permite_mobile,
        ativo,
        criado_em_utc
    )
    VALUES (
        CONVERT(nvarchar(36), NEWID()),
        'Fixture',
        'Fixture',
        0,
        0,
        1,
        0,
        1,
        SYSUTCDATETIME()
    );
    SET @module = CONVERT(bigint, SCOPE_IDENTITY());

    INSERT INTO auditoria.tipo_evento (modulo_id, codigo, nome, descricao, nivel_minimo, criticidade, obrigatorio, ativo, criado_em_utc)
    VALUES (@module, 'DSF_FIXTURE', 'Fixture', 'Fixture', 3, 1, 1, 1, SYSUTCDATETIME());
    SET @event_type = CONVERT(bigint, SCOPE_IDENTITY());

    INSERT INTO auditoria.contexto_transacao (correlacao_uuid)
    VALUES (@correlation);
    INSERT INTO auditoria.evento (uuid, correlacao_uuid, tipo_evento_id, origem, canal_acesso, operacao, resultado, ocorrido_em_utc)
    VALUES (NEWID(), @correlation, @event_type, 4, 1, 'FIXTURE', 2, SYSUTCDATETIME());
    BEGIN TRY
        INSERT INTO auditoria.evento (uuid, correlacao_uuid, tipo_evento_id, origem, canal_acesso, operacao, resultado, ocorrido_em_utc)
        VALUES (NEWID(), NEWID(), @event_type, 4, 1, 'FIXTURE', 2, SYSUTCDATETIME());
        THROW 51003, 'Missing audit context accepted', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 51201 OR ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2 <> 'contexto_auditoria_invalido'
            THROW;
    END CATCH;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
PRINT 'DSF_RESULT|TS103|contexto_auditoria_invalido';
PRINT 'DSF_ROLLBACK|TS103';
