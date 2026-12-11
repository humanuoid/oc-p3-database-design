-- Besoin 10 : différence en pourcentage du prix au mètre carré entre un appartement
-- de 2 pièces et un appartement de 3 pièces.
-- Le prix au mètre carré de chaque catégorie est la moyenne des prix au mètre carré
-- de ses ventes. Le calcul se lit en trois étapes.
-- Différence en pourcentage = (prix au mètre carré des 3 pièces - prix au mètre carré des 2 pièces)
--                             / prix au mètre carré des 2 pièces * 100
WITH appartements_2_pieces AS (
    -- Étape 1 : prix moyen au mètre carré des appartements de 2 pièces.
    SELECT avg(t.property_value / p.built_area_sqm) AS prix_m2_moyen
    FROM mart.transaction t
    JOIN mart.property p ON p.id = t.property_id
    WHERE p.property_type = 'Appartement'
      AND p.room_count = 2
),
appartements_3_pieces AS (
    -- Étape 2 : prix moyen au mètre carré des appartements de 3 pièces.
    SELECT avg(t.property_value / p.built_area_sqm) AS prix_m2_moyen
    FROM mart.transaction t
    JOIN mart.property p ON p.id = t.property_id
    WHERE p.property_type = 'Appartement'
      AND p.room_count = 3
)
-- Étape 3 : écart entre les deux prix moyens.
SELECT round(deux.prix_m2_moyen, 2) AS "Prix moyen au mètre carré des 2 pièces (euros)",
       round(trois.prix_m2_moyen, 2) AS "Prix moyen au mètre carré des 3 pièces (euros)",
       round(trois.prix_m2_moyen - deux.prix_m2_moyen, 2) AS "Différence (euros par mètre carré)",
       round((trois.prix_m2_moyen - deux.prix_m2_moyen) * 100.0 / deux.prix_m2_moyen, 2)
           AS "Différence (%)"
FROM appartements_2_pieces deux
CROSS JOIN appartements_3_pieces trois;
