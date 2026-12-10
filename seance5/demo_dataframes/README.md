# Cours et démo : PySpark DataFrames

Le notebook `demo_dataframes.ipynb` sert de cours et de démo. Chaque notion commence par sa définition, puis
une cellule la montre sur les trajets des taxis jaunes de New York de janvier 2024, publiés par la Taxi and
Limousine Commission (TLC). Le support écrit de la séance est `slides/seance5.pdf`.

Chaque cellule fait une seule chose. Une cellule qui commence par `%%client` contient des commandes bash,
exécutées dans le conteneur client du cluster, où est installé `hdfs`. Les autres tournent sur votre machine
et envoient leurs DataFrames au serveur Spark Connect du cluster (port 15002).

**Critère de réussite** : le nombre de trajets gardés après nettoyage et les indicateurs par heure, calculés
par Spark sur le cluster, sont identiques au calcul de pandas sur le même fichier. La dernière cellule le
vérifie et s'arrête en erreur sinon.

## Données

- [TLC Trip Record Data](https://www.nyc.gov/site/tlc/about/tlc-trip-record-data.page) :
  `yellow_tripdata_2024-01.parquet`, 49 961 641 octets, 2 964 624 trajets, 19 colonnes.
- Table des zones de taxi : `taxi_zone_lookup.csv`, 12 331 octets, 265 zones.

Le notebook télécharge les deux fichiers dans `data/` s'ils sont absents. Le sens des colonnes est dans le
[dictionnaire des données](https://www.nyc.gov/assets/tlc/downloads/pdf/data_dictionary_trip_records_yellow.pdf)
(version du 18 mars 2025) : `trip_distance` est en miles ; `payment_type` vaut 0 pour Flex Fare, 1 pour une
carte, 2 pour des espèces ; `tip_amount` ne contient que les pourboires payés par carte.

## Installation

Le cluster doit tourner (voir le README à la racine du module) :

```bash
cd <racine du module>
docker compose up -d
uv sync --group tp          # noyau .venv : pyspark-client 4.1.3, pandas, pyarrow
```

Ouvrez le notebook depuis son dossier, `seance5/demo_dataframes`, avec le noyau `.venv` du module.

## Exécution

En cours, cellule par cellule. Pour tout exécuter d'un coup (environ une minute), « Exécuter tout » dans
Jupyter ou VS Code, ou, depuis ce dossier :

```bash
uv run --group tp --with nbconvert==7.16.6 jupyter nbconvert --to notebook --execute --inplace demo_dataframes.ipynb
```

| Partie du notebook | Ce qu'elle fait |
|---|---|
| Préparation | définit `%%client` ; télécharge les deux fichiers ; les dépose dans un dossier `/demo5` vide de HDFS |
| 1. La session | se connecte au serveur Spark Connect |
| 2. Le DataFrame et son schéma | lit le Parquet et son schéma ; lit le CSV des zones avec un schéma déclaré, juste puis faux |
| 3. Les colonnes | `select`, `alias`, `withColumn`, `cast`, `try_cast`, `when` |
| 4. Filtrer et nettoyer | `filter`, valeurs manquantes, doublons, compte des anomalies, nettoyage |
| 5. Les fonctions intégrées | jour, heure et durée d'un trajet ; fonctions sur du texte |
| 6. Les agrégations | indicateurs sur tout le fichier, par heure, par jour, par type de paiement |
| Le critère de réussite | pandas lit le même fichier, applique les mêmes règles et compare |

Trois cellules « À vous » posent une question au groupe ; la cellule qui suit donne la réponse.

## Résultat de référence

Exécution du 06/12/2026 (Spark 4.1.3, Mac Apple Silicon à 10 cœurs, Docker 29.10.1) :

```
2. schéma : 19 colonnes, 2964624 trajets ; schéma faux : 265 zones sans Borough sur 265
4. plus de 100 miles : 59 ; 1 à 5 miles, carte ou espèces : 1658980
4. passenger_count manquant : 140162, tous de payment_type 0 ; doublon : 0
4. valeurs extrêmes : distance de 0.0 à 312722.3, montant de -900.0 à 5000.0,
   départs du 2002-12-31 22:59:39 au 2024-02-01 00:01:15
4. anomalies : distance_nulle 60371, distance_aberrante 59, montant_nul_ou_negatif 35920,
   hors_janvier 18, duree_nulle 870
4. nettoyage : 2871836 trajets gardés, 92788 retirés
6. tout le fichier : distance moyenne 3.29, montant moyen 27.32, durée moyenne 15.8
6. par heure : 18 h 206501 trajets, 4 h 15312 trajets
6. jours les plus chargés : 2024-01-27 107317, 2024-01-25 107112, 2024-01-18 107082
6. par paiement : carte 2298338, espèces 422826, autre 150672
critère : atteint
```

## Où regarder dans l'interface

Spark UI du serveur Spark Connect, http://localhost:4040, onglet **Jobs** : chaque action du notebook
(`count`, `show`, `summary`) y ajoute un ou plusieurs jobs. Les descriptions des jobs affichent l'identifiant
de session et le nom d'utilisateur : masquez la colonne Description avant de projeter.

## Dépannage

- **`Bind for 0.0.0.0:8080 failed: port is already allocated`** au démarrage du cluster (rencontré pendant la
  préparation) : un autre programme utilise le port 8080 ou 8088 de la machine. Arrêtez-le, ou changez le
  port côté machine dans `docker-compose.yml`, par exemple `"127.0.0.1:18080:8080"`. Le notebook n'utilise
  que les ports 15002 et 4040.
- **`[CAST_INVALID_INPUT] The value 'abc' of the type "STRING" cannot be cast to "INT"`** (rencontré pendant
  la préparation) : avec Spark 4, `cast` s'arrête en erreur sur une valeur qu'il ne peut pas convertir.
  Utilisez `try_cast`, qui met `NULL` à la place.
- **`[CANNOT_CONVERT_COLUMN_INTO_BOOL] Cannot convert column into bool`** (rencontré pendant la
  préparation) : il manque des parenthèses autour des conditions combinées par `&` ou `|`.
- **Une ligne `FD from fork parent still in poll list` sous une cellule `%%client`** : message de la
  bibliothèque gRPC du client Spark Connect quand le notebook lance `docker`. La première cellule le fait
  taire avec `os.environ["GRPC_ENABLE_FORK_SUPPORT"] = "false"` ; redémarrez le noyau si la session Spark a
  été ouverte avant.
- **La première action prend plusieurs secondes** : aucun executor n'était lancé, le premier job attend le
  sien.
