-- Besoin 2 : nombre de ventes d'appartements par région au premier semestre 2020.
-- Le bien est rattaché à sa commune, la commune à son département, le département à sa région.
-- Le résultat présente le nom de la région et est trié du plus grand nombre de ventes au plus petit.
SELECT r.region_name AS "Région",
       count(*) AS "Nombre de ventes d'appartements"
FROM mart.transaction t
JOIN mart.property p ON p.id = t.property_id
JOIN mart.municipality m ON m.id = p.municipality_id
JOIN mart.department d ON d.id = m.department_id
JOIN mart.region r ON r.id = d.region_id
WHERE p.property_type = 'Appartement'
  AND t.transaction_date BETWEEN DATE '2020-01-01' AND DATE '2020-06-30'
GROUP BY r.region_name
ORDER BY count(*) DESC, r.region_name;
