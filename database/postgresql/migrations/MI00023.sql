ALTER TABLE seguranca.perfil DROP CONSTRAINT ck_perfil_codigo_nativo;

ALTER TABLE seguranca.perfil ADD CONSTRAINT ck_perfil_codigo_nativo
CHECK (
    octet_length(codigo) > 0
    AND codigo COLLATE "C" !~ '[^A-Za-z0-9_]'
    AND (
        (nativo AND protegido AND left(codigo, 4) COLLATE "C" = 'DSF_')
        OR (NOT nativo AND codigo COLLATE "C" !~ '^[Dd][Ss][Ff]_')
    )
);
