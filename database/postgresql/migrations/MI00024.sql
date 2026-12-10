-- MI00024 - Geographic ISO2 format integrity.

ALTER TABLE cadastro.pais
ADD CONSTRAINT ck_pais_iso2_formato
CHECK (
    char_length(iso2) = 2
    AND iso2 COLLATE "C" ~ '^[A-Z]{2}$'
);

ALTER TABLE cadastro.cidade
ADD CONSTRAINT ck_cidade_pais_iso2_formato
CHECK (
    char_length(pais_iso2) = 2
    AND pais_iso2 COLLATE "C" ~ '^[A-Z]{2}$'
);
