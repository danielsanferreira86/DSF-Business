BEGIN;
SET LOCAL TIME ZONE 'UTC';
DO $$
DECLARE
    actual text;
    violated text;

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
    ) <> 25 OR EXISTS (
        SELECT 1
        FROM core.implantacao
    ) THEN
        RAISE EXCEPTION 'Unexpected TEST baseline';
    END IF;
    IF EXISTS (SELECT 1 FROM cadastro.pais) OR EXISTS (SELECT 1 FROM cadastro.estado) OR EXISTS (SELECT 1 FROM cadastro.cidade) THEN RAISE EXCEPTION 'Geography fixture requires empty tables'; END IF;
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
    BEGIN
INSERT INTO cadastro.pais (nome,iso2,iso3,origem_dados,situacao_validacao,criado_em_utc) VALUES ('Invalid 0','br','XXX',1,1,'2026-01-01T00:00:00+00:00');
RAISE EXCEPTION 'Unexpected country acceptance 0';
EXCEPTION WHEN check_violation THEN GET STACKED DIAGNOSTICS violated = CONSTRAINT_NAME; IF violated <> 'ck_pais_iso2_formato' THEN RAISE; END IF;
END;
BEGIN
INSERT INTO cadastro.pais (nome,iso2,iso3,origem_dados,situacao_validacao,criado_em_utc) VALUES ('Invalid 1','B1','XXX',1,1,'2026-01-01T00:00:00+00:00');
RAISE EXCEPTION 'Unexpected country acceptance 1';
EXCEPTION WHEN check_violation THEN GET STACKED DIAGNOSTICS violated = CONSTRAINT_NAME; IF violated <> 'ck_pais_iso2_formato' THEN RAISE; END IF;
END;
BEGIN
INSERT INTO cadastro.pais (nome,iso2,iso3,origem_dados,situacao_validacao,criado_em_utc) VALUES ('Invalid 2','B','XXX',1,1,'2026-01-01T00:00:00+00:00');
RAISE EXCEPTION 'Unexpected country acceptance 2';
EXCEPTION WHEN check_violation THEN GET STACKED DIAGNOSTICS violated = CONSTRAINT_NAME; IF violated <> 'ck_pais_iso2_formato' THEN RAISE; END IF;
END;
BEGIN
INSERT INTO cadastro.pais (nome,iso2,iso3,origem_dados,situacao_validacao,criado_em_utc) VALUES ('Invalid 3','','XXX',1,1,'2026-01-01T00:00:00+00:00');
RAISE EXCEPTION 'Unexpected country acceptance 3';
EXCEPTION WHEN check_violation THEN GET STACKED DIAGNOSTICS violated = CONSTRAINT_NAME; IF violated <> 'ck_pais_iso2_formato' THEN RAISE; END IF;
END;
BEGIN
INSERT INTO cadastro.pais (nome,iso2,iso3,origem_dados,situacao_validacao,criado_em_utc) VALUES ('Invalid 4','B ','XXX',1,1,'2026-01-01T00:00:00+00:00');
RAISE EXCEPTION 'Unexpected country acceptance 4';
EXCEPTION WHEN check_violation THEN GET STACKED DIAGNOSTICS violated = CONSTRAINT_NAME; IF violated <> 'ck_pais_iso2_formato' THEN RAISE; END IF;
END;
BEGIN
INSERT INTO cadastro.pais (nome,iso2,iso3,origem_dados,situacao_validacao,criado_em_utc) VALUES ('Invalid 5',' B','XXX',1,1,'2026-01-01T00:00:00+00:00');
RAISE EXCEPTION 'Unexpected country acceptance 5';
EXCEPTION WHEN check_violation THEN GET STACKED DIAGNOSTICS violated = CONSTRAINT_NAME; IF violated <> 'ck_pais_iso2_formato' THEN RAISE; END IF;
END;
BEGIN
INSERT INTO cadastro.pais (nome,iso2,iso3,origem_dados,situacao_validacao,criado_em_utc) VALUES ('Invalid 6',chr(66)||chr(193),'XXX',1,1,'2026-01-01T00:00:00+00:00');
RAISE EXCEPTION 'Unexpected country acceptance 6';
EXCEPTION WHEN check_violation THEN GET STACKED DIAGNOSTICS violated = CONSTRAINT_NAME; IF violated <> 'ck_pais_iso2_formato' THEN RAISE; END IF;
END;
BEGIN
INSERT INTO cadastro.pais (nome,iso2,iso3,origem_dados,situacao_validacao,criado_em_utc) VALUES ('Invalid 7',chr(65314)||chr(65330),'XXX',1,1,'2026-01-01T00:00:00+00:00');
RAISE EXCEPTION 'Unexpected country acceptance 7';
EXCEPTION WHEN check_violation THEN GET STACKED DIAGNOSTICS violated = CONSTRAINT_NAME; IF violated <> 'ck_pais_iso2_formato' THEN RAISE; END IF;
END;
BEGIN
INSERT INTO cadastro.pais (nome,iso2,iso3,origem_dados,situacao_validacao,criado_em_utc) VALUES ('Invalid 8',chr(66)||chr(9),'XXX',1,1,'2026-01-01T00:00:00+00:00');
RAISE EXCEPTION 'Unexpected country acceptance 8';
EXCEPTION WHEN check_violation THEN GET STACKED DIAGNOSTICS violated = CONSTRAINT_NAME; IF violated <> 'ck_pais_iso2_formato' THEN RAISE; END IF;
END;
BEGIN
INSERT INTO cadastro.pais (nome,iso2,iso3,origem_dados,situacao_validacao,criado_em_utc) VALUES ('Invalid 9',NULL,'XXX',1,1,'2026-01-01T00:00:00+00:00');
RAISE EXCEPTION 'Unexpected country acceptance 9';
EXCEPTION WHEN not_null_violation THEN NULL;
END;
BEGIN
INSERT INTO cadastro.pais (nome,iso2,iso3,origem_dados,situacao_validacao,criado_em_utc) VALUES ('Invalid 10','XYZ','XXX',1,1,'2026-01-01T00:00:00+00:00');
RAISE EXCEPTION 'Unexpected country acceptance 10';
EXCEPTION WHEN string_data_right_truncation THEN NULL;
END;
BEGIN
INSERT INTO cadastro.cidade (pais_id,pais_iso2,estado_id,nome,origem_dados,situacao_validacao,criado_em_utc,estado_chave) SELECT id,'br',(SELECT id FROM cadastro.estado WHERE nome='Test'),'Invalid city 0',1,1,'2026-01-01T00:00:00+00:00',COALESCE((SELECT id FROM cadastro.estado WHERE nome='Test'),0) FROM cadastro.pais WHERE iso2='BR';
RAISE EXCEPTION 'Unexpected city acceptance 0';
EXCEPTION WHEN check_violation OR foreign_key_violation THEN GET STACKED DIAGNOSTICS violated = CONSTRAINT_NAME; IF violated <> 'ck_cidade_pais_iso2_formato' THEN RAISE; END IF;
END;
BEGIN
INSERT INTO cadastro.cidade (pais_id,pais_iso2,estado_id,nome,origem_dados,situacao_validacao,criado_em_utc,estado_chave) SELECT id,'BR',NULL,'Invalid city 1',1,1,'2026-01-01T00:00:00+00:00',COALESCE(NULL,0) FROM cadastro.pais WHERE iso2='BR';
RAISE EXCEPTION 'Unexpected city acceptance 1';
EXCEPTION WHEN check_violation OR foreign_key_violation THEN GET STACKED DIAGNOSTICS violated = CONSTRAINT_NAME; IF violated <> 'ck_cidade_br_estado' THEN RAISE; END IF;
END;
BEGIN
INSERT INTO cadastro.cidade (pais_id,pais_iso2,estado_id,nome,origem_dados,situacao_validacao,criado_em_utc,estado_chave) SELECT id,'ZZ',(SELECT id FROM cadastro.estado WHERE nome='Test'),'Invalid city 2',1,1,'2026-01-01T00:00:00+00:00',COALESCE((SELECT id FROM cadastro.estado WHERE nome='Test'),0) FROM cadastro.pais WHERE iso2='BR';
RAISE EXCEPTION 'Unexpected city acceptance 2';
EXCEPTION WHEN check_violation OR foreign_key_violation THEN GET STACKED DIAGNOSTICS violated = CONSTRAINT_NAME; IF violated <> 'fk_cidade_pais_iso2' THEN RAISE; END IF;
END;
BEGIN
INSERT INTO cadastro.cidade (pais_id,pais_iso2,estado_id,nome,origem_dados,situacao_validacao,criado_em_utc,estado_chave) SELECT id,'BR',(SELECT id FROM cadastro.estado WHERE nome='Foreign'),'Invalid city 3',1,1,'2026-01-01T00:00:00+00:00',COALESCE((SELECT id FROM cadastro.estado WHERE nome='Foreign'),0) FROM cadastro.pais WHERE iso2='BR';
RAISE EXCEPTION 'Unexpected city acceptance 3';
EXCEPTION WHEN check_violation OR foreign_key_violation THEN GET STACKED DIAGNOSTICS violated = CONSTRAINT_NAME; IF violated <> 'fk_cidade_pais_estado' THEN RAISE; END IF;
END;
END $$;
ROLLBACK;
DO $$ BEGIN IF EXISTS (SELECT 1 FROM cadastro.pais) OR EXISTS (SELECT 1 FROM cadastro.estado) OR EXISTS (SELECT 1 FROM cadastro.cidade) THEN RAISE EXCEPTION 'Fixture residue'; END IF; END $$;
SELECT 'DSF_RESULT|TS112|geographic_codes_verified';
SELECT 'DSF_ROLLBACK|TS112';
