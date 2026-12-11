-- PH2.2-01 : chargement brut des trois sources CSV dans les tables de staging.
--
-- Sources : /data/*.csv, montage en lecture seule de Resources/Data (compose.yaml).
-- La donnée brute reste locale et hors du dépôt (.gitignore).
--
-- Tout est chargé en text : codes 2A/2B, zéros initiaux et virgules décimales
-- sont conservés tels quels. Aucune transformation métier : chaque CSV est copié
-- tel quel dans une table temporaire, puis les colonnes retenues
-- (sql/01_structure/02_staging.sql) sont recopiées dans la table de staging.
--
-- Deux contrôles font échouer le script en cas d'écart :
--   1. l'en-tête de chaque CSV doit être identique à l'en-tête attendu ;
--   2. le nombre de lignes chargées doit être égal au nombre de lignes du CSV,
--      passé en paramètre par `make db-load`.
--
-- Rejouable : les tables de staging sont vidées avant le chargement.
-- Lancement : make db-load

-- 1. Contrôle des en-têtes, avant de vider les tables.
DO $$
DECLARE f record;
BEGIN
    FOR f IN
        SELECT * FROM (VALUES
            ('data_transactions.csv', 'Code service CH;Reference document;1 Articles CGI;2 Articles CGI;3 Articles CGI;4 Articles CGI;5 Articles CGI;No disposition;Date mutation;Nature mutation;Valeur fonciere;No voie;B/T/Q;Code type de voie;Type de voie;Code voie;Voie;Code ID commune;Code postal;Commune;Code departement;Code commune;Préfixe de section;Section;No plan;No Volume;1er lot;Surface Carrez du 1er lot;2eme lot;Surface Carrez du 2eme lot;3eme lot;Surface Carrez du 3eme lot;4eme lot;Surface Carrez du 4eme lot;5eme lot;Surface Carrez du 5eme lot;Nombre de lots;Code type local;Type local;Identifiant local;Surface reelle bati;Nombre pieces principales;Nature culture;Nature culture speciale;Surface terrain;Nom de l''acquereur'),
            ('data_ref_geo.csv', 'regrgp_nom;reg_nom;reg_nom_old;aca_nom;dep_nom;com_code;com_code1;com_code2;com_id;com_nom_maj_court;com_nom_maj;com_nom;uu_code;uu_id;uucr_id;uucr_nom;ze_id;dep_code;dep_id;dep_nom_num;dep_num_nom;aca_code;aca_id;reg_code;reg_id;reg_code_old;reg_id_old;fd_id;fr_id;fe_id;uu_id_99;au_code;au_id;auc_id;auc_nom;uu_id_10;geolocalisation'),
            ('data_cities.csv', 'CODREG;CODDEP;CODARR;CODCAN;CODCOM;COM;PMUN;PCAP;PTOT'))
        AS t (fichier, entete_attendu)
    LOOP
        IF split_part(pg_read_file('/data/' || f.fichier, 0, 8192), E'\n', 1)
           IS DISTINCT FROM f.entete_attendu THEN
            RAISE EXCEPTION 'En-tête inattendu dans %', f.fichier;
        END IF;
    END LOOP;
END $$;

-- 2. Chargement des CSV et projection des colonnes retenues.
TRUNCATE staging.raw_transaction, staging.raw_city, staging.raw_ref_geo;

-- data_transactions.csv (46 colonnes) vers staging.raw_transaction (11 colonnes)
CREATE TEMP TABLE src_transaction (
    c01 text, c02 text, c03 text, c04 text, c05 text, c06 text, c07 text, c08 text,
    c09 text, c10 text, c11 text, c12 text, c13 text, c14 text, c15 text, c16 text,
    c17 text, c18 text, c19 text, c20 text, c21 text, c22 text, c23 text, c24 text,
    c25 text, c26 text, c27 text, c28 text, c29 text, c30 text, c31 text, c32 text,
    c33 text, c34 text, c35 text, c36 text, c37 text, c38 text, c39 text, c40 text,
    c41 text, c42 text, c43 text, c44 text, c45 text, c46 text
);
\copy src_transaction FROM '/data/data_transactions.csv' WITH (FORMAT csv, DELIMITER ';', HEADER true, ENCODING 'UTF8')

INSERT INTO staging.raw_transaction
    (date_mutation, valeur_fonciere, commune, code_departement, code_commune,
     type_local, surface_reelle_bati, nombre_pieces_principales, code_voie, no_plan, premier_lot)
SELECT
    c09,  -- Date mutation
    c11,  -- Valeur fonciere
    c20,  -- Commune
    c21,  -- Code departement
    c22,  -- Code commune
    c39,  -- Type local
    c41,  -- Surface reelle bati
    c42,  -- Nombre pieces principales
    c16,  -- Code voie
    c25,  -- No plan
    c27   -- 1er lot
FROM src_transaction;

-- data_ref_geo.csv (37 colonnes) vers staging.raw_ref_geo (5 colonnes)
CREATE TEMP TABLE src_ref_geo (
    c01 text, c02 text, c03 text, c04 text, c05 text, c06 text, c07 text, c08 text,
    c09 text, c10 text, c11 text, c12 text, c13 text, c14 text, c15 text, c16 text,
    c17 text, c18 text, c19 text, c20 text, c21 text, c22 text, c23 text, c24 text,
    c25 text, c26 text, c27 text, c28 text, c29 text, c30 text, c31 text, c32 text,
    c33 text, c34 text, c35 text, c36 text, c37 text
);
\copy src_ref_geo FROM '/data/data_ref_geo.csv' WITH (FORMAT csv, DELIMITER ';', HEADER true, ENCODING 'UTF8')

INSERT INTO staging.raw_ref_geo (reg_nom, dep_nom, com_code, com_nom, geolocalisation)
SELECT
    c02,  -- reg_nom
    c05,  -- dep_nom
    c06,  -- com_code
    c12,  -- com_nom
    c37   -- geolocalisation
FROM src_ref_geo;

-- data_cities.csv (9 colonnes) vers staging.raw_city (6 colonnes)
CREATE TEMP TABLE src_city (
    c01 text, c02 text, c03 text, c04 text, c05 text, c06 text, c07 text, c08 text, c09 text
);
\copy src_city FROM '/data/data_cities.csv' WITH (FORMAT csv, DELIMITER ';', HEADER true, ENCODING 'UTF8')

INSERT INTO staging.raw_city (coddep, codcom, com, pmun, pcap, ptot)
SELECT
    c02,  -- CODDEP
    c05,  -- CODCOM
    c06,  -- COM
    c07,  -- PMUN
    c08,  -- PCAP
    c09   -- PTOT
FROM src_city;

-- 3. Contrôle des volumes : lignes chargées = lignes du CSV moins l'en-tête.
-- Une ligne de contrôle, une colonne par table : l'INSERT échoue si un volume
-- chargé ne respecte pas le CHECK du volume attendu.
CREATE TEMP TABLE controle_volumes (
    raw_transaction bigint CHECK (raw_transaction = :expected_transaction),
    raw_ref_geo     bigint CHECK (raw_ref_geo = :expected_ref_geo),
    raw_city        bigint CHECK (raw_city = :expected_city)
);

INSERT INTO controle_volumes
SELECT (SELECT count(*) FROM staging.raw_transaction),
       (SELECT count(*) FROM staging.raw_ref_geo),
       (SELECT count(*) FROM staging.raw_city);

SELECT * FROM controle_volumes;
