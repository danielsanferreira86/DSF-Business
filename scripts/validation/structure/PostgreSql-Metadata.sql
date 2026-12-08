BEGIN READ ONLY;
DO $$
BEGIN
    IF current_database() <> 'dsf_business_test'
        OR current_user <> 'dsf_test_migrator'
        OR session_user <> 'dsf_test_migrator'
        OR inet_server_port() <> 5432
        OR inet_server_addr() NOT IN ('127.0.0.1'::inet, '::1'::inet)
        OR EXISTS (
            SELECT 1
            FROM pg_roles
            WHERE rolname = current_user
                AND (
                    rolsuper
                    OR rolcreatedb
                    OR rolcreaterole
                    OR rolbypassrls
                    OR rolreplication
                )
        ) THEN
        RAISE EXCEPTION 'Wrong audit target';
    END IF;
END $$;
SELECT json_build_object(
    'columns_json',
    (
        SELECT coalesce(json_agg(x), '[]')::text
        FROM (
            SELECT
                table_schema || '.' || table_name AS "table",
                column_name AS "column",
                CASE data_type
                    WHEN 'character varying' THEN 'VARCHAR(' || character_maximum_length || ')'
                    WHEN 'timestamp with time zone' THEN
                        CASE
                            WHEN datetime_precision = 6 THEN 'Instante UTC'
                            ELSE 'TIMESTAMPTZ(' || datetime_precision || ')'
                        END
                    WHEN 'numeric' THEN 'DECIMAL(' || numeric_precision || ',' || numeric_scale || ')'
                    ELSE upper(data_type)
                END AS type,
                is_nullable = 'YES' AS nullable,
                is_identity = 'YES' AS identity,
                is_generated <> 'NEVER' AS computed,
                column_default AS default_expression
            FROM information_schema.columns
            WHERE table_schema IN ('core', 'cadastro', 'organizacional', 'seguranca', 'auditoria')
        ) x
    ),
    'constraints_json',
    (
        SELECT coalesce(json_agg(x), '[]')::text
        FROM (
            SELECT
                n.nspname || '.' || t.relname AS "table",
                c.conname AS name,
                c.contype,
                pg_get_constraintdef(c.oid) AS definition,
                c.convalidated
            FROM pg_constraint c
            JOIN pg_class t
                ON t.oid = c.conrelid
            JOIN pg_namespace n
                ON n.oid = t.relnamespace
            WHERE n.nspname IN ('core', 'cadastro', 'organizacional', 'seguranca', 'auditoria')
        ) x
    ),
    'indexes_json',
    (
        SELECT coalesce(json_agg(x), '[]')::text
        FROM (
            SELECT
                n.nspname || '.' || t.relname AS "table",
                i.relname AS name,
                pg_get_indexdef(i.oid) AS definition,
                x.indisunique,
                x.indisvalid,
                x.indisready,
                x.indnullsnotdistinct,
                pg_get_expr(x.indpred, x.indrelid) AS filter_definition
            FROM pg_index x
            JOIN pg_class i
                ON i.oid = x.indexrelid
            JOIN pg_class t
                ON t.oid = x.indrelid
            JOIN pg_namespace n
                ON n.oid = t.relnamespace
            WHERE n.nspname IN ('core', 'cadastro', 'organizacional', 'seguranca', 'auditoria')
        ) x
    ),
    'foreign_keys_json',
    (
        SELECT coalesce(json_agg(x), '[]')::text
        FROM (
            SELECT
                n.nspname || '.' || t.relname AS "table",
                c.conname AS name,
                a.attname AS source_column,
                rn.nspname || '.' || rt.relname AS target_table,
                ra.attname AS target_column,
                k.ordinality AS ordinal,
                CASE c.confdeltype
                    WHEN 'a' THEN 'NO_ACTION'
                    WHEN 'r' THEN 'RESTRICT'
                    WHEN 'c' THEN 'CASCADE'
                    WHEN 'n' THEN 'SET_NULL'
                    WHEN 'd' THEN 'SET_DEFAULT'
                END AS delete_action,
                CASE c.confupdtype
                    WHEN 'a' THEN 'NO_ACTION'
                    WHEN 'r' THEN 'RESTRICT'
                    WHEN 'c' THEN 'CASCADE'
                    WHEN 'n' THEN 'SET_NULL'
                    WHEN 'd' THEN 'SET_DEFAULT'
                END AS update_action,
                false AS is_disabled,
                NOT c.convalidated AS is_not_trusted,
                c.condeferrable,
                c.condeferred,
                c.confmatchtype
            FROM pg_constraint c
            JOIN pg_class t
                ON t.oid = c.conrelid
            JOIN pg_namespace n
                ON n.oid = t.relnamespace
            JOIN pg_class rt
                ON rt.oid = c.confrelid
            JOIN pg_namespace rn
                ON rn.oid = rt.relnamespace
            CROSS JOIN LATERAL unnest(c.conkey, c.confkey)
            WITH ORDINALITY AS k(src, dst, ordinality)
            JOIN pg_attribute a
                ON a.attrelid = t.oid
                    AND a.attnum = k.src
            JOIN pg_attribute ra
                ON ra.attrelid = rt.oid
                    AND ra.attnum = k.dst
            WHERE c.contype = 'f'
                AND n.nspname IN ('core', 'cadastro', 'organizacional', 'seguranca', 'auditoria')
        ) x
    ),
    'history_json',
    (
        SELECT coalesce(json_agg(x), '[]')::text
        FROM (
            SELECT
                codigo_script,
                categoria,
                checksum,
                resultado,
                provedor
            FROM core.historico_script
            ORDER BY id
        ) x
    )
);
COMMIT;
