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
IF EXISTS (SELECT 1 FROM cadastro.pais) OR EXISTS (SELECT 1 FROM cadastro.estado) OR EXISTS (SELECT 1 FROM cadastro.cidade) THROW 51002, 'Geography fixture requires empty tables', 1;
BEGIN TRANSACTION;
BEGIN TRY
BEGIN TRY
INSERT INTO cadastro.pais (nome,iso2,iso3,origem_dados,situacao_validacao,criado_em_utc) VALUES ('Invalid 0',N'br','XXX',1,1,'2026-01-01T00:00:00+00:00');
THROW 51003, 'Unexpected country acceptance 0', 1;
END TRY BEGIN CATCH
IF NOT (ERROR_NUMBER() = 547 AND CHARINDEX('ck_pais_iso2_formato',ERROR_MESSAGE()) > 0) THROW;
END CATCH;
BEGIN TRY
INSERT INTO cadastro.pais (nome,iso2,iso3,origem_dados,situacao_validacao,criado_em_utc) VALUES ('Invalid 1',N'B1','XXX',1,1,'2026-01-01T00:00:00+00:00');
THROW 51003, 'Unexpected country acceptance 1', 1;
END TRY BEGIN CATCH
IF NOT (ERROR_NUMBER() = 547 AND CHARINDEX('ck_pais_iso2_formato',ERROR_MESSAGE()) > 0) THROW;
END CATCH;
BEGIN TRY
INSERT INTO cadastro.pais (nome,iso2,iso3,origem_dados,situacao_validacao,criado_em_utc) VALUES ('Invalid 2',N'B','XXX',1,1,'2026-01-01T00:00:00+00:00');
THROW 51003, 'Unexpected country acceptance 2', 1;
END TRY BEGIN CATCH
IF NOT (ERROR_NUMBER() = 547 AND CHARINDEX('ck_pais_iso2_formato',ERROR_MESSAGE()) > 0) THROW;
END CATCH;
BEGIN TRY
INSERT INTO cadastro.pais (nome,iso2,iso3,origem_dados,situacao_validacao,criado_em_utc) VALUES ('Invalid 3',N'','XXX',1,1,'2026-01-01T00:00:00+00:00');
THROW 51003, 'Unexpected country acceptance 3', 1;
END TRY BEGIN CATCH
IF NOT (ERROR_NUMBER() = 547 AND CHARINDEX('ck_pais_iso2_formato',ERROR_MESSAGE()) > 0) THROW;
END CATCH;
BEGIN TRY
INSERT INTO cadastro.pais (nome,iso2,iso3,origem_dados,situacao_validacao,criado_em_utc) VALUES ('Invalid 4',N'B ','XXX',1,1,'2026-01-01T00:00:00+00:00');
THROW 51003, 'Unexpected country acceptance 4', 1;
END TRY BEGIN CATCH
IF NOT (ERROR_NUMBER() = 547 AND CHARINDEX('ck_pais_iso2_formato',ERROR_MESSAGE()) > 0) THROW;
END CATCH;
BEGIN TRY
INSERT INTO cadastro.pais (nome,iso2,iso3,origem_dados,situacao_validacao,criado_em_utc) VALUES ('Invalid 5',N' B','XXX',1,1,'2026-01-01T00:00:00+00:00');
THROW 51003, 'Unexpected country acceptance 5', 1;
END TRY BEGIN CATCH
IF NOT (ERROR_NUMBER() = 547 AND CHARINDEX('ck_pais_iso2_formato',ERROR_MESSAGE()) > 0) THROW;
END CATCH;
BEGIN TRY
INSERT INTO cadastro.pais (nome,iso2,iso3,origem_dados,situacao_validacao,criado_em_utc) VALUES ('Invalid 6',NCHAR(66)+NCHAR(193),'XXX',1,1,'2026-01-01T00:00:00+00:00');
THROW 51003, 'Unexpected country acceptance 6', 1;
END TRY BEGIN CATCH
IF NOT (ERROR_NUMBER() = 547 AND CHARINDEX('ck_pais_iso2_formato',ERROR_MESSAGE()) > 0) THROW;
END CATCH;
BEGIN TRY
INSERT INTO cadastro.pais (nome,iso2,iso3,origem_dados,situacao_validacao,criado_em_utc) VALUES ('Invalid 7',NCHAR(65314)+NCHAR(65330),'XXX',1,1,'2026-01-01T00:00:00+00:00');
THROW 51003, 'Unexpected country acceptance 7', 1;
END TRY BEGIN CATCH
IF NOT (ERROR_NUMBER() = 547 AND CHARINDEX('ck_pais_iso2_formato',ERROR_MESSAGE()) > 0) THROW;
END CATCH;
BEGIN TRY
INSERT INTO cadastro.pais (nome,iso2,iso3,origem_dados,situacao_validacao,criado_em_utc) VALUES ('Invalid 8',NCHAR(66)+NCHAR(9),'XXX',1,1,'2026-01-01T00:00:00+00:00');
THROW 51003, 'Unexpected country acceptance 8', 1;
END TRY BEGIN CATCH
IF NOT (ERROR_NUMBER() = 547 AND CHARINDEX('ck_pais_iso2_formato',ERROR_MESSAGE()) > 0) THROW;
END CATCH;
BEGIN TRY
INSERT INTO cadastro.pais (nome,iso2,iso3,origem_dados,situacao_validacao,criado_em_utc) VALUES ('Invalid 9',NCHAR(66)+NCHAR(0),'XXX',1,1,'2026-01-01T00:00:00+00:00');
THROW 51003, 'Unexpected country acceptance 9', 1;
END TRY BEGIN CATCH
IF NOT (ERROR_NUMBER() = 547 AND CHARINDEX('ck_pais_iso2_formato',ERROR_MESSAGE()) > 0) THROW;
END CATCH;
BEGIN TRY
INSERT INTO cadastro.pais (nome,iso2,iso3,origem_dados,situacao_validacao,criado_em_utc) VALUES ('Invalid 10',NULL,'XXX',1,1,'2026-01-01T00:00:00+00:00');
THROW 51003, 'Unexpected country acceptance 10', 1;
END TRY BEGIN CATCH
IF NOT (ERROR_NUMBER() = 515) THROW;
END CATCH;
BEGIN TRY
INSERT INTO cadastro.pais (nome,iso2,iso3,origem_dados,situacao_validacao,criado_em_utc) VALUES ('Invalid 11',N'XYZ','XXX',1,1,'2026-01-01T00:00:00+00:00');
THROW 51003, 'Unexpected country acceptance 11', 1;
END TRY BEGIN CATCH
IF NOT (ERROR_NUMBER() IN (8152,2628)) THROW;
END CATCH;
INSERT INTO cadastro.pais (
    nome,
    iso2,
    iso3,
    origem_dados,
    situacao_validacao,
    criado_em_utc
)
VALUES (
    'Brazil',
    'BR',
    'BRA',
    1,
    1,
    '2026-01-01T00:00:00+00:00'
), (
    'Other',
    'ZZ',
    'ZZZ',
    1,
    1,
    '2026-01-01T00:00:00+00:00'
);
INSERT INTO cadastro.estado (
    pais_id,
    nome,
    origem_dados,
    situacao_validacao,
    criado_em_utc
)
SELECT
    id,
    'Test',
    1,
    1,
    '2026-01-01T00:00:00+00:00'
FROM cadastro.pais
WHERE iso2 = 'BR';
INSERT INTO cadastro.estado (
    pais_id,
    nome,
    origem_dados,
    situacao_validacao,
    criado_em_utc
)
SELECT
    id,
    'Second',
    1,
    1,
    '2026-01-01T00:00:00+00:00'
FROM cadastro.pais
WHERE iso2 = 'BR';
INSERT INTO cadastro.estado (
    pais_id,
    nome,
    origem_dados,
    situacao_validacao,
    criado_em_utc
)
SELECT
    id,
    'Foreign',
    1,
    1,
    '2026-01-01T00:00:00+00:00'
FROM cadastro.pais
WHERE iso2 = 'ZZ';
INSERT INTO cadastro.cidade (
    pais_id,
    pais_iso2,
    estado_id,
    nome,
    origem_dados,
    situacao_validacao,
    criado_em_utc,
    estado_chave
)
SELECT
    id,
    iso2,
    (
        SELECT id
        FROM cadastro.estado
        WHERE pais_id = p.id
            AND nome = 'Test'
    ),
    'Test',
    1,
    1,
    '2026-01-01T00:00:00+00:00',
    COALESCE ((
        SELECT id
        FROM cadastro.estado
        WHERE pais_id = p.id
            AND nome = 'Test'
    ), CAST(0 AS BIGINT))
FROM cadastro.pais p
WHERE iso2 = 'BR';
INSERT INTO cadastro.cidade (
    pais_id,
    pais_iso2,
    estado_id,
    nome,
    origem_dados,
    situacao_validacao,
    criado_em_utc,
    estado_chave
)
SELECT
    id,
    iso2,
    (
        SELECT id
        FROM cadastro.estado
        WHERE pais_id = p.id
            AND nome = 'Test'
    ),
    'SecondCity',
    1,
    1,
    '2026-01-01T00:00:00+00:00',
    COALESCE ((
        SELECT id
        FROM cadastro.estado
        WHERE pais_id = p.id
            AND nome = 'Test'
    ), CAST(0 AS BIGINT))
FROM cadastro.pais p
WHERE iso2 = 'BR';
BEGIN TRY
INSERT INTO cadastro.cidade (pais_id,pais_iso2,estado_id,nome,origem_dados,situacao_validacao,criado_em_utc,estado_chave) SELECT id,'br',(SELECT id FROM cadastro.estado WHERE nome='Test'),'Invalid city 0',1,1,'2026-01-01T00:00:00+00:00',COALESCE((SELECT id FROM cadastro.estado WHERE nome='Test'),0) FROM cadastro.pais WHERE iso2='BR';
THROW 51003, 'Unexpected city acceptance 0', 1;
END TRY BEGIN CATCH
IF NOT (ERROR_NUMBER()=547 AND CHARINDEX('ck_cidade_pais_iso2_formato',ERROR_MESSAGE())>0) THROW;
END CATCH;
BEGIN TRY
INSERT INTO cadastro.cidade (pais_id,pais_iso2,estado_id,nome,origem_dados,situacao_validacao,criado_em_utc,estado_chave) SELECT id,'BR',NULL,'Invalid city 1',1,1,'2026-01-01T00:00:00+00:00',COALESCE(NULL,0) FROM cadastro.pais WHERE iso2='BR';
THROW 51003, 'Unexpected city acceptance 1', 1;
END TRY BEGIN CATCH
IF NOT (ERROR_NUMBER()=547 AND CHARINDEX('ck_cidade_br_estado',ERROR_MESSAGE())>0) THROW;
END CATCH;
BEGIN TRY
INSERT INTO cadastro.cidade (pais_id,pais_iso2,estado_id,nome,origem_dados,situacao_validacao,criado_em_utc,estado_chave) SELECT id,'ZZ',(SELECT id FROM cadastro.estado WHERE nome='Test'),'Invalid city 2',1,1,'2026-01-01T00:00:00+00:00',COALESCE((SELECT id FROM cadastro.estado WHERE nome='Test'),0) FROM cadastro.pais WHERE iso2='BR';
THROW 51003, 'Unexpected city acceptance 2', 1;
END TRY BEGIN CATCH
IF NOT (ERROR_NUMBER()=547 AND CHARINDEX('fk_cidade_pais_iso2',ERROR_MESSAGE())>0) THROW;
END CATCH;
BEGIN TRY
INSERT INTO cadastro.cidade (pais_id,pais_iso2,estado_id,nome,origem_dados,situacao_validacao,criado_em_utc,estado_chave) SELECT id,'BR',(SELECT id FROM cadastro.estado WHERE nome='Foreign'),'Invalid city 3',1,1,'2026-01-01T00:00:00+00:00',COALESCE((SELECT id FROM cadastro.estado WHERE nome='Foreign'),0) FROM cadastro.pais WHERE iso2='BR';
THROW 51003, 'Unexpected city acceptance 3', 1;
END TRY BEGIN CATCH
IF NOT (ERROR_NUMBER()=547 AND CHARINDEX('fk_cidade_pais_estado',ERROR_MESSAGE())>0) THROW;
END CATCH;
ROLLBACK;
END TRY BEGIN CATCH
IF @@TRANCOUNT > 0 ROLLBACK;
THROW;
END CATCH;
IF EXISTS (SELECT 1 FROM cadastro.pais) OR EXISTS (SELECT 1 FROM cadastro.estado) OR EXISTS (SELECT 1 FROM cadastro.cidade) THROW 51004, 'Fixture residue', 1;
PRINT 'DSF_RESULT|TS112|geographic_codes_verified';
PRINT 'DSF_ROLLBACK|TS112';
