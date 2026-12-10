-- MI00025. Transação e registro de histórico controlados pelo migrador.

ALTER TABLE cadastro.tipo_endereco DROP CONSTRAINT ck_tipo_endereco_prefixo;
ALTER TABLE cadastro.tipo_endereco WITH CHECK ADD CONSTRAINT ck_tipo_endereco_prefixo
CHECK (
    DATALENGTH(codigo) > 0
    AND CONVERT(varbinary(128), TRANSLATE(
        codigo COLLATE Latin1_General_100_BIN2,
        N'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_', REPLICATE(N'0', 63)))
        = CONVERT(varbinary(128), REPLICATE(N'0', DATALENGTH(codigo) / 2))
    AND ((nativo = 1 AND LEFT(codigo, 4) COLLATE Latin1_General_100_BIN2 = N'DSF_')
        OR (nativo = 0 AND LEFT(codigo, 4) COLLATE Latin1_General_100_BIN2 NOT LIKE N'[Dd][Ss][Ff][_]'))
);

ALTER TABLE cadastro.tipo_contato DROP CONSTRAINT ck_tipo_contato_prefixo;
ALTER TABLE cadastro.tipo_contato WITH CHECK ADD CONSTRAINT ck_tipo_contato_prefixo
CHECK (
    DATALENGTH(codigo) > 0
    AND CONVERT(varbinary(128), TRANSLATE(
        codigo COLLATE Latin1_General_100_BIN2,
        N'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_', REPLICATE(N'0', 63)))
        = CONVERT(varbinary(128), REPLICATE(N'0', DATALENGTH(codigo) / 2))
    AND ((nativo = 1 AND LEFT(codigo, 4) COLLATE Latin1_General_100_BIN2 = N'DSF_')
        OR (nativo = 0 AND LEFT(codigo, 4) COLLATE Latin1_General_100_BIN2 NOT LIKE N'[Dd][Ss][Ff][_]'))
);

ALTER TABLE cadastro.tipo_documento DROP CONSTRAINT ck_tipo_documento_prefixo;
ALTER TABLE cadastro.tipo_documento WITH CHECK ADD CONSTRAINT ck_tipo_documento_prefixo
CHECK (
    DATALENGTH(codigo) > 0
    AND CONVERT(varbinary(128), TRANSLATE(
        codigo COLLATE Latin1_General_100_BIN2,
        N'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_', REPLICATE(N'0', 63)))
        = CONVERT(varbinary(128), REPLICATE(N'0', DATALENGTH(codigo) / 2))
    AND ((nativo = 1 AND LEFT(codigo, 4) COLLATE Latin1_General_100_BIN2 = N'DSF_')
        OR (nativo = 0 AND LEFT(codigo, 4) COLLATE Latin1_General_100_BIN2 NOT LIKE N'[Dd][Ss][Ff][_]'))
);

ALTER TABLE cadastro.tipo_relacionamento DROP CONSTRAINT ck_tipo_relacionamento_prefixo;
ALTER TABLE cadastro.tipo_relacionamento WITH CHECK ADD CONSTRAINT ck_tipo_relacionamento_prefixo
CHECK (
    DATALENGTH(codigo) > 0
    AND CONVERT(varbinary(128), TRANSLATE(
        codigo COLLATE Latin1_General_100_BIN2,
        N'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_', REPLICATE(N'0', 63)))
        = CONVERT(varbinary(128), REPLICATE(N'0', DATALENGTH(codigo) / 2))
    AND ((nativo = 1 AND LEFT(codigo, 4) COLLATE Latin1_General_100_BIN2 = N'DSF_')
        OR (nativo = 0 AND LEFT(codigo, 4) COLLATE Latin1_General_100_BIN2 NOT LIKE N'[Dd][Ss][Ff][_]'))
);

ALTER TABLE cadastro.unidade_medida DROP CONSTRAINT ck_unidade_medida_prefixo;
ALTER TABLE cadastro.unidade_medida WITH CHECK ADD CONSTRAINT ck_unidade_medida_prefixo
CHECK (
    DATALENGTH(codigo) > 0
    AND CONVERT(varbinary(128), TRANSLATE(
        codigo COLLATE Latin1_General_100_BIN2,
        N'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_', REPLICATE(N'0', 63)))
        = CONVERT(varbinary(128), REPLICATE(N'0', DATALENGTH(codigo) / 2))
    AND ((nativo = 1 AND LEFT(codigo, 4) COLLATE Latin1_General_100_BIN2 = N'DSF_')
        OR (nativo = 0 AND LEFT(codigo, 4) COLLATE Latin1_General_100_BIN2 NOT LIKE N'[Dd][Ss][Ff][_]'))
);

ALTER TABLE core.historico_script DROP CONSTRAINT ck_historico_script_checksum;
ALTER TABLE core.historico_script WITH CHECK ADD CONSTRAINT ck_historico_script_checksum
CHECK (
    DATALENGTH(checksum) = 128
    AND CONVERT(varbinary(128), TRANSLATE(
        checksum COLLATE Latin1_General_100_BIN2,
        N'0123456789abcdef', REPLICATE(N'0', 16)))
        = CONVERT(varbinary(128), REPLICATE(N'0', DATALENGTH(checksum) / 2))
);

ALTER TABLE core.historico_script DROP CONSTRAINT ck_historico_script_codigo;
ALTER TABLE core.historico_script WITH CHECK ADD CONSTRAINT ck_historico_script_codigo
CHECK (
    DATALENGTH(codigo_script) = 14
    AND LEFT(codigo_script, 2) COLLATE Latin1_General_100_BIN2 = CASE categoria WHEN 1 THEN 'MI' WHEN 2 THEN 'SE' WHEN 3 THEN 'MT' WHEN 4 THEN 'VD' END
    AND CONVERT(varbinary(128), TRANSLATE(
        RIGHT(codigo_script, 5) COLLATE Latin1_General_100_BIN2,
        N'0123456789', REPLICATE(N'0', 10)))
        = CONVERT(varbinary(128), REPLICATE(N'0', DATALENGTH(RIGHT(codigo_script, 5)) / 2))
    AND RIGHT(codigo_script, 5) COLLATE Latin1_General_100_BIN2 <> N'00000'
);
