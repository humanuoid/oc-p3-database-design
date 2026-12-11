# Présentation DATAImmo

Deck reveal.js du projet 3, construit sur le modèle de la présentation fournie pour le projet ([`Resources/Métier/Présentation - Template.pptx`](../Resources/Métier/Présentation%20-%20Template.pptx)) : même nombre de slides (11), même ordre de contenu, et reprise de sa charte graphique (Arial, titres bleu marine, accents corail, photos et logo Laplace Immo).

## Structure

```
presentation/
  index.html            le deck : 11 slides, notes de présentateur incluses
  Makefile              raccourcis : make start / make build / make pdf
  package.json          dépendance npm (reveal.js) et scripts
  package-lock.json     versions verrouillées
  scripts/
    sync-vendor.mjs     copie reveal.js depuis node_modules vers assets/vendor/
    serve.mjs           serveur statique avec live reload
    build.mjs           compile le livrable HTML autonome
    pdf.mjs             export PDF et rendus d'inspection
  assets/
    css/template.css    charte reprise du template et composants réutilisables
    css/slides.css      mise en page propre à chaque slide
    js/main.js          initialisation de reveal.js
    js/livereload.js    client du live reload, injecté uniquement en local
    img/                visuels issus du template (voir CREDITS.md)
    vendor/reveal/      reveal.css, reveal.js et notes.js, générés depuis npm
  dist/                 fichiers générés (ignoré par Git)
```

Sont ignorés par Git et régénérés par `npm install` (hook `postinstall`, ainsi que les hooks `prestart` et `prebuild`) : `node_modules/`, `assets/vendor/` et `dist/`.

## Commandes

| Commande | Effet |
| --- | --- |
| `make start` | installe les dépendances si besoin, puis sert le deck sur http://localhost:8080 avec live reload |
| `make build` | produit `dist/index.html`, un fichier HTML unique et autonome |
| `make pdf` | produit `dist/presentation.pdf`, pages de 1280 x 720 px (16:9) |
| `make shots` | produit `dist/shots/slide-N.png`, un rendu de contrôle par slide |
| `make clean` | supprime `dist/` |

Les mêmes cibles sont disponibles à la racine du dépôt : `make start`, `make build` et `make pdf` appellent celles de ce dossier.

`make pdf` utilise Google Chrome. Son emplacement par défaut est celui d'une installation standard sur macOS ; il se remplace avec la variable d'environnement `CHROME`.

## Contenu des slides

| N° | Slide | Contenu |
| --- | --- | --- |
| 1 | Couverture | Titre du projet, DATAImmo, auteur |
| 2 | Contexte du projet | Objectif de Laplace Immo, périmètre du premier semestre 2020 |
| 3 | Sauvegarde et conformité RGPD | Reconstitution de la base, minimisation des données |
| 4 | Données initiales | Les trois fichiers source et leurs volumes |
| 5 | Dictionnaire des données | Les informations conservées et l'analyse à laquelle chacune sert |
| 6 | Schéma relationnel normalisé | Territoires, biens et ventes, avec les volumes chargés |
| 7 | Base de données chargée | Ventes disponibles et contenu de la base |
| 8 | Preuves du chargement | Contrôles réalisés et résultat de chacun |
| 9 | Requêtes SQL et résultats | Le résultat principal des douze besoins métier |
| 10 | Requête détaillée | Besoin 7 : évolution des ventes entre les deux trimestres |
| 11 | Conclusion | Chiffres à retenir |

Les notes de présentateur de chaque slide (`<aside class="notes">`) sont masquées à l'écran et absentes du PDF. Elles s'affichent dans la vue présentateur de reveal.js, ouverte avec la touche `S`.

## Sources des chiffres

Les volumes et les résultats affichés proviennent de [`docs/queries.md`](../docs/queries.md), de [`docs/database.md`](../docs/database.md) et des fichiers CSV de [`results/`](../results/). Les prix au mètre carré sont arrondis à l'euro.
