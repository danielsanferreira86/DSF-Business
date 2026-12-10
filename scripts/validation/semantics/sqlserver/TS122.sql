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

DECLARE @criado datetimeoffset(6) = '2026-01-01T00:00:00+00:00';
DECLARE @prefixo varchar(36) = CONCAT('dsf_', LOWER(REPLACE(CONVERT(varchar(36), NEWID()), '-', '')));
DECLARE @implantacao bigint;
DECLARE @org_a bigint;
DECLARE @org_b bigint;


BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO core.implantacao (
        uuid,
        codigo,
        descricao,
        situacao,
        criado_em_utc
    )
    VALUES (
        NEWID(),
        @prefixo,
        'Fixture de seguranca',
        1,
        @criado
    );
    SET @implantacao = CONVERT(bigint, SCOPE_IDENTITY());

    INSERT INTO organizacional.organizacao (
        implantacao_id,
        codigo,
        nome,
        criado_em_utc
    )
    VALUES (@implantacao, CONCAT(@prefixo, '-a'), 'Fixture de seguranca', @criado);
    SET @org_a = CONVERT(bigint, SCOPE_IDENTITY());
    INSERT INTO organizacional.organizacao (
        implantacao_id,
        codigo,
        nome,
        criado_em_utc
    )
    VALUES (@implantacao, CONCAT(@prefixo, '-b'), 'Fixture de seguranca', @criado);
    SET @org_b = CONVERT(bigint, SCOPE_IDENTITY());

    INSERT INTO cadastro.tipo_endereco (organizacao_id, uuid, codigo, nome, nativo, protegido, criado_em_utc)
    VALUES (NULL, NEWID(), 'F_SCOPE', 'Fixture', 0, 0, @criado),
        (@org_a, NEWID(), 'F_SCOPE', 'Fixture', 0, 0, @criado),
        (@org_b, NEWID(), 'F_SCOPE', 'Fixture', 0, 0, @criado);
    BEGIN TRY
        INSERT INTO cadastro.tipo_endereco (organizacao_id, uuid, codigo, nome, nativo, protegido, criado_em_utc)
        VALUES (@org_a, NEWID(), 'F_SCOPE', 'Fixture', 0, 0, @criado);
        THROW 51003, 'Duplicate accepted', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 2601 OR (
            CHARINDEX(N'"ux_tipo_endereco_codigo_org"', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
            AND CHARINDEX(N'''ux_tipo_endereco_codigo_org''', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0) THROW;
    END CATCH;
    PRINT 'ESCOPO|tipo_endereco|ok';

    INSERT INTO cadastro.tipo_contato (organizacao_id, uuid, codigo, nome, nativo, protegido, criado_em_utc, tipo_validacao, permite_verificacao)
    VALUES (NULL, NEWID(), 'F_SCOPE', 'Fixture', 0, 0, @criado, 1, 0),
        (@org_a, NEWID(), 'F_SCOPE', 'Fixture', 0, 0, @criado, 1, 0),
        (@org_b, NEWID(), 'F_SCOPE', 'Fixture', 0, 0, @criado, 1, 0);
    BEGIN TRY
        INSERT INTO cadastro.tipo_contato (organizacao_id, uuid, codigo, nome, nativo, protegido, criado_em_utc, tipo_validacao, permite_verificacao)
        VALUES (@org_a, NEWID(), 'F_SCOPE', 'Fixture', 0, 0, @criado, 1, 0);
        THROW 51003, 'Duplicate accepted', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 2601 OR (
            CHARINDEX(N'"ux_tipo_contato_codigo_org"', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
            AND CHARINDEX(N'''ux_tipo_contato_codigo_org''', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0) THROW;
    END CATCH;
    PRINT 'ESCOPO|tipo_contato|ok';

    INSERT INTO cadastro.tipo_documento (organizacao_id, uuid, codigo, nome, nativo, protegido, criado_em_utc, permite_pessoa_fisica, permite_pessoa_juridica, exige_pais_emissor, exige_estado_emissor, exige_orgao_emissor, exige_data_emissao, exige_data_validade, estrategia_validacao, estrategia_unicidade)
    VALUES (NULL, NEWID(), 'F_SCOPE', 'Fixture', 0, 0, @criado, 1, 1, 0, 0, 0, 0, 0, 'TEST', 1),
        (@org_a, NEWID(), 'F_SCOPE', 'Fixture', 0, 0, @criado, 1, 1, 0, 0, 0, 0, 0, 'TEST', 1),
        (@org_b, NEWID(), 'F_SCOPE', 'Fixture', 0, 0, @criado, 1, 1, 0, 0, 0, 0, 0, 'TEST', 1);
    BEGIN TRY
        INSERT INTO cadastro.tipo_documento (organizacao_id, uuid, codigo, nome, nativo, protegido, criado_em_utc, permite_pessoa_fisica, permite_pessoa_juridica, exige_pais_emissor, exige_estado_emissor, exige_orgao_emissor, exige_data_emissao, exige_data_validade, estrategia_validacao, estrategia_unicidade)
        VALUES (@org_a, NEWID(), 'F_SCOPE', 'Fixture', 0, 0, @criado, 1, 1, 0, 0, 0, 0, 0, 'TEST', 1);
        THROW 51003, 'Duplicate accepted', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 2601 OR (
            CHARINDEX(N'"ux_tipo_documento_codigo_org"', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
            AND CHARINDEX(N'''ux_tipo_documento_codigo_org''', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0) THROW;
    END CATCH;
    PRINT 'ESCOPO|tipo_documento|ok';

    INSERT INTO cadastro.tipo_relacionamento (organizacao_id, uuid, codigo, nome, nativo, protegido, criado_em_utc, tipo_pessoa_origem, tipo_pessoa_destino, simetrico)
    VALUES (NULL, NEWID(), 'F_SCOPE', 'Fixture', 0, 0, @criado, 1, 1, 0),
        (@org_a, NEWID(), 'F_SCOPE', 'Fixture', 0, 0, @criado, 1, 1, 0),
        (@org_b, NEWID(), 'F_SCOPE', 'Fixture', 0, 0, @criado, 1, 1, 0);
    BEGIN TRY
        INSERT INTO cadastro.tipo_relacionamento (organizacao_id, uuid, codigo, nome, nativo, protegido, criado_em_utc, tipo_pessoa_origem, tipo_pessoa_destino, simetrico)
        VALUES (@org_a, NEWID(), 'F_SCOPE', 'Fixture', 0, 0, @criado, 1, 1, 0);
        THROW 51003, 'Duplicate accepted', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 2601 OR (
            CHARINDEX(N'"ux_tipo_relacionamento_codigo_org"', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
            AND CHARINDEX(N'''ux_tipo_relacionamento_codigo_org''', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0) THROW;
    END CATCH;
    PRINT 'ESCOPO|tipo_relacionamento|ok';

    INSERT INTO cadastro.unidade_medida (organizacao_id, uuid, codigo, descricao, nativo, protegido, criado_em_utc, simbolo, grandeza, permite_fracionamento, casas_decimais_maximas)
    VALUES (NULL, NEWID(), 'F_SCOPE', 'Fixture', 0, 0, @criado, 'U', 1, 0, 0),
        (@org_a, NEWID(), 'F_SCOPE', 'Fixture', 0, 0, @criado, 'U', 1, 0, 0),
        (@org_b, NEWID(), 'F_SCOPE', 'Fixture', 0, 0, @criado, 'U', 1, 0, 0);
    BEGIN TRY
        INSERT INTO cadastro.unidade_medida (organizacao_id, uuid, codigo, descricao, nativo, protegido, criado_em_utc, simbolo, grandeza, permite_fracionamento, casas_decimais_maximas)
        VALUES (@org_a, NEWID(), 'F_SCOPE', 'Fixture', 0, 0, @criado, 'U', 1, 0, 0);
        THROW 51003, 'Duplicate accepted', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 2601 OR (
            CHARINDEX(N'"ux_unidade_medida_codigo_org"', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
            AND CHARINDEX(N'''ux_unidade_medida_codigo_org''', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0) THROW;
    END CATCH;
    PRINT 'ESCOPO|unidade_medida|ok';
    ROLLBACK;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK;
    THROW;
END CATCH;
PRINT 'DSF_RESULT|TS122|escopos_verificados';
PRINT 'DSF_ROLLBACK|TS122';
