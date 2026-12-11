# Requêtes d'analyse : volumes, répartitions et évolutions

Ce document présente les résultats des premiers besoins d'analyse du [`BRIEF.md`](../BRIEF.md) : volumes de ventes, répartition par région et par nombre de pièces, évolution entre trimestres et communes les plus actives.

Tous les résultats sont obtenus par des requêtes SQL exécutées sur les tables métiers du schéma `mart` de la base PostgreSQL. Les autres besoins seront ajoutés à ce document au fil de leur traitement.

## Organisation des livrables

| Emplacement | Contenu |
|---|---|
| `sql/03_queries/` | Une requête SQL par besoin, numérotée par le rang du besoin dans le brief |
| `results/` | Résultat de chaque requête au format CSV, sous le même nom que le fichier SQL |
| Ce document | Hypothèses de lecture, résultats et commentaires factuels |

Les requêtes et leurs résultats se régénèrent avec `make db-queries`, après `make db-schema`, `make db-load` et `make db-transform`.

## Hypothèses de lecture

Les points suivants précisent la lecture des besoins. Ils ne constituent pas des résultats.

1. **Périmètre temporel.** La base contient des ventes datées du 2 janvier au 30 juin 2020. Le filtre sur le premier semestre 2020 est écrit explicitement dans les besoins 1 et 2, et le filtre sur le premier trimestre 2020 dans le besoin 9.
2. **Type de bien.** Les besoins 1, 2 et 3 visent les appartements : le filtre porte sur `property.property_type`. Les besoins 7 et 9 ne précisent pas de type de bien : toutes les ventes sont comptées.
3. **Unité de comptage.** Une ligne de `mart.transaction` correspond à une vente d'un bien.
4. **Besoin 3.** Le besoin ne précise ni période ni exclusion : toutes les ventes d'appartements de la base sont comptées, y compris celles dont le nombre de pièces est nul.
5. **Besoin 7.** Le taux d'évolution est calculé sur le premier trimestre : (ventes du deuxième trimestre moins ventes du premier trimestre) divisé par les ventes du premier trimestre, exprimé en pourcentage.
6. **Besoin 9.** Les arrondissements municipaux de Paris et de Marseille sont enregistrés comme des communes distinctes dans le référentiel géographique, conformément au choix de modélisation documenté dans le [schéma relationnel](schema/README.md).

## Résultats

### Besoin 1 : nombre total d'appartements vendus au premier semestre 2020

Requête : [`01_total_ventes_appartements.sql`](../sql/03_queries/01_total_ventes_appartements.sql) ; résultat : [`01_total_ventes_appartements.csv`](../results/01_total_ventes_appartements.csv)

| Nombre de ventes d'appartements |
|---|
| 31 362 |

La base compte 34 151 ventes au premier semestre 2020. Les appartements représentent 31 362 d'entre elles, les maisons 2 789.

### Besoin 2 : nombre de ventes d'appartements par région au premier semestre 2020

Requête : [`02_ventes_appartements_par_region.sql`](../sql/03_queries/02_ventes_appartements_par_region.sql) ; résultat : [`02_ventes_appartements_par_region.csv`](../results/02_ventes_appartements_par_region.csv)

| Région | Nombre de ventes d'appartements |
|---|---|
| Ile-de-France | 13 989 |
| Provence-Alpes-Côte d'Azur | 3 645 |
| Auvergne-Rhône-Alpes | 3 253 |
| Nouvelle-Aquitaine | 1 931 |
| Occitanie | 1 640 |
| Pays de la Loire | 1 357 |
| Hauts-de-France | 1 252 |
| Grand Est | 984 |
| Bretagne | 983 |
| Normandie | 861 |
| Centre-Val de Loire | 695 |
| Bourgogne-Franche-Comté | 376 |
| Corse | 222 |
| Martinique | 94 |
| La Réunion | 44 |
| Guyane | 34 |
| Guadeloupe | 2 |

La somme des ventes par région est égale au total du besoin 1. Le référentiel compte 19 régions ; 17 enregistrent au moins une vente d'appartement sur la période.

### Besoin 3 : proportion des ventes d'appartements selon le nombre de pièces

Requête : [`03_proportion_ventes_appartements_par_pieces.sql`](../sql/03_queries/03_proportion_ventes_appartements_par_pieces.sql) ; résultat : [`03_proportion_ventes_appartements_par_pieces.csv`](../results/03_proportion_ventes_appartements_par_pieces.csv)

| Nombre de pièces | Nombre de ventes d'appartements | Part des ventes (%) |
|---|---|---|
| 0 | 30 | 0,10 |
| 1 | 6 736 | 21,48 |
| 2 | 9 773 | 31,16 |
| 3 | 8 966 | 28,59 |
| 4 | 4 458 | 14,21 |
| 5 | 1 114 | 3,55 |
| 6 | 203 | 0,65 |
| 7 | 54 | 0,17 |
| 8 | 17 | 0,05 |
| 9 | 8 | 0,03 |
| 10 | 2 | 0,01 |
| 11 | 1 | 0,00 |

La somme des ventes est égale au total du besoin 1. Les ventes d'appartements de deux et trois pièces représentent ensemble 18 739 ventes, soit 59,75 % du total. La part des appartements de 11 pièces est affichée à 0,00 % : elle vaut 0,003 % avant arrondi à deux décimales. Les 30 ventes d'appartements sans pièce principale déclarée sont conservées dans le décompte.

### Besoin 7 : taux d'évolution du nombre de ventes entre le premier et le deuxième trimestre 2020

Requête : [`07_evolution_ventes_entre_trimestres.sql`](../sql/03_queries/07_evolution_ventes_entre_trimestres.sql) ; résultat : [`07_evolution_ventes_entre_trimestres.csv`](../results/07_evolution_ventes_entre_trimestres.csv)

| Ventes premier trimestre 2020 | Ventes deuxième trimestre 2020 | Taux d'évolution (%) |
|---|---|---|
| 16 769 | 17 382 | 3,66 |

Le nombre de ventes passe de 16 769 au premier trimestre à 17 382 au deuxième, soit 613 ventes supplémentaires. La somme des deux trimestres est égale aux 34 151 ventes de la base.

### Besoin 9 : communes ayant enregistré au moins 50 ventes au premier trimestre 2020

Requête : [`09_communes_50_ventes_premier_trimestre.sql`](../sql/03_queries/09_communes_50_ventes_premier_trimestre.sql) ; résultat : [`09_communes_50_ventes_premier_trimestre.csv`](../results/09_communes_50_ventes_premier_trimestre.csv)

| Commune | Département | Nombre de ventes |
|---|---|---|
| Paris 17e Arrondissement | Paris | 228 |
| Paris 15e Arrondissement | Paris | 215 |
| Paris 18e Arrondissement | Paris | 209 |
| Nice | Alpes-Maritimes | 173 |
| Paris 11e Arrondissement | Paris | 169 |
| Paris 16e Arrondissement | Paris | 165 |
| Bordeaux | Gironde | 157 |
| Paris 14e Arrondissement | Paris | 146 |
| Paris 20e Arrondissement | Paris | 127 |
| Nantes | Loire-Atlantique | 119 |
| Paris 12e Arrondissement | Paris | 110 |
| Paris 10e Arrondissement | Paris | 109 |
| Grenoble | Isère | 106 |
| Paris 9e Arrondissement | Paris | 106 |
| Boulogne-Billancourt | Hauts-de-Seine | 99 |
| Paris 13e Arrondissement | Paris | 94 |
| Paris 7e Arrondissement | Paris | 87 |
| Paris 6e Arrondissement | Paris | 86 |
| Asnières-sur-Seine | Hauts-de-Seine | 81 |
| Marseille 8e Arrondissement | Bouches-du-Rhône | 81 |
| Courbevoie | Hauts-de-Seine | 80 |
| Paris 3e Arrondissement | Paris | 79 |
| Paris 5e Arrondissement | Paris | 79 |
| Toulouse | Haute-Garonne | 78 |
| Antibes | Alpes-Maritimes | 77 |
| Marseille 4e Arrondissement | Bouches-du-Rhône | 72 |
| Marseille 1er Arrondissement | Bouches-du-Rhône | 71 |
| Rueil-Malmaison | Hauts-de-Seine | 68 |
| Vincennes | Val-de-Marne | 68 |
| Lille | Nord | 67 |
| Marseille 9e Arrondissement | Bouches-du-Rhône | 66 |
| Montreuil | Seine-Saint-Denis | 65 |
| Angers | Maine-et-Loire | 64 |
| Nîmes | Gard | 63 |
| La Ciotat | Bouches-du-Rhône | 62 |
| Paris 8e Arrondissement | Paris | 62 |
| Sète | Hérault | 62 |
| Paris 2e Arrondissement | Paris | 61 |
| Rennes | Ille-et-Vilaine | 61 |
| Levallois-Perret | Hauts-de-Seine | 59 |
| Paris 4e Arrondissement | Paris | 59 |
| Toulon | Var | 59 |
| Saint-Maur-des-Fossés | Val-de-Marne | 56 |
| Ajaccio | Corse-du-Sud | 54 |
| Versailles | Yvelines | 54 |
| Puteaux | Hauts-de-Seine | 53 |
| Issy-les-Moulineaux | Hauts-de-Seine | 50 |

48 communes atteignent le seuil de 50 ventes. Parmi elles, 19 sont des arrondissements de Paris et 4 des arrondissements de Marseille.

## Correspondance entre besoins et requêtes

| Besoin | Requête | État |
|---|---|---|
| 1. Nombre total d'appartements vendus au premier semestre 2020 | `01_total_ventes_appartements.sql` | Traité |
| 2. Nombre de ventes d'appartements par région au premier semestre 2020 | `02_ventes_appartements_par_region.sql` | Traité |
| 3. Proportion des ventes d'appartements selon le nombre de pièces | `03_proportion_ventes_appartements_par_pieces.sql` | Traité |
| 4. Les 10 départements où le prix au mètre carré est le plus élevé | | À traiter |
| 5. Prix moyen au mètre carré d'une maison en Île-de-France | | À traiter |
| 6. Les 10 appartements les plus chers, avec région et surface | | À traiter |
| 7. Taux d'évolution du nombre de ventes entre le premier et le deuxième trimestre 2020 | `07_evolution_ventes_entre_trimestres.sql` | Traité |
| 8. Classement des régions selon le prix au mètre carré des appartements de plus de 4 pièces | | À traiter |
| 9. Communes ayant enregistré au moins 50 ventes au premier trimestre 2020 | `09_communes_50_ventes_premier_trimestre.sql` | Traité |
| 10. Différence en pourcentage du prix au mètre carré entre un appartement de 2 et de 3 pièces | | À traiter |
| 11. Valeurs foncières moyennes des 3 communes les mieux classées dans les départements 6, 13, 33, 59 et 69 | | À traiter |
| 12. Les 20 communes ayant le plus de transactions pour 1 000 habitants, parmi les communes de plus de 10 000 habitants | | À traiter |
