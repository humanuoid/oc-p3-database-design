-- Besoin 12 : les 20 communes ayant le plus de transactions pour 1 000 habitants,
-- parmi les communes de plus de 10 000 habitants.
-- Le type de bien n'est pas précisé : toutes les ventes sont comptées.
-- La population retenue est la population totale du recensement (total_population),
-- pour l'année de référence 2020.
-- Transactions pour 1 000 habitants = nombre de transactions * 1 000 / population totale
-- Dans le calcul, 1000 est écrit 1000.0 : un nombre décimal force une division décimale.
-- Avec 1000 seul, la division de deux nombres entiers perd les décimales (127 * 1000 / 21735 donne 5).
-- Le calcul se lit en trois étapes.
WITH transactions_par_commune AS (
    -- Étape 1 : nombre de transactions de chaque commune.
    SELECT m.id AS municipality_id,
           count(t.id) AS nombre_de_transactions
    FROM mart.transaction t
    JOIN mart.property p ON p.id = t.property_id
    JOIN mart.municipality m ON m.id = p.municipality_id
    GROUP BY m.id
),
population AS (
    -- Étape 2 : population totale de chaque commune pour l'année 2020.
    SELECT municipality_id,
           total_population
    FROM mart.municipality_population
    WHERE reference_year = 2020
)
-- Étape 3 : transactions pour 1 000 habitants des communes de plus de 10 000 habitants,
-- classées de la valeur la plus élevée à la plus faible, limitées aux 20 premières.
SELECT m.municipality_name AS "Commune",
       d.department_name AS "Département",
       pop.total_population AS "Population totale",
       tr.nombre_de_transactions AS "Nombre de transactions",
       round(tr.nombre_de_transactions * 1000.0 / pop.total_population, 2)
           AS "Transactions pour 1 000 habitants"
FROM transactions_par_commune tr
JOIN population pop ON pop.municipality_id = tr.municipality_id
JOIN mart.municipality m ON m.id = tr.municipality_id
JOIN mart.department d ON d.id = m.department_id
WHERE pop.total_population > 10000
ORDER BY tr.nombre_de_transactions * 1000.0 / pop.total_population DESC, m.municipality_name
LIMIT 20;
