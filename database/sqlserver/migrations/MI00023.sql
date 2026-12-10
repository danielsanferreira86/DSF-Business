-- Validar cada unidade UTF-16, inclusive U+0000 e espaços finais.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;

EXEC(N'CREATE FUNCTION seguranca.codigo_perfil_ascii(@codigo nvarchar(50))
RETURNS bit WITH SCHEMABINDING
AS
BEGIN
    DECLARE @tamanho int = DATALENGTH(@codigo) / 2;
    IF @tamanho IS NULL OR @tamanho = 0 RETURN 0;
    DECLARE @pos int = 1;
    WHILE @pos <= @tamanho
    BEGIN
        DECLARE @c int = UNICODE(SUBSTRING(@codigo COLLATE Latin1_General_100_BIN2, @pos, 1));
        IF NOT (@c BETWEEN 65 AND 90 OR @c BETWEEN 97 AND 122 OR @c BETWEEN 48 AND 57 OR @c = 95)
            RETURN 0;
        SET @pos += 1;
    END;
    RETURN 1;
END;');

ALTER TABLE seguranca.perfil DROP CONSTRAINT ck_perfil_codigo_nativo;
EXEC(N'ALTER TABLE seguranca.perfil WITH CHECK ADD CONSTRAINT ck_perfil_codigo_nativo
CHECK (
    seguranca.codigo_perfil_ascii(codigo) = 1
    AND (
        (nativo = 1 AND protegido = 1 AND LEFT(codigo, 4) COLLATE Latin1_General_100_BIN2 = N''DSF_'')
        OR (nativo = 0 AND LEFT(codigo, 4) COLLATE Latin1_General_100_BIN2 NOT LIKE N''[Dd][Ss][Ff][_]'')
    )
);');
