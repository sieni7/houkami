# HOUKAMI — Gallery Management System

Plateforme intégrée de gestion, d'exposition et de valorisation artistique pour la galerie **Houkami Guyzagn**.

> **Statut : Phase 0 — Spécifications.**
> Aucun code applicatif n'existe encore. Ce dépôt contient le corpus de conception à valider avant développement.

---

## Décisions structurantes

| Réf. | Sujet | Décision retenue |
|---|---|---|
| D-001 | Infrastructure | Serveur local à la galerie + synchronisation Internet (sauvegarde / publication) |
| D-002 | Visibilité publique | Intranet d'abord ; site public en Phase 4 |
| D-003 | Gestion commerciale | Ventes + réservations + facturation dans le périmètre |
| D-004 | Utilisateurs | Plusieurs postes simultanés (conception pour 5–10) |
| D-005 | Langue | Français uniquement |
| D-006 | Première priorité métier | Inventaire + traçabilité des œuvres *(à confirmer)* |

Détail et justifications : [`docs/decisions.md`](docs/decisions.md).

---

## Les quatre espaces

| Espace | Rôle |
|---|---|
| **HOUKAMI ADMIN** | Administration, utilisateurs, paramétrage, sauvegardes |
| **HOUKAMI STUDIO** | Artistes, œuvres, inventaire, mouvements, documents |
| **HOUKAMI EXPO** | Expositions, programmation, production, ventes |
| **HOUKAMI VISITOR** | Portail captif, QR codes, livre d'or, catalogue public |

Ce sont **quatre interfaces d'un même système**, pas quatre applications.

---

## Principes directeurs

1. **Une seule base de référence** pour les artistes, œuvres, expositions et activités.
2. **Traçabilité intégrale** : on ne supprime jamais l'historique d'une œuvre.
3. **LAN-first** : le cœur fonctionne sans Internet ; Internet est une extension, pas une dépendance.
4. **Frontière interne / public** : aucune donnée interne n'est exposée par accident.
5. **L'humain décide** : l'IA propose, les contrôles vérifient, la direction valide.

---

## Structure du dépôt

```
docs/
  00-vision.md               Vision, périmètre, personas, glossaire
  01-cahier-des-charges.md   Exigences fonctionnelles et règles de gestion
  02-modele-donnees.md       Entités, relations, contraintes, projection publique
  03-workflows.md            Cycles de vie et procédures métier
  04-roles-permissions.md    Profils, droits, séparation des tâches
  05-architecture.md         Stack, réseau, TLS, sauvegardes, sécurité
  06-plan-livraison.md       Phases, jalons, critères de recette, risques
  decisions.md               Journal des décisions et questions ouvertes
  adr/                       Architecture Decision Records
db/
  schema.sql                 Brouillon de schéma PostgreSQL (à valider)
```

---

## Comment lire ce corpus

- **Direction / métier** : `00-vision.md` puis `01-cahier-des-charges.md`.
- **Développement** : `02-modele-donnees.md`, `03-workflows.md`, `05-architecture.md`.
- **Exploitation** : `05-architecture.md` (sauvegardes, réseau, portail captif).

---

## Validation du corpus

Le schéma `db/schema.sql` a été vérifié le 25/11/2026 :

- **Analyse syntaxique** avec `libpg_query` (parseur PostgreSQL 18) : 124 instructions valides.
- **Exécution complète** sur PGlite (PostgreSQL 18 compilé en WASM) : 40 tables, 28 types énumérés, 18 triggers.
- **Invariants testés avec succès** : localisation dérivée du dernier mouvement, journal append-only, double vente bloquée, double installation bloquée, immuabilité des factures émises, incrémentation des compteurs.
- **Limite** : l'extension `citext` a été remplacée par `text` pour le test WASM ; à revalider sur un PostgreSQL 16 natif avant la Phase 1.

## Prochaines étapes

1. Valider le corpus de spécifications (revue métier + revue technique).
2. Trancher les questions ouvertes de `docs/decisions.md`.
3. Initialiser le monorepo applicatif et livrer le **Bloc 1 — Socle** (authentification, artistes, œuvres, mouvements).

---

## Gouvernance

> **L'IA propose, les contrôles vérifient, l'humain décide.**

Toute évolution structurante passe par un ADR dans `docs/adr/` et une ligne dans `docs/decisions.md`.
