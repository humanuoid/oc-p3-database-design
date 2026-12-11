-- Besoin 5 : prix moyen au mètre carré d'une maison en Île-de-France.
-- Le calcul se lit en deux étapes.
WITH ventes AS (
    -- Étape 1 : prix au mètre carré de chaque vente de maison en Île-de-France.
    SELECT r.region_name,
           t.property_value / p.built_area_sqm AS prix_m2
    FROM mart.transaction t
    JOIN mart.property p ON p.id = t.property_id
    JOIN mart.municipality m ON m.id = p.municipality_id
    JOIN mart.department d ON d.id = m.department_id
    JOIN mart.region r ON r.id = d.region_id
    WHERE p.property_type = 'Maison'
      AND r.region_name = 'Ile-de-France'
)
-- Étape 2 : prix moyen au mètre carré de ces ventes.
SELECT region_name AS "Région",
       count(*) AS "Nombre de ventes de maisons",
       round(avg(prix_m2), 2) AS "Prix moyen au mètre carré (euros)"
FROM ventes
GROUP BY region_name;
