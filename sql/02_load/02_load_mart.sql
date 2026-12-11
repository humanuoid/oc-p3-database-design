-- PH2.2-02 : alimentation des tables métiers à partir du staging.
--
-- Chaque table est remplie par INSERT INTO ... SELECT, dans l'ordre des
-- dépendances : region, department, municipality, municipality_population,
-- property, transaction.
--
-- Le référentiel géographique provient de staging.raw_ref_geo : toutes les
-- communes qu'il contient sont chargées. Les rattachements se font par les
-- codes INSEE : une transaction dont les codes ne figurent pas dans le
-- référentiel n'est pas chargée.
--
-- Le staging ne contient que du texte. CAST(... AS type) convertit une
-- valeur texte vers le type de la colonne cible.
--
-- Lignes rejetées : valeur foncière absente, ou surface absente ou nulle.
-- Elles sont comptées en fin de script.
--
-- Tout le script tient dans une transaction : en cas d'échec, les tables
-- métiers restent dans leur état antérieur.
-- Rejouable. Lancement : make db-transform

BEGIN;

-- 0. Vidage des tables métiers, toutes dans la même instruction.
TRUNCATE mart.transaction, mart.property, mart.municipality_population,
         mart.municipality, mart.department, mart.region;

-- 1. Régions : une ligne par nom de région.
INSERT INTO mart.region (region_name)
SELECT DISTINCT reg_nom
FROM staging.raw_ref_geo;

-- 2. Départements.
-- Le code de la commune comporte toujours le code de la commune sur trois
-- caractères à la fin. Ce qui le précède est le code du département :
-- deux caractères ("01", "2A"), sauf pour les communes dont le code
-- commence par 97 ou 98, où il en fait trois ("971").
INSERT INTO mart.department (region_id, department_code, department_name)
SELECT DISTINCT r.id,
       CASE WHEN g.com_code LIKE '97%' OR g.com_code LIKE '98%'
            THEN left(g.com_code, 3)
            ELSE left(g.com_code, 2)
       END,
       g.dep_nom
FROM staging.raw_ref_geo g
JOIN mart.region r ON r.region_name = g.reg_nom;

-- 3. Communes : toutes celles du référentiel géographique.
-- Le nom vient de data_cities (COM). Les communes absentes de data_cities
-- prennent le nom com_nom de data_ref_geo : c'est le rôle de LEFT JOIN et
-- de coalesce, qui garde le premier des deux noms renseigné.
-- La géolocalisation de la source est une seule valeur "latitude,longitude" :
-- split_part la découpe sur la virgule.
-- Certaines villes de la source ont un accent mal encodé ("Ã«" au lieu de
-- "ë"). Chaque replace corrige une lettre. Les autres noms ne changent pas.
INSERT INTO mart.municipality (department_id, municipality_code, municipality_name, latitude, longitude)
SELECT d.id,
       right(g.com_code, 3),
       replace(replace(replace(replace(replace(replace(replace(coalesce(c.com, g.com_nom),
           'Ã' || chr(160), 'à'),   -- espace insécable après le Ã
           'Ã«', 'ë'),
           'Ã¯', 'ï'),
           'Ã¿', 'ÿ'),
           'Ã”', 'Ô'),
           'Ã¼', 'ü'),
           'ÃŽ', 'Î'),
       CAST(split_part(g.geolocalisation, ',', 1) AS numeric),
       CAST(split_part(g.geolocalisation, ',', 2) AS numeric)
FROM staging.raw_ref_geo g
JOIN mart.department d
  ON d.department_code = CASE WHEN g.com_code LIKE '97%' OR g.com_code LIKE '98%'
                              THEN left(g.com_code, 3)
                              ELSE left(g.com_code, 2)
                         END
LEFT JOIN staging.raw_city c ON c.coddep || c.codcom = g.com_code;

-- 4. Populations : une ligne par commune recensée dans data_cities.
-- L'année de référence n'est dans aucun fichier source : elle est passée
-- par make db-transform.
INSERT INTO mart.municipality_population
    (municipality_id, reference_year, municipal_population, counted_apart_population, total_population)
SELECT m.id,
       :reference_year,
       CAST(c.pmun AS integer),
       CAST(c.pcap AS integer),
       CAST(c.ptot AS integer)
FROM staging.raw_city c
JOIN mart.department d ON d.department_code = c.coddep
JOIN mart.municipality m ON m.department_id = d.id AND m.municipality_code = c.codcom;

-- 5. Biens : identifiés par la commune, le code de voie, le numéro de plan
-- et le premier lot. La source écrit les décimales avec une virgule :
-- replace la remplace par un point avant la conversion en nombre.
-- Les lignes sans valeur foncière ou sans surface sont écartées.
INSERT INTO mart.property
    (municipality_id, street_code, parcel_number, first_lot_number, property_type, built_area_sqm, room_count)
SELECT m.id,
       t.code_voie,
       t.no_plan,
       t.premier_lot,
       t.type_local,
       CAST(replace(t.surface_reelle_bati, ',', '.') AS numeric),
       CAST(t.nombre_pieces_principales AS integer)
FROM staging.raw_transaction t
JOIN mart.department d ON d.department_code = t.code_departement
JOIN mart.municipality m ON m.department_id = d.id AND m.municipality_code = t.code_commune
WHERE t.valeur_fonciere IS NOT NULL
  AND CAST(t.surface_reelle_bati AS numeric) > 0;

-- 6. Transactions : rattachées au bien par la commune et la référence cadastrale.
-- to_date convertit la date de la source (AAAA/MM/JJ) en date.
INSERT INTO mart.transaction (property_id, transaction_date, property_value)
SELECT p.id,
       to_date(t.date_mutation, 'YYYY/MM/DD'),
       CAST(replace(t.valeur_fonciere, ',', '.') AS numeric)
FROM staging.raw_transaction t
JOIN mart.department d ON d.department_code = t.code_departement
JOIN mart.municipality m ON m.department_id = d.id AND m.municipality_code = t.code_commune
JOIN mart.property p ON p.municipality_id = m.id
                    AND p.street_code = t.code_voie
                    AND p.parcel_number = t.no_plan
                    AND p.first_lot_number = t.premier_lot
WHERE t.valeur_fonciere IS NOT NULL
  AND CAST(t.surface_reelle_bati AS numeric) > 0;

-- 7. Contrôle de clôture : une ligne par table, puis les rejets.
-- lignes de staging.raw_transaction = transactions + transactions rejetées.
SELECT 'region' AS table_chargee, count(*) FROM mart.region
UNION ALL SELECT 'department', count(*) FROM mart.department
UNION ALL SELECT 'municipality', count(*) FROM mart.municipality
UNION ALL SELECT 'municipality_population', count(*) FROM mart.municipality_population
UNION ALL SELECT 'property', count(*) FROM mart.property
UNION ALL SELECT 'transaction', count(*) FROM mart.transaction
UNION ALL
SELECT 'transaction rejetee', count(*)
FROM staging.raw_transaction
WHERE valeur_fonciere IS NULL
   OR surface_reelle_bati IS NULL
   OR CAST(surface_reelle_bati AS numeric) <= 0
UNION ALL SELECT 'source raw_transaction', count(*) FROM staging.raw_transaction;

COMMIT;
