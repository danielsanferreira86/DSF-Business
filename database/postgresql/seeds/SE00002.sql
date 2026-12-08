-- SE00002 - Perfis tecnicos nativos sem concessoes.

INSERT INTO seguranca.perfil (codigo, nome, nativo, protegido, ativo, criado_em_utc)
SELECT c.codigo, c.codigo, TRUE, TRUE, TRUE, CURRENT_TIMESTAMP
FROM (VALUES ('DSF_IMPLANTADOR'), ('DSF_ADMINISTRADOR')) AS c(codigo)
WHERE NOT EXISTS (
    SELECT 1 FROM seguranca.perfil x
    WHERE x.organizacao_id IS NULL AND x.codigo = c.codigo
);
