-- Besoin 7 : taux d'évolution du nombre de ventes entre le premier et le deuxième trimestre 2020.
-- Le type de bien n'est pas précisé : toutes les ventes sont comptées.
-- Le calcul se lit en trois étapes.
-- Taux d'évolution = (ventes du deuxième trimestre - ventes du premier trimestre)
--                    / ventes du premier trimestre * 100
WITH ventes_premier_trimestre AS (
    -- Étape 1 : nombre de ventes du premier trimestre 2020.
    SELECT count(*) AS nombre_de_ventes
    FROM mart.transaction t
    WHERE t.transaction_date BETWEEN DATE '2020-01-01' AND DATE '2020-03-31'
),
ventes_deuxieme_trimestre AS (
    -- Étape 2 : nombre de ventes du deuxième trimestre 2020.
    SELECT count(*) AS nombre_de_ventes
    FROM mart.transaction t
    WHERE t.transaction_date BETWEEN DATE '2020-04-01' AND DATE '2020-06-30'
)
-- Étape 3 : taux d'évolution entre les deux trimestres.
SELECT premier.nombre_de_ventes AS "Ventes premier trimestre 2020",
       deuxieme.nombre_de_ventes AS "Ventes deuxième trimestre 2020",
       round(
           (deuxieme.nombre_de_ventes - premier.nombre_de_ventes)
           * 100.0 / premier.nombre_de_ventes,
           2
       ) AS "Taux d'évolution (%)"
FROM ventes_premier_trimestre premier
CROSS JOIN ventes_deuxieme_trimestre deuxieme;
