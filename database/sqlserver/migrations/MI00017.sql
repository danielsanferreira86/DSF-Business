-- MI00017 - Alfabeto ASCII do login. Transacao controlada pelo migrador.

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;

ALTER TABLE seguranca.usuario DROP CONSTRAINT ck_usuario_login;

ALTER TABLE seguranca.usuario
WITH CHECK ADD CONSTRAINT ck_usuario_login
CHECK (
    DATALENGTH(login) > 0
    AND CONVERT(varbinary(200), TRANSLATE(
        login COLLATE Latin1_General_100_BIN2,
        N'abcdefghijklmnopqrstuvwxyz0123456789._-',
        REPLICATE(N'a', 39)
    )) = CONVERT(varbinary(200), REPLICATE(N'a', DATALENGTH(login) / 2))
);
