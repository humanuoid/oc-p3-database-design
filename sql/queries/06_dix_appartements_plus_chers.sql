-- Besoin 6 : les 10 appartements les plus chers, avec leur région et leur surface.
-- Le classement porte sur la valeur foncière de la vente.
-- En cas d'égalité de valeur, l'identifiant de la vente départage deux ventes.
SELECT t.property_value AS "Valeur foncière (euros)",
       r.region_name AS "Région",
       p.built_area_sqm AS "Surface bâtie (mètres carrés)"
FROM mart.transaction t
JOIN mart.property p ON p.id = t.property_id
JOIN mart.municipality m ON m.id = p.municipality_id
JOIN mart.department d ON d.id = m.department_id
JOIN mart.region r ON r.id = d.region_id
WHERE p.property_type = 'Appartement'
ORDER BY t.property_value DESC, t.id
LIMIT 10;
