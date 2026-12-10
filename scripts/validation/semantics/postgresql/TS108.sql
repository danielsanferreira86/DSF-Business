BEGIN;
SET LOCAL TIME ZONE 'UTC';

DO $$
DECLARE
    v_event_type bigint;
    v_correlation uuid := gen_random_uuid();
BEGIN
    IF current_database() <> 'dsf_business_test'
        OR current_user <> 'dsf_test_migrator'
        OR session_user <> current_user
        OR inet_server_port() IS DISTINCT FROM 5432
        OR inet_server_addr() IS NULL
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
        RAISE EXCEPTION 'Wrong target';
    END IF;
    IF (
        SELECT count(*)
        FROM core.historico_script
        WHERE categoria = 1 AND resultado = 2
    ) <> 24 OR EXISTS (
        SELECT 1
        FROM core.implantacao
    ) THEN
        RAISE EXCEPTION 'Unexpected TEST baseline';
    END IF;

    SELECT e.correlacao_uuid, e.tipo_evento_id INTO STRICT v_correlation, v_event_type
    FROM auditoria.evento e
    JOIN auditoria.contexto_transacao c ON c.correlacao_uuid = e.correlacao_uuid
    WHERE e.operacao IN ('SE00004', 'SE00005')
    ORDER BY e.id DESC LIMIT 1;
    BEGIN
        INSERT INTO auditoria.evento (uuid, correlacao_uuid, tipo_evento_id, origem, canal_acesso, operacao, resultado, ocorrido_em_utc)
        VALUES (gen_random_uuid(), v_correlation, v_event_type, 4, 1, 'FIXTURE', 2, CURRENT_TIMESTAMP);
        RAISE EXCEPTION 'Committed context reused';
    EXCEPTION WHEN SQLSTATE 'P0201' THEN
        IF SQLERRM <> 'contexto_auditoria_invalido' THEN RAISE; END IF;
    END;
    RAISE NOTICE 'DSF_RESULT|TS108|contexto_auditoria_invalido';
END $$;
ROLLBACK;
SELECT 'DSF_ROLLBACK|TS108';
