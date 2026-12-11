-- Besoin 9 : communes ayant enregistré au moins 50 ventes au premier trimestre 2020.
-- Le type de bien n'est pas précisé : toutes les ventes sont comptées.
-- Le résultat présente le nom de la commune et celui de son département,
-- trié du plus grand nombre de ventes au plus petit.
SELECT m.municipality_name AS "Commune",
       d.department_name AS "Département",
       count(*) AS "Nombre de ventes"
FROM mart.transaction t
JOIN mart.property p ON p.id = t.property_id
JOIN mart.municipality m ON m.id = p.municipality_id
JOIN mart.department d ON d.id = m.department_id
WHERE t.transaction_date BETWEEN DATE '2020-01-01' AND DATE '2020-03-31'
GROUP BY m.municipality_name, d.department_name
HAVING count(*) >= 50
ORDER BY count(*) DESC, m.municipality_name;
