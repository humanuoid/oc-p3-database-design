-- Besoin 3 : proportion des ventes d'appartements selon le nombre de pièces.
-- Chaque ligne donne le nombre de ventes pour un nombre de pièces
-- et sa part, en pourcentage, dans le total des ventes d'appartements.
-- Le calcul se lit en trois étapes.
WITH ventes AS (
    -- Étape 1 : nombre de ventes d'appartements par nombre de pièces.
    SELECT p.room_count,
           count(*) AS nombre_de_ventes
    FROM mart.transaction t
    JOIN mart.property p ON p.id = t.property_id
    WHERE p.property_type = 'Appartement'
    GROUP BY p.room_count
),
total AS (
    -- Étape 2 : total des ventes d'appartements.
    SELECT sum(nombre_de_ventes) AS total
    FROM ventes
)
-- Étape 3 : part de chaque nombre de pièces dans le total.
SELECT v.room_count AS "Nombre de pièces",
       v.nombre_de_ventes AS "Nombre de ventes d'appartements",
       round(v.nombre_de_ventes * 100.0 / t.total, 2) AS "Part des ventes (%)"
FROM ventes v
CROSS JOIN total t
ORDER BY v.room_count;
