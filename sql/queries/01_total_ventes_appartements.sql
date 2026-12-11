-- Besoin 1 : nombre total d'appartements vendus au premier semestre 2020.
-- Une ligne de transaction correspond à la vente d'un bien.
-- Le type de bien est porté par la table property.
SELECT count(*) AS "Nombre de ventes d'appartements"
FROM mart.transaction t
JOIN mart.property p ON p.id = t.property_id
WHERE p.property_type = 'Appartement'
  AND t.transaction_date BETWEEN DATE '2020-01-01' AND DATE '2020-06-30';
