# 07 — Recette de la Phase 1

> Périmètre : socle de gestion (S1 → S5). Ce document décrit **ce qui doit être vérifié** avant de déclarer la Phase 1 terminée, et **comment** le vérifier.
> Statut : à exécuter. Aucune case n'est cochée tant que la preuve n'est pas archivée.

## 1. Environnements de recette

| Environnement | Rôle | Données |
|---|---|---|
| `ci` | Tests automatisés à chaque merge | Jeu de fixtures versionné |
| `staging` | Recette manuelle avant production | Copie anonymisée |
| `prod` | Galerie | Données réelles |

La recette s'exécute **d'abord en `ci`**, puis **en `staging`**, jamais directement en `prod`.

## 2. Référentiel du schéma

- Schéma de référence : `db/schema.sql`.
- Migrations : versionnées (Drizzle), générées à partir du schéma, jamais éditées à la main en production.
- État attendu à l'issue de la Phase 1 :

| Élément | Valeur de référence |
|---|---|
| Instructions SQL | 131 |
| Tables | 42 (38 `public` + 4 `pub`) |
| Types énumérés | 29 |
| Triggers | 21 |

> Ces compteurs sont ceux du schéma de référence validé le 26/11/2026. Toute migration qui les modifie doit mettre à jour ce tableau et le README.

## 3. Tests de migrations

| # | Test | Méthode | Critère de succès | Preuve |
|---|---|---|---|---|
| M-01 | Application sur base vierge | `migrate up` sur base vide | Schéma identique à `db/schema.sql` (diff structurel vide) | Log + dump comparé |
| M-02 | Application incrémentale | `migrate up` depuis l'état S(n-1) | Toutes les migrations passent, aucun conflit | Log |
| M-03 | Idempotence | Relancer `migrate up` | Aucune erreur, aucun changement | Log |
| M-04 | Retour arrière | `migrate down` sur environnement isolé | Retour à l'état précédent ou plan de repli documenté | Log + note |
| M-05 | Migration destructrice | Revue statique | Aucune suppression/changement de type en une étape | Revue de code |
| M-06 | Durée | Chronométrage sur copie de production | < fenêtre de maintenance convenue | Mesure |
| M-07 | Verrouillage | Migration en transaction | Aucune migration partielle | Log |
| M-08 | PostgreSQL natif | Exécution sur PostgreSQL 16 | `citext` disponible, 0 erreur | Log PGlite + PostgreSQL 16 |

**Point bloquant connu** : la validation actuelle repose sur **PGlite (PostgreSQL 18 WASM)** avec `citext` remplacé par `text`. **M-08 doit être exécuté avant S1.**

## 4. Tests de contraintes et d'invariants

Chaque test est un script SQL exécuté sur une base jetable. Un invariant est validé s'il **rejette** la violation attendue.

| # | Invariant | Violation testée | Résultat attendu |
|---|---|---|---|
| C-01 | Unicité du numéro d'inventaire | Deux œuvres avec `HG-2026-0001` | Rejet |
| C-02 | Format du numéro d'inventaire | `inventory_number = '2026-1'` | Rejet |
| C-03 | Format facture / avoir | `number = '2026-1'` | Rejet |
| C-04 | Slug unique | Deux artistes avec le même slug | Rejet |
| C-05 | Dates d'exposition cohérentes | `ends_on < starts_on` | Rejet |
| C-06 | Montants positifs | `price_xof < 0` | Rejet |
| C-07 | Remise bornée | `discount_xof > price_xof` | Rejet |
| C-08 | Net généré | Insertion directe de `net_xof` | Rejet (colonne générée) |
| C-09 | Commission bornée (vente) | `commission_xof > net_xof` | Rejet |
| C-10 | Commission bornée (entrée) | `amount_xof > base_xof` | Rejet |
| C-11 | Total de facture | `total_xof ≠ subtotal_xof + tax_xof` | Rejet |
| C-12 | Total de ligne | `total_xof ≠ quantity × unit_price_xof` | Rejet |
| C-13 | Double vente | Deux ventes actives sur la même œuvre | Rejet |
| C-14 | Double réservation | Deux réservations actives sur la même œuvre | Rejet |
| C-15 | Double installation | Deux installations actives sur la même œuvre | Rejet |
| C-16 | Mouvement append-only (update) | `UPDATE artwork_movements` | Rejet par trigger |
| C-17 | Mouvement append-only (delete) | `DELETE FROM artwork_movements` | Rejet par trigger |
| C-18 | Audit append-only | `UPDATE` / `DELETE` / `TRUNCATE audit_log` | Rejet par trigger |
| C-19 | Avoir append-only | `UPDATE` / `DELETE` / `TRUNCATE credit_notes` | Rejet par trigger |
| C-20 | Facture émise immuable | Modifier total/taxe/numéro après `issued` | Rejet par trigger |
| C-21 | Lignes de facture figées | Ajouter/modifier une ligne après `issued` | Rejet par trigger |
| C-22 | Suppression de facture émise | `DELETE` facture `issued` | Rejet par trigger |
| C-23 | Localisation dérivée | Insertion d'un mouvement | `current_location_id` mis à jour |
| C-24 | Auto-référence de lieu | `parent_id = id` | Rejet |
| C-25 | Hiérarchie de lieux | Cycle parent/enfant | Rejet |

**Preuve** : sortie du script `exec3.mjs` (ou équivalent) avec « TOUS LES TESTS PASSENT », archivée dans le dossier de recette.

## 5. Tests de permissions

Chaque route de l'API est testée avec un utilisateur de chaque rôle. Le test échoue si la réponse n'est pas celle attendue.

| # | Contrôle | Attendu |
|---|---|---|
| P-01 | Route sans authentification | `401` |
| P-02 | Route sans permission | `403` |
| P-03 | Route avec permission | `200`/`201` |
| P-04 | Admin sans accès aux prix | `403` sur `GET /artworks/:id/price` |
| P-05 | Admin sans accès aux commissions | `403` sur `GET /commissions/*` |
| P-06 | Admin sans accès aux rapports financiers | `403` sur `GET /reports/financial` |
| P-07 | Admin sans accès aux notes internes | `403` ou champ masqué |
| P-08 | Rôle `registrar` sans modification de prix | `403` |
| P-09 | Rôle `sales` sans modification de valeur assurée | `403` |
| P-10 | Rôle `front_desk` sans accès aux mouvements | `403` |
| P-11 | Création d'accord de commission | Réservée direction ; testée pour chaque rôle |
| P-12 | Émission d'avoir | Réservée direction/commercial selon matrice ; testée |
| P-13 | Élévation de privilège | Journalisée (RP-09) |
| P-14 | Accès support admin | Lecture seule, limité dans le temps, audité (RP-10) |

**Preuve** : rapport de couverture des routes (100 % des routes protégées et testées).

## 6. Tests de sauvegarde et restauration

| # | Test | Méthode | Critère |
|---|---|---|---|
| B-01 | Sauvegarde base | `pg_dump --format=custom` | Fichier créé, taille cohérente, checksum |
| B-02 | Sauvegarde médias | `restic backup` + empreintes | Tous les originaux présents |
| B-03 | Chiffrement | `restic` AES-256 | Clé absente du serveur |
| B-04 | Rétention | Politique 30/12/1 | Sauvegardes élaguées correctement |
| B-05 | Vérification | `restic check` | 0 erreur |
| B-06 | Restauration base | Restauration sur environnement isolé | Base opérationnelle, invariants OK |
| B-07 | Restauration médias | Restauration + vérification SHA-256 | 0 corruption |
| B-08 | RPO | Mesure entre dernière sauvegarde et incident simulé | ≤ 24 h |
| B-09 | RTO | Chronométrage de la restauration | ≤ 4 h |
| B-10 | Sauvegarde hors site | Copie hebdomadaire | Présente et restaurable |

**Interdits vérifiés** : sauvegarde sur le même disque que la base, sauvegarde non testée, clé de chiffrement stockée sur le serveur.

## 7. Tests de sécurité

| # | Risque | Test | Critère |
|---|---|---|---|
| S-01 | Injection SQL | Charges sur tous les champs de recherche/filtre | Aucune exécution, requêtes paramétrées |
| S-02 | XSS | Injection dans titres, notes, livre d'or | Échappement, CSP bloque |
| S-03 | CSRF | Mutation sans jeton | Rejet |
| S-04 | Vol de session | Cookie `HttpOnly`/`Secure`, révocation | Session invalidée |
| S-05 | Force brute | 5 échecs de connexion | Verrouillage |
| S-06 | Upload malveillant | Fichier avec MIME falsifié | Rejet (liste blanche + magie) |
| S-07 | Traversée de chemin | Nom de fichier `../../etc/passwd` | Rejet |
| S-08 | Accès direct aux fichiers | URL devinée | Refus sauf lien signé |
| S-09 | Fuite de documents | Accès document d'un autre partenaire | `403` |
| S-10 | Isolation réseau | VLAN visiteurs → API/base | Aucun accès |
| S-11 | Exposition publique | `SELECT * FROM pub.*` | Aucun champ interdit |
| S-12 | Élévation de privilège | Modification de rôle par un non-admin | Rejet + audit |
| S-13 | Ransomware | Restauration hors ligne | Procédure exécutée |
| S-14 | Dépendances | Audit `pnpm audit` | 0 vulnérabilité critique |

## 8. Tests fonctionnels (CU)

| # | Cas d'utilisation | Critère |
|---|---|---|
| CU-01 | Fiche artiste | Création, CV, portrait, publication interne |
| CU-02 | Inventaire d'une œuvre | Création, numérotation, médias, localisation |
| CU-07 | Restauration / mouvement | Sortie, retour, constats, historique append-only |

Les CU-03, CU-08 et CU-09 (vente, commission, avoir) relèvent de la Phase 2 et sont testés en S9.

## 9. Critères de sortie de la Phase 1

La Phase 1 est déclarée terminée lorsque :

1. M-01 à M-08 sont passés, dont **M-08 sur PostgreSQL 16 natif**.
2. C-01 à C-25 sont passés.
3. P-01 à P-14 sont passés, couverture 100 % des routes.
4. B-01 à B-10 sont passés, restauration chronométrée.
5. S-01 à S-14 sont passés, aucune vulnérabilité critique ouverte.
6. CU-01, CU-02 et CU-07 sont signés par la direction.
7. Le dossier de recette est archivé et versionné.

## 10. Points bloquants connus avant S1

| # | Point | Impact | Résolution |
|---|---|---|---|
| B-1 | Validation sur PGlite uniquement | Écarts possibles avec PostgreSQL 16 | Exécuter M-08 sur PostgreSQL 16 natif |
| B-2 | Identité légale non confirmée (Q-002) | Facturation impossible | Compléter `gallery.legal_name`, `gallery.tax_id`, `gallery.address` |
| B-3 | Volume réel inconnu (Q-003) | Dimensionnement non calibré | Inventaire initial (D-017) |
| B-4 | Régime fiscal non confirmé (Q-011) | Factures non conformes | Validation comptable avant activation |
| B-5 | Cadre de protection des données à confirmer (Q-012) | Non-conformité ARTCI | Revue juridique avant Phase 3 |


### C-26 | Vente œuvre prêtée bloquée | EXISTS loan(status IN ("planned","active","overdue")) FOR artwork_id | Rejet
### C-27 | Vente œuvre disponible après retour | NULL loan status FOR artwork_id | Accepté
### C-28 | Transaction concurrente vente œuvre prêtée | Non modifiable par race condition | Rejet


### C-29 | Accompte sans modification du total | Paiement de 200 000 XOF sur facture de 500 000 XOF | total_xof conservé à 500 000

> **Aucun de ces points n'empêche la revue documentaire ni le push du corpus.** Ils bloquent en revanche le démarrage du sprint S1 (B-1) et l'émission de factures réelles (B-2, B-4).
