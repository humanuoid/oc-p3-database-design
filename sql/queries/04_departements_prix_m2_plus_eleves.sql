-- Besoin 4 : les 10 départements où le prix au mètre carré est le plus élevé.
-- Le type de bien n'est pas précisé : toutes les ventes sont comptées.
-- Le prix au mètre carré d'un département est la moyenne des prix au mètre carré
-- de ses ventes. Le calcul se lit en deux étapes.
WITH ventes AS (
    -- Étape 1 : prix au mètre carré de chaque vente, rattachée à son département.
    SELECT d.id AS department_id,
           d.department_name,
           t.property_value / p.built_area_sqm AS prix_m2
    FROM mart.transaction t
    JOIN mart.property p ON p.id = t.property_id
    JOIN mart.municipality m ON m.id = p.municipality_id
    JOIN mart.department d ON d.id = m.department_id
)
-- Étape 2 : prix au mètre carré moyen par département, du plus élevé au plus faible.
-- Le regroupement porte sur l'identifiant du département : une ligne par département.
SELECT department_name AS "Département",
       count(*) AS "Nombre de ventes",
       round(avg(prix_m2), 2) AS "Prix moyen au mètre carré (euros)"
FROM ventes
GROUP BY department_id, department_name
ORDER BY avg(prix_m2) DESC, department_name
LIMIT 10;
