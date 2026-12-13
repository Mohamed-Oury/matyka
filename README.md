# MATYKA Épices — Conception & Prototypage de Produits d'Épices

Application mobile Android **Flutter** (100 % locale SQLite + synchronisation manuelle) + Backend **Spring Boot (Java 21)** + **PostgreSQL 16**, entièrement dockerisée.

## Fonctionnement (100 % Local + Sync Manuelle)

1. **Authentification locale par numéro + mot de passe** : aucun appel serveur requis au démarrage — crée ton compte directement sur l'appareil (ou connecte-toi) et travaille entièrement hors-ligne dans la base locale SQLite (`sqflite`).
2. **Ingrédients** : enregistrement du catalogue d'épices et matières premières.
3. **Produits (Recettes)** : création de combinaisons d'ingrédients avec dosages, pourcentages et coût estimé.
4. **Prototypes** : regroupement de plusieurs produits (avec option *test à l'aveugle*).
5. **Transmission & Avis testeurs** : création des testeurs par numéro, génération des codes `MTY-XXXXXX`, recueil des avis sensoriels multi-critères et synthèse analytique locale.
6. **Itérations `v2` & « Produits OK »** : création de versions `v2` à partir des avis et validation directe vers le catalogue **Produits OK**.
7. **Page Configuration & Synchronisation** : c'est **uniquement lorsque tu cliques sur « Synchroniser maintenant »** que l'application crée/connecte ton compte sur le serveur Spring Boot (`/api/v1/auth/sync-account`), transfère toutes les données locales vers PostgreSQL et consolide la base locale.

## APK Android Installable

- **Fichier APK généré** : `dist/matyka-epices-release.apk`
- **Installation USB** : `adb install -r dist/matyka-epices-release.apk`
- **Rebuild local** :
  ```bash
  cd mobile
  flutter build apk --release
  ```

## Stack Backend & PostgreSQL (Docker)

```bash
docker compose up -d --build
```

- **Téléchargement APK via Wi-Fi** : http://localhost:8081
- **API Backend** : http://localhost:8080/api/v1
- **Swagger UI** : http://localhost:8080/swagger-ui.html
- **pgAdmin** *(optionnel)* : `docker compose --profile tools up -d` -> http://localhost:5050
