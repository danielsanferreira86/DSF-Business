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

DECLARE @cases table (id int PRIMARY KEY, caso varchar(24), categoria smallint, codigo nvarchar(16), hash nvarchar(80), esperado varchar(16));
INSERT INTO @cases VALUES
        (1, 'MI', 1, 'MI98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'ok'),
        (2, 'SE', 2, 'SE98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'ok'),
        (3, 'MT', 3, 'MT98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'ok'),
        (4, 'VD', 4, 'VD98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'ok'),
        (5, 'wrong_prefix', 3, 'VD98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'codigo'),
        (6, 'lower', 3, 'mt98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'codigo'),
        (7, 'zero', 3, 'MT00000', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'codigo'),
        (8, 'short', 3, 'MT1234', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'codigo'),
        (9, 'long', 3, 'MT123456', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'length'),
        (10, 'space', 3, 'MT1234 ', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'codigo'),
        (11, 'unicode', 3, N'MT1234'+NCHAR(65297), 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'codigo'),
        (12, 'control', 3, 'MT1234'+NCHAR(9), 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'codigo'),
        (13, 'nul_code', 3, 'MT1234'+NCHAR(0), 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'codigo'),
        (14, 'hex0', 3, 'MT98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'+NCHAR(70), 'checksum'),
        (15, 'hex1', 3, 'MT98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'+NCHAR(120), 'checksum'),
        (16, 'hex2', 3, 'MT98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'+NCHAR(233), 'checksum'),
        (17, 'hex3', 3, 'MT98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'+NCHAR(65313), 'checksum'),
        (18, 'hex4', 3, 'MT98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'+NCHAR(32), 'checksum'),
        (19, 'hex5', 3, 'MT98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'+NCHAR(9), 'checksum'),
        (20, 'hex6', 3, 'MT98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'+NCHAR(0), 'checksum'),
        (21, 'short_hash', 3, 'MT98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'checksum'),
        (22, 'long_hash', 3, 'MT98765', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'length'),
        (23, 'hex_digits', 3, 'MT98765', '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef', 'ok');
DECLARE @i int=1, @caso varchar(24), @codigo nvarchar(16), @hash nvarchar(80), @categoria smallint,
    @actual varchar(16), @esperado varchar(16);
BEGIN TRANSACTION;
BEGIN TRY
    WHILE @i <= (SELECT COUNT(*) FROM @cases)
    BEGIN
        SELECT @caso=caso, @codigo=codigo, @hash=hash, @categoria=categoria, @esperado=esperado FROM @cases WHERE id=@i;
        SET @actual='ok';
        BEGIN TRY
            INSERT INTO core.historico_script (uuid, codigo_script, categoria, provedor, descricao, checksum, versao_aplicacao, iniciado_em_utc, resultado, correlacao_uuid)
            VALUES (NEWID(), @codigo, @categoria, 'sqlserver', 'Fixture', @hash, 'TEST', SYSUTCDATETIME(), 1, NEWID());
        END TRY
        BEGIN CATCH
            DECLARE @msg nvarchar(4000)=ERROR_MESSAGE();
            IF ERROR_NUMBER()=547 AND (CHARINDEX(N'"ck_historico_script_codigo"', @msg COLLATE Latin1_General_100_BIN2)>0
                OR CHARINDEX(N'''ck_historico_script_codigo''', @msg COLLATE Latin1_General_100_BIN2)>0) SET @actual='codigo';
            ELSE IF ERROR_NUMBER()=547 AND (CHARINDEX(N'"ck_historico_script_checksum"', @msg COLLATE Latin1_General_100_BIN2)>0
                OR CHARINDEX(N'''ck_historico_script_checksum''', @msg COLLATE Latin1_General_100_BIN2)>0) SET @actual='checksum';
            ELSE IF ERROR_NUMBER() IN (8152,2628) SET @actual='length';
            ELSE THROW;
        END CATCH;
        IF @actual<>@esperado THROW 51003,'Unexpected history case outcome',1;
        PRINT CONCAT('HISTORICO|',@caso,'|',@actual);
        SET @i+=1;
    END;
    ROLLBACK;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK;
    THROW;
END CATCH;
PRINT 'DSF_RESULT|TS118|historico_verificado';
PRINT 'DSF_ROLLBACK|TS118';
