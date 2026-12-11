-- Besoin 11 : valeurs foncières moyennes des 3 communes les mieux classées
-- dans les départements 6, 13, 33, 59 et 69.
-- Les départements sont identifiés par leur code dans la source.
-- Le type de bien n'est pas précisé : toutes les ventes sont comptées.
-- Les communes des cinq départements sont classées ensemble, sur la moyenne
-- de leurs valeurs foncières. Le calcul se lit en deux étapes.
WITH valeurs_par_commune AS (
    -- Étape 1 : valeur foncière moyenne de chaque commune des cinq départements.
    SELECT m.id AS municipality_id,
           m.municipality_name,
           d.department_name,
           count(t.id) AS nombre_de_ventes,
           avg(t.property_value) AS valeur_fonciere_moyenne
    FROM mart.transaction t
    JOIN mart.property p ON p.id = t.property_id
    JOIN mart.municipality m ON m.id = p.municipality_id
    JOIN mart.department d ON d.id = m.department_id
    WHERE d.department_code IN ('06', '13', '33', '59', '69')
    GROUP BY m.id, m.municipality_name, d.department_name
)
-- Étape 2 : classement des communes, de la valeur foncière moyenne la plus élevée
-- à la plus faible, limité aux 3 premières.
SELECT municipality_name AS "Commune",
       department_name AS "Département",
       nombre_de_ventes AS "Nombre de ventes",
       round(valeur_fonciere_moyenne, 2) AS "Valeur foncière moyenne (euros)"
FROM valeurs_par_commune
ORDER BY valeur_fonciere_moyenne DESC, municipality_name
LIMIT 3;
