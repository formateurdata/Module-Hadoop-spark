# Cours et démo : Spark SQL

Le notebook `demo_spark_sql.ipynb` sert de cours et de démo. Chaque notion commence par sa définition, puis
une cellule la montre sur les trajets des taxis jaunes de New York de janvier 2024, publiés par la Taxi and
Limousine Commission (TLC). Le support écrit de la séance est `slides/seance6.pdf`.

Chaque cellule fait une seule chose. Une cellule qui commence par `%%client` contient des commandes bash,
exécutées dans le conteneur client du cluster, où est installé `hdfs`. Les autres tournent sur votre machine
et envoient leurs requêtes au serveur Spark Connect du cluster (port 15002).

**Critère de réussite** : le nombre de départs par arrondissement et les trois premières zones de chaque
arrondissement, calculés par Spark SQL sur le cluster, sont identiques au calcul de pandas sur les mêmes
fichiers. La dernière cellule le vérifie et s'arrête en erreur sinon.

## Données

- [TLC Trip Record Data](https://www.nyc.gov/site/tlc/about/tlc-trip-record-data.page) :
  `yellow_tripdata_2024-01.parquet`, 49 961 641 octets, 2 964 624 trajets, dont 2 871 836 gardés après
  nettoyage.
- Table des zones de taxi : `taxi_zone_lookup.csv`, 12 331 octets, 265 zones.

Le notebook télécharge les deux fichiers dans `data/` s'ils sont absents.

## Installation

Le cluster doit tourner (voir le README à la racine du module) :

```bash
cd <racine du module>
docker compose up -d
uv sync --group tp          # noyau .venv : pyspark-client 4.1.3, pandas, pyarrow
```

Ouvrez le notebook depuis son dossier, `seance6/demo_spark_sql`, avec le noyau `.venv` du module.

## Exécution

En cours, cellule par cellule. Pour tout exécuter d'un coup (environ une minute), « Exécuter tout » dans
Jupyter ou VS Code, ou, depuis ce dossier :

```bash
uv run --group tp --with nbconvert==7.16.6 jupyter nbconvert --to notebook --execute --inplace demo_spark_sql.ipynb
```

| Partie du notebook | Ce qu'elle fait |
|---|---|
| Préparation | dépose les deux fichiers dans un dossier `/demo6` vide de HDFS ; ouvre la session ; nettoie les trajets |
| 1. Pourquoi Spark SQL | une question posée avec l'API DataFrame, puis les limites de cette écriture |
| 2. Les vues temporaires | crée les vues `trajets` et `zones` ; pose la même question en SQL |
| 3. Les groupements | `WHERE`, `CASE WHEN`, `GROUP BY`, `HAVING` |
| 4. Les jointures | `INNER`, `LEFT`, `LEFT ANTI` ; la jointure `INNER` refaite avec l'API DataFrame |
| 5. Les fenêtres | total par arrondissement, `RANK`, `WITH`, ex aequo, `LAG`, moyenne sur sept jours, cumul |
| Le critère de réussite | pandas lit les mêmes fichiers, applique les mêmes règles et compare |

Trois cellules « À vous » posent une question au groupe ; la cellule qui suit donne la réponse.

## Résultat de référence

Exécution du 16/12/2026 (Spark 4.1.3) :

```
préparation : 2871836 trajets gardés
1 et 2. plus de 10 miles : payment_type 1, 179926 trajets, montant moyen 88.07
3. heures de plus de 180000 trajets : 18 h 206501, 17 h 200421, 16 h 185005, 15 h 184038
3. jours de plus de 105000 trajets : 2024-01-27 107317, 2024-01-25 107112, 2024-01-18 107082, 2024-01-17 106600
4. départs : Manhattan 2575462, Queens 257861, Brooklyn 22329, Unknown 9627, Bronx 5760, N/A 700, EWR 49,
   Staten Island 48
4. arrivées : Manhattan 2586684, Queens 133473, Brooklyn 103114
4. zones sans départ : 7 (5, 84, 99, 103, 104, 110, 187)
5. trois premières zones de chaque arrondissement : 19 lignes, dont deux ex aequo à Staten Island (4 départs)
5. écart avec la veille : +20209 le 2024-01-04, -28600 le 2024-01-07
5. cumul au 2024-01-31 : 2871836
critère : atteint
```

## Où regarder dans l'interface

Spark UI du serveur Spark Connect, http://localhost:4040, onglet **SQL / DataFrame** : chaque requête
exécutée y a une ligne, avec sa durée et les jobs lancés. La colonne Description affiche l'identifiant de
session et le nom d'utilisateur : masquez-la avant de projeter.

## Dépannage

- **`[INVALID_WHERE_CONDITION] The WHERE condition "(count(1) > 180000)" contains invalid expressions`**
  (provoqué pendant la préparation) : une condition sur un agrégat va dans `HAVING`, pas dans `WHERE`.
- **`It is not allowed to use window functions inside WHERE clause`** (provoqué pendant la préparation) :
  calculez le rang dans `WITH`, puis filtrez-le dans la requête qui suit.
- **`[TABLE_OR_VIEW_NOT_FOUND] The table or view ... cannot be found`** (provoqué pendant la préparation) : le
  nom est mal écrit, ou la session est nouvelle. Les vues temporaires disparaissent avec la session :
  relancez la cellule `createOrReplaceTempView`.
- **`[MISSING_AGGREGATION] The non-aggregating expression ... is based on columns which are not participating
  in the GROUP BY clause`** (provoqué pendant la préparation) : ajoutez la colonne au `GROUP BY`, ou
  appliquez-lui une fonction d'agrégat.
- **La première cellule Spark ne répond pas, ou un port est déjà pris** : voir le dépannage du README à la
  racine du module.
