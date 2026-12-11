-- Besoin 8 : classer les régions selon le prix au mètre carré des appartements
-- de plus de 4 pièces.
-- "Plus de 4 pièces" correspond à 5 pièces et plus.
-- Le prix au mètre carré d'une région est la moyenne des prix au mètre carré de ces ventes.
-- Le calcul se lit en deux étapes.
WITH ventes AS (
    -- Étape 1 : prix au mètre carré de chaque vente d'appartement de plus de 4 pièces,
    -- rattachée à sa région.
    SELECT r.id AS region_id,
           r.region_name,
           t.property_value / p.built_area_sqm AS prix_m2
    FROM mart.transaction t
    JOIN mart.property p ON p.id = t.property_id
    JOIN mart.municipality m ON m.id = p.municipality_id
    JOIN mart.department d ON d.id = m.department_id
    JOIN mart.region r ON r.id = d.region_id
    WHERE p.property_type = 'Appartement'
      AND p.room_count > 4
)
-- Étape 2 : classement des régions, du prix au mètre carré moyen le plus élevé
-- au plus faible.
SELECT region_name AS "Région",
       count(*) AS "Nombre de ventes",
       round(avg(prix_m2), 2) AS "Prix moyen au mètre carré (euros)"
FROM ventes
GROUP BY region_id, region_name
ORDER BY avg(prix_m2) DESC, region_name;
