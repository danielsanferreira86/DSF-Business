-- MI00025. Transação e registro de histórico controlados pelo migrador.

ALTER TABLE cadastro.tipo_endereco DROP CONSTRAINT ck_tipo_endereco_prefixo;
ALTER TABLE cadastro.tipo_endereco ADD CONSTRAINT ck_tipo_endereco_prefixo
CHECK (
    octet_length(codigo) > 0
    AND codigo COLLATE "C" !~ '[^A-Za-z0-9_]'
    AND ((nativo AND left(codigo, 4) COLLATE "C" = 'DSF_')
        OR (NOT nativo AND codigo COLLATE "C" !~ '^[Dd][Ss][Ff]_'))
);

ALTER TABLE cadastro.tipo_contato DROP CONSTRAINT ck_tipo_contato_prefixo;
ALTER TABLE cadastro.tipo_contato ADD CONSTRAINT ck_tipo_contato_prefixo
CHECK (
    octet_length(codigo) > 0
    AND codigo COLLATE "C" !~ '[^A-Za-z0-9_]'
    AND ((nativo AND left(codigo, 4) COLLATE "C" = 'DSF_')
        OR (NOT nativo AND codigo COLLATE "C" !~ '^[Dd][Ss][Ff]_'))
);

ALTER TABLE cadastro.tipo_documento DROP CONSTRAINT ck_tipo_documento_prefixo;
ALTER TABLE cadastro.tipo_documento ADD CONSTRAINT ck_tipo_documento_prefixo
CHECK (
    octet_length(codigo) > 0
    AND codigo COLLATE "C" !~ '[^A-Za-z0-9_]'
    AND ((nativo AND left(codigo, 4) COLLATE "C" = 'DSF_')
        OR (NOT nativo AND codigo COLLATE "C" !~ '^[Dd][Ss][Ff]_'))
);

ALTER TABLE cadastro.tipo_relacionamento DROP CONSTRAINT ck_tipo_relacionamento_prefixo;
ALTER TABLE cadastro.tipo_relacionamento ADD CONSTRAINT ck_tipo_relacionamento_prefixo
CHECK (
    octet_length(codigo) > 0
    AND codigo COLLATE "C" !~ '[^A-Za-z0-9_]'
    AND ((nativo AND left(codigo, 4) COLLATE "C" = 'DSF_')
        OR (NOT nativo AND codigo COLLATE "C" !~ '^[Dd][Ss][Ff]_'))
);

ALTER TABLE cadastro.unidade_medida DROP CONSTRAINT ck_unidade_medida_prefixo;
ALTER TABLE cadastro.unidade_medida ADD CONSTRAINT ck_unidade_medida_prefixo
CHECK (
    octet_length(codigo) > 0
    AND codigo COLLATE "C" !~ '[^A-Za-z0-9_]'
    AND ((nativo AND left(codigo, 4) COLLATE "C" = 'DSF_')
        OR (NOT nativo AND codigo COLLATE "C" !~ '^[Dd][Ss][Ff]_'))
);

ALTER TABLE core.historico_script DROP CONSTRAINT ck_historico_script_checksum;
ALTER TABLE core.historico_script ADD CONSTRAINT ck_historico_script_checksum
CHECK (
    octet_length(checksum) = 64 AND checksum COLLATE "C" !~ '[^0-9a-f]'
);

ALTER TABLE core.historico_script DROP CONSTRAINT ck_historico_script_codigo;
ALTER TABLE core.historico_script ADD CONSTRAINT ck_historico_script_codigo
CHECK (
    octet_length(codigo_script) = 7
    AND left(codigo_script, 2) COLLATE "C" = CASE categoria WHEN 1 THEN 'MI' WHEN 2 THEN 'SE' WHEN 3 THEN 'MT' WHEN 4 THEN 'VD' END
    AND right(codigo_script, 5) COLLATE "C" ~ '^[0-9]{5}$'
    AND right(codigo_script, 5) COLLATE "C" <> '00000'
);
