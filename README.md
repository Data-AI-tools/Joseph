# Maria

Décrivez ce que votre expérience vous a appris, vérifiez-le sur vos cas, appliquez-le à tous les autres.

Maria importe vos données, combine des indicateurs pondérés, classe les profils, explique chaque score et ajuste les poids sur les cas que vous connaissez. Tout se passe sur votre machine. Elle est écrite en [Hesychia](https://github.com/The-Hesychia-language/Hesychia).

**État :** le moteur fonctionne en ligne de commande. L'interface (une page web locale) et le modèle local ne sont pas encore faits.

## Construire

```sh
hsy build --release      # donne target/release/maria
```

## Essayer

```sh
maria importer donnees.sql --nom promo          # un dossier de CSV, un .csv ou un .sql
maria ajouter exemples/qualite-correction.json  # montre la chaîne, puis demande votre accord
maria ajouter exemples/correction-arrangee.json
maria classer "Correction arrangée"
maria pourquoi "Correction arrangée" etu0236
maria hesiter "Correction arrangée"             # dix profils sur lesquels donner votre avis
maria avis "Correction arrangée" etu0236 oui    # oui, non ou ne-sais-pas
maria calibrer "Correction arrangée"
maria signes "Correction arrangée"              # d'autres signes qui séparent vos cas
```

`maria --help` liste toutes les commandes. Les deux exemples attendent les tables `users` et `evaluations`.

Les données sont copiées dans `~/.maria` (ou dans `MARIA_HOME`) : un dossier de CSV par jeu, les chaînes dans `chaines.json`, vos avis dans `cas.json`.

## Comment le score est calculé

1. Chaque signe donne un nombre par profil : une moyenne, une durée, une part, une réciprocité...
2. La moyenne de référence est winsorisée : les 5 % de profils les plus extrêmes de chaque côté sont ramenés à une borne.
3. L'écart à cette moyenne est compté en écarts types, pour additionner des signes d'unités différentes, et plafonné à 3 par maillon.
4. Le score est la moyenne pondérée de ces écarts. Faible, normal et fort valent 1, 2 et 4.

Les pourcentages affichés sont les écarts à la moyenne ; ils expliquent le score mais ne le calculent pas. Un signe demande trois lignes par profil, sinon il ne compte pas. Une durée négative est laissée de côté, et Maria le signale.

## Comment le calibrage est vérifié

Il faut au moins trois oui et trois non. Maria met de côté un oui et un non, ajuste les poids sur les autres cas, puis regarde si le oui passe devant le non. Elle recommence sur toutes les paires, 200 au plus. Elle ne propose de nouveaux poids que s'ils font mieux que les vôtres sur ces cas mis de côté.

## Écrire une chaîne

Voir `exemples/`. Un maillon contient un signe (`sign`) ou le nom d'une autre chaîne (`chain`).

| Champ d'un signe | Sens |
| --- | --- |
| `table`, `link` | La table mesurée, et sa colonne qui nomme le profil |
| `measure` | `count`, `sum`, `mean`, `median`, `min`, `max`, `share`, `distinct`, `concentration`, `reciprocity` |
| `column` | La colonne mesurée |
| `until` | Avec deux dates : mesure les minutes de `column` à `until` |
| `within` | Compare chaque ligne à la moyenne des lignes de même valeur, par exemple le même projet |
| `keep` | Conditions sur les lignes à garder |
| `matching` | Pour `share` : la condition comptée |
| `minimum` | Nombre de lignes exigé par profil, 3 par défaut |

Une condition a un champ `column`, un `test` (`equal`, `different`, `above`, `below`, `empty`, `filled`) et une `value`.

## Vérifier

```sh
hsy test                    # les tests du moteur
tests/memoire.sh valgrind   # 45 commandes, erreurs comprises, sans aucune fuite
tests/memoire.sh asan       # la même séance avec AddressSanitizer et UBSan
```

Ajoutez un fichier `.sql` à `tests/memoire.sh` pour rejouer les exemples sur de vraies tailles.
