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

DECLARE @foreign_context uniqueidentifier;
DECLARE @event_type bigint;
BEGIN TRANSACTION;
BEGIN TRY
    SELECT TOP (1) @foreign_context = e.correlacao_uuid, @event_type = e.tipo_evento_id
    FROM auditoria.evento e
    JOIN auditoria.contexto_transacao c ON c.correlacao_uuid = e.correlacao_uuid
    WHERE e.operacao IN ('SE00004', 'SE00005') AND c.transacao_id <> CURRENT_TRANSACTION_ID()
    ORDER BY e.id DESC;
    IF @foreign_context IS NULL THROW 51003, 'Committed seed context required', 1;
    BEGIN TRY
        INSERT INTO auditoria.evento (uuid, correlacao_uuid, tipo_evento_id, origem, canal_acesso, operacao, resultado, ocorrido_em_utc)
        VALUES (NEWID(), @foreign_context, @event_type, 4, 1, 'FIXTURE', 2, SYSUTCDATETIME());
        THROW 51003, 'Committed context reused', 1;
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
PRINT 'DSF_RESULT|TS108|contexto_auditoria_invalido';
PRINT 'DSF_ROLLBACK|TS108';
