# Requêtes d'analyse : résultats des besoins métier

Ce document présente les résultats des douze besoins d'analyse du [`BRIEF.md`](../BRIEF.md) : volumes de ventes, répartitions, prix au mètre carré, évolution entre trimestres, valeurs foncières par commune et transactions rapportées à la population.

Tous les résultats sont obtenus par des requêtes SQL exécutées sur les tables métiers du schéma `mart` de la base PostgreSQL.

## Organisation des livrables

| Emplacement | Contenu |
|---|---|
| `sql/queries/` | Une requête SQL par besoin, numérotée par le rang du besoin dans le brief |
| `results/` | Résultat de chaque requête au format CSV, sous le même nom que le fichier SQL |
| Ce document | Hypothèses de lecture, résultats et commentaires factuels |

Les requêtes et leurs résultats se régénèrent avec `make db-queries`, après `make db-schema`, `make db-load` et `make db-transform`.

## Hypothèses de lecture

Les points suivants précisent la lecture des besoins. Ils ne constituent pas des résultats.

1. **Périmètre temporel.** La base contient des ventes datées du 2 janvier au 30 juin 2020. Le filtre sur le premier semestre 2020 est écrit explicitement dans les besoins 1 et 2, et le filtre sur le premier trimestre 2020 dans le besoin 9. Les besoins 3 à 6, 8 et 10 à 12 ne précisent pas de période : toutes les ventes de la base sont concernées.
2. **Type de bien.** Les besoins 1, 2, 3, 6, 8 et 10 visent les appartements et le besoin 5 les maisons : le filtre porte sur `property.property_type`. Les besoins 4, 7, 9, 11 et 12 ne précisent pas de type de bien : toutes les ventes sont comptées.
3. **Unité de comptage.** Une ligne de `mart.transaction` correspond à une vente d'un bien.
4. **Besoin 3.** Le besoin ne précise ni période ni exclusion : toutes les ventes d'appartements de la base sont comptées, y compris celles dont le nombre de pièces est nul.
5. **Besoin 7.** Le taux d'évolution est calculé sur le premier trimestre : (ventes du deuxième trimestre moins ventes du premier trimestre) divisé par les ventes du premier trimestre, exprimé en pourcentage.
6. **Besoin 9.** Les arrondissements municipaux de Paris et de Marseille sont enregistrés comme des communes distinctes dans le référentiel géographique, conformément au choix de modélisation documenté dans le [schéma relationnel](schema/README.md).
7. **Prix au mètre carré.** Le prix au mètre carré d'une vente est sa valeur foncière divisée par la surface bâtie du bien. Le prix au mètre carré d'un département, d'une région ou d'une catégorie d'appartements est la moyenne des prix au mètre carré de ses ventes, arrondie à deux décimales : chaque vente pèse autant, quelle que soit sa surface.
8. **Valeurs non exploitables.** Les ventes sans valeur foncière, ou dont la surface bâtie est absente ou nulle, sont rejetées au chargement (règle documentée dans [database.md](database.md)). La base n'en contient aucune et aucune exclusion supplémentaire n'est appliquée. Les surfaces bâties vont de 1 à 379 mètres carrés : les ventes de très petite surface sont conservées, et leur prix au mètre carré est élevé, jusqu'à 900 000 euros pour une vente de 10 mètres carrés.
9. **Besoin 6.** Le classement porte sur la valeur foncière de la vente. La surface affichée est la surface bâtie du bien.
10. **Besoin 8.** Les appartements de plus de 4 pièces sont ceux de 5 pièces et plus.
11. **Besoin 10.** La différence en pourcentage est calculée sur le prix au mètre carré des appartements de 2 pièces : prix des 3 pièces moins prix des 2 pièces, divisé par le prix des 2 pièces, exprimé en pourcentage.
12. **Besoin 11.** Les départements sont sélectionnés par leur code (`06`, `13`, `33`, `59`, `69`). Les communes de ces cinq départements sont classées ensemble sur la moyenne de leurs valeurs foncières : les trois communes retenues sont celles qui ont les moyennes les plus élevées de l'ensemble.
13. **Besoin 12.** La population retenue est `municipality_population.total_population`, population totale du recensement, pour l'année de référence `2020`. « Plus de 10 000 habitants » s'entend au sens strict. Le ratio est le nombre de transactions multiplié par 1 000 et divisé par la population totale, arrondi à deux décimales ; le classement porte sur le ratio avant arrondi. Aucune commune ayant des transactions n'est dépourvue de population recensée.

## Résultats

### Besoin 1 : nombre total d'appartements vendus au premier semestre 2020

Requête : [`01_total_ventes_appartements.sql`](../sql/queries/01_total_ventes_appartements.sql) ; résultat : [`01_total_ventes_appartements.csv`](../results/01_total_ventes_appartements.csv)

| Nombre de ventes d'appartements |
|---|
| 31 362 |

La base compte 34 151 ventes au premier semestre 2020. Les appartements représentent 31 362 d'entre elles, les maisons 2 789.

### Besoin 2 : nombre de ventes d'appartements par région au premier semestre 2020

Requête : [`02_ventes_appartements_par_region.sql`](../sql/queries/02_ventes_appartements_par_region.sql) ; résultat : [`02_ventes_appartements_par_region.csv`](../results/02_ventes_appartements_par_region.csv)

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

Requête : [`03_proportion_ventes_appartements_par_pieces.sql`](../sql/queries/03_proportion_ventes_appartements_par_pieces.sql) ; résultat : [`03_proportion_ventes_appartements_par_pieces.csv`](../results/03_proportion_ventes_appartements_par_pieces.csv)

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

### Besoin 4 : les 10 départements où le prix au mètre carré est le plus élevé

Requête : [`04_departements_prix_m2_plus_eleves.sql`](../sql/queries/04_departements_prix_m2_plus_eleves.sql) ; résultat : [`04_departements_prix_m2_plus_eleves.csv`](../results/04_departements_prix_m2_plus_eleves.csv)

| Département | Nombre de ventes | Prix moyen au mètre carré (euros) |
|---|---|---|
| Paris | 4 840 | 12 129,39 |
| Hauts-de-Seine | 1 813 | 7 415,28 |
| Val-de-Marne | 1 926 | 5 398,78 |
| Alpes-Maritimes | 1 343 | 4 685,25 |
| Seine-Saint-Denis | 1 074 | 4 371,14 |
| Haute-Savoie | 364 | 4 149,56 |
| Yvelines | 1 586 | 4 126,19 |
| Rhône | 1 412 | 4 063,83 |
| Corse-du-Sud | 245 | 3 921,65 |
| Gironde | 1 239 | 3 838,74 |

La base compte des ventes dans 96 départements. Les prix moyens affichés vont de 12 129,39 euros à Paris à 3 838,74 euros en Gironde ; le département suivant, le Var, atteint 3 796,15 euros. Les moyennes portent sur des volumes de ventes très différents, de 245 (Corse-du-Sud) à 4 840 (Paris).

### Besoin 5 : prix moyen au mètre carré d'une maison en Île-de-France

Requête : [`05_prix_m2_moyen_maison_ile_de_france.sql`](../sql/queries/05_prix_m2_moyen_maison_ile_de_france.sql) ; résultat : [`05_prix_m2_moyen_maison_ile_de_france.csv`](../results/05_prix_m2_moyen_maison_ile_de_france.csv)

| Région | Nombre de ventes de maisons | Prix moyen au mètre carré (euros) |
|---|---|---|
| Ile-de-France | 1 059 | 3 997,71 |

La base compte 2 789 ventes de maisons ; 1 059 d'entre elles sont situées en Île-de-France.

### Besoin 6 : les 10 appartements les plus chers, avec leur région et leur surface

Requête : [`06_dix_appartements_plus_chers.sql`](../sql/queries/06_dix_appartements_plus_chers.sql) ; résultat : [`06_dix_appartements_plus_chers.csv`](../results/06_dix_appartements_plus_chers.csv)

| Valeur foncière (euros) | Région | Surface bâtie (mètres carrés) |
|---|---|---|
| 9 000 000 | Ile-de-France | 10 |
| 8 600 000 | Ile-de-France | 62 |
| 8 577 713 | Ile-de-France | 289 |
| 7 620 000 | Ile-de-France | 42 |
| 7 600 000 | Ile-de-France | 200 |
| 7 535 000 | Ile-de-France | 143 |
| 7 420 000 | Ile-de-France | 357 |
| 7 200 000 | Ile-de-France | 241 |
| 7 050 000 | Ile-de-France | 310 |
| 6 600 000 | Ile-de-France | 76 |

Les dix ventes les plus chères vont de 9 000 000 à 6 600 000 euros et se situent toutes en Île-de-France, dont neuf à Paris. La onzième vente, à 6 500 000 euros, est hors classement. La vente la plus chère porte sur une surface bâtie de 10 mètres carrés.

### Besoin 7 : taux d'évolution du nombre de ventes entre le premier et le deuxième trimestre 2020

Requête : [`07_evolution_ventes_entre_trimestres.sql`](../sql/queries/07_evolution_ventes_entre_trimestres.sql) ; résultat : [`07_evolution_ventes_entre_trimestres.csv`](../results/07_evolution_ventes_entre_trimestres.csv)

| Ventes premier trimestre 2020 | Ventes deuxième trimestre 2020 | Taux d'évolution (%) |
|---|---|---|
| 16 769 | 17 382 | 3,66 |

Le nombre de ventes passe de 16 769 au premier trimestre à 17 382 au deuxième, soit 613 ventes supplémentaires. La somme des deux trimestres est égale aux 34 151 ventes de la base.

### Besoin 8 : classement des régions selon le prix au mètre carré des appartements de plus de 4 pièces

Requête : [`08_regions_prix_m2_appartements_plus_de_4_pieces.sql`](../sql/queries/08_regions_prix_m2_appartements_plus_de_4_pieces.sql) ; résultat : [`08_regions_prix_m2_appartements_plus_de_4_pieces.csv`](../results/08_regions_prix_m2_appartements_plus_de_4_pieces.csv)

| Région | Nombre de ventes | Prix moyen au mètre carré (euros) |
|---|---|---|
| Ile-de-France | 684 | 8 015,09 |
| La Réunion | 2 | 3 659,83 |
| Corse | 5 | 3 046,47 |
| Provence-Alpes-Côte d'Azur | 117 | 3 005,24 |
| Auvergne-Rhône-Alpes | 185 | 2 768,87 |
| Nouvelle-Aquitaine | 68 | 2 510,18 |
| Bretagne | 37 | 2 271,86 |
| Hauts-de-France | 40 | 2 203,61 |
| Pays de la Loire | 54 | 2 186,72 |
| Occitanie | 47 | 2 096,42 |
| Normandie | 26 | 1 994,25 |
| Centre-Val de Loire | 31 | 1 428,51 |
| Grand Est | 76 | 1 313,26 |
| Bourgogne-Franche-Comté | 26 | 1 068,93 |
| Martinique | 1 | 564,22 |

Les appartements de plus de 4 pièces représentent 1 399 ventes, réparties dans 15 régions. L'Ile-de-France est en tête avec 684 ventes. La Réunion et la Corse occupent les deuxième et troisième rangs avec 2 et 5 ventes, et la Martinique ferme le classement avec une seule vente.

### Besoin 9 : communes ayant enregistré au moins 50 ventes au premier trimestre 2020

Requête : [`09_communes_50_ventes_premier_trimestre.sql`](../sql/queries/09_communes_50_ventes_premier_trimestre.sql) ; résultat : [`09_communes_50_ventes_premier_trimestre.csv`](../results/09_communes_50_ventes_premier_trimestre.csv)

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

### Besoin 10 : différence en pourcentage du prix au mètre carré entre un appartement de 2 pièces et un appartement de 3 pièces

Requête : [`10_difference_prix_m2_appartements_2_et_3_pieces.sql`](../sql/queries/10_difference_prix_m2_appartements_2_et_3_pieces.sql) ; résultat : [`10_difference_prix_m2_appartements_2_et_3_pieces.csv`](../results/10_difference_prix_m2_appartements_2_et_3_pieces.csv)

| Prix moyen au mètre carré des 2 pièces (euros) | Prix moyen au mètre carré des 3 pièces (euros) | Différence (euros par mètre carré) | Différence (%) |
|---|---|---|---|
| 4 932,85 | 4 285,37 | -647,47 | -13,13 |

Les prix moyens portent sur 9 773 ventes d'appartements de 2 pièces et 8 966 ventes d'appartements de 3 pièces, soit les mêmes comptages que le besoin 3. Le prix moyen au mètre carré des appartements de 3 pièces est inférieur de 647,47 euros, soit 13,13 %, à celui des appartements de 2 pièces.

### Besoin 11 : valeurs foncières moyennes des 3 communes les mieux classées dans les départements 6, 13, 33, 59 et 69

Requête : [`11_valeurs_foncieres_moyennes_top_3_communes.sql`](../sql/queries/11_valeurs_foncieres_moyennes_top_3_communes.sql) ; résultat : [`11_valeurs_foncieres_moyennes_top_3_communes.csv`](../results/11_valeurs_foncieres_moyennes_top_3_communes.csv)

| Commune | Département | Nombre de ventes | Valeur foncière moyenne (euros) |
|---|---|---|---|
| Saint-Jean-Cap-Ferrat | Alpes-Maritimes | 4 | 968 750,00 |
| Eze | Alpes-Maritimes | 2 | 655 000,00 |
| Lège-Cap-Ferret | Gironde | 22 | 549 500,64 |

Les cinq départements comptent 425 communes ayant au moins une vente. Les trois communes retenues se répartissent dans deux départements. Les deux moyennes les plus élevées portent sur 4 et 2 ventes. La quatrième commune, Ville-sur-Jarnioux dans le Rhône, affiche une moyenne de 485 300,00 euros.

### Besoin 12 : les 20 communes ayant le plus de transactions pour 1 000 habitants, parmi les communes de plus de 10 000 habitants

Requête : [`12_transactions_pour_1000_habitants.sql`](../sql/queries/12_transactions_pour_1000_habitants.sql) ; résultat : [`12_transactions_pour_1000_habitants.csv`](../results/12_transactions_pour_1000_habitants.csv)

| Commune | Département | Population totale | Nombre de transactions | Transactions pour 1 000 habitants |
|---|---|---|---|---|
| Paris 2e Arrondissement | Paris | 21 735 | 127 | 5,84 |
| Paris 1er Arrondissement | Paris | 16 055 | 78 | 4,86 |
| Paris 3e Arrondissement | Paris | 34 306 | 161 | 4,69 |
| Arcachon | Gironde | 11 898 | 55 | 4,62 |
| La Baule-Escoublac | Loire-Atlantique | 16 797 | 77 | 4,58 |
| Paris 4e Arrondissement | Paris | 29 390 | 119 | 4,05 |
| Roquebrune-Cap-Martin | Alpes-Maritimes | 13 041 | 52 | 3,99 |
| Paris 8e Arrondissement | Paris | 36 250 | 139 | 3,83 |
| Sanary-sur-Mer | Var | 17 160 | 60 | 3,50 |
| Paris 9e Arrondissement | Paris | 60 563 | 208 | 3,43 |
| La Londe-les-Maures | Var | 10 776 | 37 | 3,43 |
| Paris 6e Arrondissement | Paris | 41 171 | 139 | 3,38 |
| Saint-Cyr-sur-Mer | Var | 11 725 | 37 | 3,16 |
| Chantilly | Oise | 11 178 | 35 | 3,13 |
| Pornichet | Loire-Atlantique | 11 440 | 35 | 3,06 |
| Saint-Mandé | Val-de-Marne | 22 576 | 69 | 3,06 |
| Paris 10e Arrondissement | Paris | 86 863 | 264 | 3,04 |
| Menton | Alpes-Maritimes | 30 981 | 91 | 2,94 |
| Saint-Hilaire-de-Riez | Vendée | 11 501 | 33 | 2,87 |
| Vincennes | Val-de-Marne | 50 230 | 141 | 2,81 |

889 communes de plus de 10 000 habitants ont enregistré au moins une transaction. Les ratios affichés vont de 5,84 à 2,81 transactions pour 1 000 habitants ; la commune suivante, Paris 17e Arrondissement, atteint 2,80. Huit arrondissements de Paris figurent dans les vingt premières communes. Deux paires de communes affichent le même ratio après arrondi, 3,43 et 3,06 : leur ordre de classement suit le ratio avant arrondi.

## Correspondance entre besoins et requêtes

| Besoin | Requête | État |
|---|---|---|
| 1. Nombre total d'appartements vendus au premier semestre 2020 | `01_total_ventes_appartements.sql` | Traité |
| 2. Nombre de ventes d'appartements par région au premier semestre 2020 | `02_ventes_appartements_par_region.sql` | Traité |
| 3. Proportion des ventes d'appartements selon le nombre de pièces | `03_proportion_ventes_appartements_par_pieces.sql` | Traité |
| 4. Les 10 départements où le prix au mètre carré est le plus élevé | `04_departements_prix_m2_plus_eleves.sql` | Traité |
| 5. Prix moyen au mètre carré d'une maison en Île-de-France | `05_prix_m2_moyen_maison_ile_de_france.sql` | Traité |
| 6. Les 10 appartements les plus chers, avec région et surface | `06_dix_appartements_plus_chers.sql` | Traité |
| 7. Taux d'évolution du nombre de ventes entre le premier et le deuxième trimestre 2020 | `07_evolution_ventes_entre_trimestres.sql` | Traité |
| 8. Classement des régions selon le prix au mètre carré des appartements de plus de 4 pièces | `08_regions_prix_m2_appartements_plus_de_4_pieces.sql` | Traité |
| 9. Communes ayant enregistré au moins 50 ventes au premier trimestre 2020 | `09_communes_50_ventes_premier_trimestre.sql` | Traité |
| 10. Différence en pourcentage du prix au mètre carré entre un appartement de 2 et de 3 pièces | `10_difference_prix_m2_appartements_2_et_3_pieces.sql` | Traité |
| 11. Valeurs foncières moyennes des 3 communes les mieux classées dans les départements 6, 13, 33, 59 et 69 | `11_valeurs_foncieres_moyennes_top_3_communes.sql` | Traité |
| 12. Les 20 communes ayant le plus de transactions pour 1 000 habitants, parmi les communes de plus de 10 000 habitants | `12_transactions_pour_1000_habitants.sql` | Traité |
