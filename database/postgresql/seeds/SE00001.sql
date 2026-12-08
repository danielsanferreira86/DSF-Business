-- SE00001 - Catalogos nativos, sem concessao de capacidade ou licenca.

LOCK TABLE core.modulo, core.capacidade IN SHARE ROW EXCLUSIVE MODE;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM core.modulo WHERE codigo = 'DSF_CORE' AND (NOT nativo OR NOT obrigatorio OR NOT ativo)) THEN
        RAISE EXCEPTION 'Native Core conflict';
    END IF;
END $$;

INSERT INTO core.modulo (codigo, nome, descricao, nativo, obrigatorio, permite_web, permite_mobile, ativo, criado_em_utc)
SELECT 'DSF_CORE', 'Core', 'Infraestrutura comum', TRUE, TRUE, TRUE, FALSE, TRUE, CURRENT_TIMESTAMP
WHERE NOT EXISTS (SELECT 1 FROM core.modulo WHERE codigo = 'DSF_CORE');

INSERT INTO core.capacidade (codigo, nome, descricao, ativo, criado_em_utc)
SELECT c.codigo, c.codigo, c.codigo, FALSE, CURRENT_TIMESTAMP
FROM (VALUES
    ('MULTIORGANIZACAO'),
    ('MULTIEMPRESA'),
    ('MULTIFILIAL'),
    ('MOBILE_ONLINE'),
    ('BANCO_DISTRIBUIDO'),
    ('SINCRONIZACAO'),
    ('COMPARTILHAMENTO_DOMINIOS')
) AS c(codigo)
WHERE NOT EXISTS (
    SELECT 1 FROM core.capacidade existente
    WHERE existente.codigo = c.codigo
);
