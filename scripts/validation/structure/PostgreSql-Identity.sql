SELECT EXISTS (
    SELECT 1 FROM core.identidade_ambiente
    WHERE id = 1 AND uuid = :'DsfEnvironmentId'::uuid
) AS dsf_bound \gset
\if :dsf_bound
\else
DO $$ BEGIN RAISE EXCEPTION 'Persistent TEST environment identity mismatch'; END $$;
\endif
