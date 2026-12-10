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

DECLARE @native nvarchar(50) = CONCAT('DSF_', REPLACE(CONVERT(varchar(36), NEWID()), '-', ''), 'A');
DECLARE @nome nvarchar(100) = CONCAT('A', NCHAR(231), NCHAR(227), 'o');
DECLARE @cases table (id int PRIMARY KEY, caso varchar(32), codigo nvarchar(80), nativo bit, protegido bit, esperado varchar(16));
INSERT INTO @cases VALUES
        (1, 'ascii', 'Az_09', 0, 0, 'ok'),
        (2, 'min', '_', 0, 0, 'ok'),
        (3, 'limite', 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA', 0, 0, 'ok'),
        (4, 'excesso', 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA', 0, 0, 'length'),
        (5, 'ausente', NULL, 0, 0, 'null'),
        (6, 'vazio', '', 0, 0, 'check'),
        (7, 'inicial', ' A', 0, 0, 'check'),
        (8, 'intermediario', 'A B', 0, 0, 'check'),
        (9, 'final', 'A ', 0, 0, 'check'),
        (10, 'hifen', 'A-B', 0, 0, 'check'),
        (11, 'acento', 'A' + NCHAR(231), 0, 0, 'check'),
        (12, 'unicode', 'D' + NCHAR(383) + 'F_A', 0, 0, 'check'),
        (13, 'largura', NCHAR(65313), 0, 0, 'check'),
        (14, 'controle', 'A' + NCHAR(9) + 'B', 0, 0, 'check'),
        (15, 'nul', N'A'+NCHAR(0)+N'B', 0, 0, 'check'),
        (16, 'reservado0', 'DSF_', 0, 1, 'check'),
        (17, 'reservado1', 'DSf_', 0, 1, 'check'),
        (18, 'reservado2', 'DsF_', 0, 1, 'check'),
        (19, 'reservado3', 'Dsf_', 0, 1, 'check'),
        (20, 'reservado4', 'dSF_', 0, 1, 'check'),
        (21, 'reservado5', 'dSf_', 0, 1, 'check'),
        (22, 'reservado6', 'dsF_', 0, 1, 'check'),
        (23, 'reservado7', 'dsf_', 0, 1, 'check'),
        (24, 'nativo_minusculo', 'dsf_A', 1, 1, 'check'),
        (25, 'nativo_sem_prefixo', 'PERFIL', 1, 1, 'check'),
        (26, 'nativo', @native, 1, 1, 'ok'),
        (27, 'duplicado', @native, 1, 1, 'duplicate'),
        (28, 'sufixo_caixa', LEFT(@native,LEN(@native)-1)+'a', 1, 1, 'duplicate');
DECLARE @i int = 1, @codigo nvarchar(80), @nativo bit, @protegido bit, @esperado varchar(16),
    @caso varchar(32), @actual varchar(16), @uuid uniqueidentifier;
BEGIN TRANSACTION;
BEGIN TRY
    WHILE @i <= (SELECT COUNT(*) FROM @cases)
    BEGIN
        SELECT @codigo = codigo, @nativo = nativo, @protegido = protegido, @esperado = esperado, @caso = caso
        FROM @cases WHERE id = @i;
        SET @uuid = NEWID();
        SET @actual = 'ok';
        BEGIN TRY
            INSERT INTO cadastro.tipo_documento (uuid, codigo, nome, nativo, protegido, criado_em_utc, permite_pessoa_fisica, permite_pessoa_juridica, exige_pais_emissor, exige_estado_emissor, exige_orgao_emissor, exige_data_emissao, exige_data_validade, estrategia_validacao, estrategia_unicidade)
            VALUES (@uuid, @codigo, @nome, @nativo, @protegido, SYSUTCDATETIME(), 1, 1, 0, 0, 0, 0, 0, 'TEST', 1);
            IF NOT EXISTS (SELECT 1 FROM cadastro.tipo_documento WHERE uuid = @uuid
                AND CONVERT(varbinary(200), nome) = CONVERT(varbinary(200), @nome)
                AND CONVERT(varbinary(160), codigo) = CONVERT(varbinary(160), @codigo))
                THROW 51003, 'Readback mismatch', 1;
        END TRY
        BEGIN CATCH
            DECLARE @msg nvarchar(4000) = ERROR_MESSAGE();
            IF ERROR_NUMBER() = 547 AND (CHARINDEX(N'"ck_tipo_documento_prefixo"', @msg COLLATE Latin1_General_100_BIN2) > 0
                OR CHARINDEX(N'''ck_tipo_documento_prefixo''', @msg COLLATE Latin1_General_100_BIN2) > 0) SET @actual = 'check';
            ELSE IF ERROR_NUMBER() = 2601 AND (CHARINDEX(N'"ux_tipo_documento_codigo_global"', @msg COLLATE Latin1_General_100_BIN2) > 0
                OR CHARINDEX(N'''ux_tipo_documento_codigo_global''', @msg COLLATE Latin1_General_100_BIN2) > 0) SET @actual = 'duplicate';
            ELSE IF ERROR_NUMBER() = 515 AND CHARINDEX(N'codigo', @msg COLLATE Latin1_General_100_BIN2) > 0 SET @actual = 'null';
            ELSE IF ERROR_NUMBER() IN (8152, 2628) SET @actual = 'length';
            ELSE THROW;
        END CATCH;
        IF @actual <> @esperado THROW 51003, 'Unexpected catalog case outcome', 1;
        PRINT CONCAT('CATALOGO|', @caso, '|', @actual);
        SET @i += 1;
    END;
    ROLLBACK;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK;
    THROW;
END CATCH;
PRINT 'DSF_RESULT|TS115|catalogo_verificado';
PRINT 'DSF_ROLLBACK|TS115';
