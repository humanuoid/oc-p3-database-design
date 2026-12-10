-- PH2.2-01 : chargement brut des trois sources CSV dans les tables de staging.
--
-- Sources : /data/*.csv, montage en lecture seule de Resources/Data (compose.yaml).
-- La donnée brute reste locale et hors du dépôt (.gitignore : Resources/Data/*.csv).
--
-- Tout est chargé en text : codes 2A/2B, zéros initiaux et virgules décimales
-- sont préservés tels quels. Aucune transformation métier à cette étape :
-- seule une projection des colonnes retenues (sql/01_structure/02_staging.sql) est faite.
--
-- Rejouable : TRUNCATE en tête de script. L'en-tête de chaque CSV est contrôlé
-- (lecture des premiers octets du fichier) et le volume chargé est comparé au
-- nombre de lignes du fichier, passé en -v par `make db-load`.
--
-- Lancement :
--   make db-load

\set ON_ERROR_STOP on
SET client_encoding = 'UTF8';

TRUNCATE staging.raw_transaction, staging.raw_city, staging.raw_ref_geo;

-- ---------------------------------------------------------------------------
-- data_transactions.csv (46 colonnes) -> staging.raw_transaction (11 colonnes)
-- ---------------------------------------------------------------------------
CREATE TEMP TABLE load_transaction (
    c01 text, c02 text, c03 text, c04 text, c05 text, c06 text, c07 text, c08 text,
    c09 text, c10 text, c11 text, c12 text, c13 text, c14 text, c15 text, c16 text,
    c17 text, c18 text, c19 text, c20 text, c21 text, c22 text, c23 text, c24 text,
    c25 text, c26 text, c27 text, c28 text, c29 text, c30 text, c31 text, c32 text,
    c33 text, c34 text, c35 text, c36 text, c37 text, c38 text, c39 text, c40 text,
    c41 text, c42 text, c43 text, c44 text, c45 text, c46 text
);
\copy load_transaction FROM '/data/data_transactions.csv' WITH (FORMAT csv, DELIMITER ';', HEADER true, ENCODING 'UTF8')

DO $$
DECLARE entete text;
BEGIN
    entete := split_part(pg_read_file('/data/data_transactions.csv', 0, 8192), E'\n', 1);
    IF entete IS DISTINCT FROM 'Code service CH;Reference document;1 Articles CGI;2 Articles CGI;3 Articles CGI;4 Articles CGI;5 Articles CGI;No disposition;Date mutation;Nature mutation;Valeur fonciere;No voie;B/T/Q;Code type de voie;Type de voie;Code voie;Voie;Code ID commune;Code postal;Commune;Code departement;Code commune;Préfixe de section;Section;No plan;No Volume;1er lot;Surface Carrez du 1er lot;2eme lot;Surface Carrez du 2eme lot;3eme lot;Surface Carrez du 3eme lot;4eme lot;Surface Carrez du 4eme lot;5eme lot;Surface Carrez du 5eme lot;Nombre de lots;Code type local;Type local;Identifiant local;Surface reelle bati;Nombre pieces principales;Nature culture;Nature culture speciale;Surface terrain;Nom de l''acquereur' THEN
        RAISE EXCEPTION 'En-tête inattendu dans data_transactions.csv : %', entete;
    END IF;
END $$;

INSERT INTO staging.raw_transaction
    (date_mutation, valeur_fonciere, commune, code_departement, code_commune,
     type_local, surface_reelle_bati, nombre_pieces_principales, code_voie, no_plan, premier_lot)
SELECT c09, c11, c20, c21, c22, c39, c41, c42, c16, c25, c27
FROM load_transaction;

DROP TABLE load_transaction;

-- ---------------------------------------------------------------------------
-- data_ref_geo.csv (37 colonnes) -> staging.raw_ref_geo (4 colonnes)
-- ---------------------------------------------------------------------------
CREATE TEMP TABLE load_ref_geo (
    c01 text, c02 text, c03 text, c04 text, c05 text, c06 text, c07 text, c08 text,
    c09 text, c10 text, c11 text, c12 text, c13 text, c14 text, c15 text, c16 text,
    c17 text, c18 text, c19 text, c20 text, c21 text, c22 text, c23 text, c24 text,
    c25 text, c26 text, c27 text, c28 text, c29 text, c30 text, c31 text, c32 text,
    c33 text, c34 text, c35 text, c36 text, c37 text
);
\copy load_ref_geo FROM '/data/data_ref_geo.csv' WITH (FORMAT csv, DELIMITER ';', HEADER true, ENCODING 'UTF8')

DO $$
DECLARE entete text;
BEGIN
    entete := split_part(pg_read_file('/data/data_ref_geo.csv', 0, 8192), E'\n', 1);
    IF entete IS DISTINCT FROM 'regrgp_nom;reg_nom;reg_nom_old;aca_nom;dep_nom;com_code;com_code1;com_code2;com_id;com_nom_maj_court;com_nom_maj;com_nom;uu_code;uu_id;uucr_id;uucr_nom;ze_id;dep_code;dep_id;dep_nom_num;dep_num_nom;aca_code;aca_id;reg_code;reg_id;reg_code_old;reg_id_old;fd_id;fr_id;fe_id;uu_id_99;au_code;au_id;auc_id;auc_nom;uu_id_10;geolocalisation' THEN
        RAISE EXCEPTION 'En-tête inattendu dans data_ref_geo.csv : %', entete;
    END IF;
END $$;

INSERT INTO staging.raw_ref_geo (reg_nom, dep_nom, com_code, geolocalisation)
SELECT c02, c05, c06, c37
FROM load_ref_geo;

DROP TABLE load_ref_geo;

-- ---------------------------------------------------------------------------
-- data_cities.csv (9 colonnes) -> staging.raw_city (6 colonnes)
-- ---------------------------------------------------------------------------
CREATE TEMP TABLE load_city (
    c01 text, c02 text, c03 text, c04 text, c05 text, c06 text, c07 text, c08 text, c09 text
);
\copy load_city FROM '/data/data_cities.csv' WITH (FORMAT csv, DELIMITER ';', HEADER true, ENCODING 'UTF8')

DO $$
DECLARE entete text;
BEGIN
    entete := split_part(pg_read_file('/data/data_cities.csv', 0, 8192), E'\n', 1);
    IF entete IS DISTINCT FROM 'CODREG;CODDEP;CODARR;CODCAN;CODCOM;COM;PMUN;PCAP;PTOT' THEN
        RAISE EXCEPTION 'En-tête inattendu dans data_cities.csv : %', entete;
    END IF;
END $$;

INSERT INTO staging.raw_city (coddep, codcom, com, pmun, pcap, ptot)
SELECT c02, c05, c06, c07, c08, c09
FROM load_city;

DROP TABLE load_city;

-- ---------------------------------------------------------------------------
-- Contrôles : les volumes chargés doivent correspondre aux fichiers CSV
-- (compteurs passés en -v par `make db-load` : lignes du fichier - 1 en-tête).
-- ---------------------------------------------------------------------------
CREATE TEMP TABLE controle (table_chargee text, attendu bigint, lu bigint);
INSERT INTO controle (table_chargee, attendu, lu) VALUES
    ('staging.raw_transaction', :expected_transaction, (SELECT count(*) FROM staging.raw_transaction)),
    ('staging.raw_city',        :expected_city,        (SELECT count(*) FROM staging.raw_city)),
    ('staging.raw_ref_geo',     :expected_ref_geo,     (SELECT count(*) FROM staging.raw_ref_geo));

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM controle WHERE attendu <> lu) THEN
        RAISE EXCEPTION 'Volumes chargés différents des fichiers CSV : %',
            (SELECT string_agg(table_chargee || ' : ' || lu || ' chargé, ' || attendu || ' attendu', ', ')
             FROM controle WHERE attendu <> lu);
    END IF;
END $$;

-- Récapitulatif des volumes chargés
SELECT table_chargee, lu AS lignes_chargees, attendu AS lignes_fichier_csv
FROM controle
ORDER BY 1;

DROP TABLE controle;

-- Contrôles de préservation du brut (affichage) : 2A/2B, zéros initiaux, virgules
SELECT count(*) AS transactions_dept_2a_2b
FROM staging.raw_transaction WHERE code_departement IN ('2A', '2B');
SELECT count(*) AS transactions_code_commune_zero_initial
FROM staging.raw_transaction WHERE code_commune LIKE '0%';
SELECT count(*) AS transactions_surface_virgule_decimale
FROM staging.raw_transaction WHERE surface_reelle_bati LIKE '%,%';
SELECT count(*) AS ref_geo_com_code_2a_2b
FROM staging.raw_ref_geo WHERE com_code LIKE '2A%' OR com_code LIKE '2B%';
SELECT count(*) AS cities_codcom_zero_initial
FROM staging.raw_city WHERE codcom LIKE '0%';
