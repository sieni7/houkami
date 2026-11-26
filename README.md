# HOUKAMI — Gallery Management System

Plateforme intégrée de gestion, d'exposition et de valorisation artistique pour la galerie **Houkami Guyzagn** (Côte d'Ivoire).

> **Statut : Phase 0 — Spécifications.**
> Aucun code applicatif n'existe encore. Ce dépôt contient le corpus de conception à valider avant développement.

---

## Décisions structurantes

| Réf. | Statut | Sujet | Décision retenue |
|---|---|---|---|
| D-001 | actée | Infrastructure | Serveur local à la galerie + synchronisation Internet (sauvegarde / publication) |
| D-002 | actée | Visibilité publique | Intranet d'abord ; site public en Phase 4 |
| D-003 | actée | Gestion commerciale | Ventes + réservations + facturation dans le périmètre |
| D-004 | actée | Utilisateurs | Plusieurs postes simultanés |
| D-005 | actée | Langue | Français uniquement |
| D-014 | actée | Localisation | Côte d'Ivoire ; `XOF`, `Africa/Abidjan`, pays `CI` |
| D-015 | actée | Devise, commissions, fiscalité | XOF (exposant 0) ; commissions par accord ; fiscalité configurable et désactivée par défaut |
| D-016 | actée | Identité légale | Informations juridiques laissées vides jusqu'à confirmation ; aucune identité fictive |
| D-017 | actée | Reprise de données | Inventaire initial + import progressif ; aucun volume présumé |
| D-018 | actée | Licence | Dépôt **sans licence** pour l'instant |
| H-001 | hypothèse | Priorité métier | Inventaire + traçabilité *(ancienne D-006, non confirmée)* |

Détail et justifications : [`docs/decisions.md`](docs/decisions.md).

---

## Licence

**Ce dépôt n'a pas de licence pour l'instant** (décision D-018). En l'absence de licence, le droit d'auteur s'applique par défaut : tous droits réservés. Toute réutilisation, diffusion ou publication doit faire l'objet d'une décision explicite consignée dans `docs/decisions.md`.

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
6. **Aucune donnée présumée** : ni identité légale, ni règle fiscale, ni volume inventé.

---

## Structure du dépôt

```
docs/
  00-vision.md               Vision, périmètre, personas, glossaire
  01-cahier-des-charges.md   Exigences fonctionnelles et règles de gestion
  02-modele-donnees.md       Entités, relations, contraintes, projection publique
  03-workflows.md            Cycles de vie et procédures métier
  04-roles-permissions.md    Profils, droits, séparation des tâches
  05-architecture.md         Stack, réseau, TLS, sauvegardes, sécurité, migrations
  06-plan-livraison.md       Phases, jalons, critères de recette, risques
  07-recette-phase1.md       Recette Phase 1 : migrations, contraintes, permissions, sécurité
  decisions.md               Journal des décisions et questions ouvertes
  adr/                       Architecture Decision Records (dont 0005 — devise et montants)
db/
  schema.sql                 Schéma PostgreSQL de référence
```

---

## Comment lire ce corpus

- **Direction / métier** : `00-vision.md` puis `01-cahier-des-charges.md`.
- **Développement** : `02-modele-donnees.md`, `03-workflows.md`, `05-architecture.md`.
- **Exploitation** : `05-architecture.md` (sauvegardes, réseau, portail captif).
- **Recette Phase 1** : `07-recette-phase1.md`.

---

## Validation du corpus

Le schéma `db/schema.sql` a été vérifié le 26/11/2026 :

- **Analyse syntaxique** avec `libpg_query` (parseur PostgreSQL 18) : **131 instructions** valides.
- **Exécution complète** sur PGlite (PostgreSQL 18 compilé en WASM) : **42 tables** (38 dans `public`, 4 dans `pub`), **29 types énumérés**, **21 triggers**.
- **Invariants testés avec succès** : localisation dérivée du dernier mouvement, journal append-only, avoirs append-only, double vente bloquée, double installation bloquée, net de vente généré, commission bornée, cohérence des totaux de facture, immuabilité des factures émises, numérotation contrôlée.
- **Limite** : l'extension `citext` a été remplacée par `text` pour le test WASM ; à revalider sur un **PostgreSQL 16 natif** avant la Phase 1.

---

## Prochaines étapes

1. Valider le corpus de spécifications (revue métier + revue technique).
2. Trancher les questions bloquantes : **Q-002** (identité légale), **Q-003** (volume/inventaire), **Q-011** (régime fiscal), **Q-012** (protection des données).
3. Revalider le schéma sur PostgreSQL 16 natif.
4. Initialiser le monorepo applicatif et livrer le **Bloc 1 — Socle** (authentification, artistes, œuvres, mouvements).

---

## Gouvernance

> **L'IA propose, les contrôles vérifient, l'humain décide.**

Toute évolution structurante passe par un ADR dans `docs/adr/` et une ligne dans `docs/decisions.md`.
