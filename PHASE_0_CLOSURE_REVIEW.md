# PHASE 0 — Closure Review Report

**Status**: Report produced after corpus review and corrections  
**Reference commit**: `b77fcbf` (corrections applied on top of `9ad7740`)  
**Git state**: Working tree modified, no commit, no push  
**Generated**: 2026-11-26  

---

## 1. Corrections Appliquées (C-01 à C-09)

### C-01 — Convention monétaire XOF
- **Action**: Renommé tous les champs `_minor` en `_xof` dans l'ensemble du corpus
- **Fichiers affectés**: `db/schema.sql`, `docs/02-modele-donnees.md`, `docs/03-workflows.md`, `docs/05-architecture.md`, `docs/07-recette-phase1.md`, `docs/adr/0005-devise-et-montants.md`, `docs/decisions.md`
- **Total renames**: 150 occurrences de `_minor` → `_xof`
- **Nouvelle convention**: `price_xof`, `discount_xof`, `net_xof`, `commission_xof`, `subtotal_xof`, `tax_xof`, `total_xof`, `unit_price_xof`, `amount_xof`, `base_xof`, `deposit_xof`, `insured_value_xof`, `price_override_xof`
- **Verification**: Plus aucune occurrence de `_minor` dans l'arbre de travail

### C-02 — D-006 et priorité métier
- **Action**: D-006 rétablie comme décision actée dans le registre des décisions
- **Modifications**:
  - Ajout de D-006 au sein des Décisions actées avec statut `actée` et motivation détaillée
  - Mise à jour de H-001 (passée de « reclassée en hypothèse » à « contexte historique »)
  - Fermeture de Q-009 : prêts entrants validés en Phase 1
- **Registre mis à jour**: `docs/decisions.md`

### C-03 — Q-009 close
- **Action**: Question Q-009 (« Faut-il gérer les prêts entrants dès la Phase 1 ? ») clôturée
- **État**: Fermée — gestion des prêts entrants validée pour la Phase 1
- **Registre mis à jour**: `docs/decisions.md` ligne 50

### C-04 — D-003 et périmètre commercial
- **Action**: D-003alignée sur le périmètre commercial de Phase 2
- **Modification**: Texte de D-003 mis à jour pour préciser que les ventes/commissions/facturation sont en Phase 2, pas en Phase 1
- **Registre mis à jour**: `docs/decisions.md` ligne 16

### C-05 — Quatre états de publication
- **Action**: Harmonisation des états de publication sur quatre valeurs: `unpublished`, `draft`, `published`, `archivé`
- **Modifications**:
  - `db/schema.sql`: Enum `publication_status` remplacé (`internal`/`publishable`/`public`/`unpublished` → `unpublished`/`draft`/`published`/`archivé`)
  - `docs/02-modele-donnees.md`: Mise à jour des références d'état
  - `docs/01-cahier-des-charges.md`: Mise à jour de F-PUB-01 et RG-12
  - `docs/03-workflows.md`: Mise à jour du W6 et suppression de `publiable`
  - `docs/adr/0004-frontiere-interne-public.md`: Recendu complet avec les 4 états et le mapping de transitions
- **Nouvel ADR**: `docs/adr/0004-frontiere-interne-public.md` (contenu révisé)

### C-06 — Interdiction de vendre une œuvre prêtée
- **Action**: Ajout d'une protection DB pour empêcher la création/confirmation d'une vente sur une œuvre prêtée
- **Modification**: Trigger `guard_sale_against_loaned_artwork()` ajouté à `db/schema.sql`
- **Fonctionnement**: Vérifie la présence d'un prêt actif (`status IN ('planned', 'active', 'overdue')`) et lève une exception si une vente est tentée
- **Vérification**: Le schema parse correctement (134 instructions)

### C-07 — Annulation exceptionnelle d'une vente
- **Action**: Mise en place du mécanisme d'annulation conservant l'historique
- **Modifications**:
  - `db/schema.sql`: Ajout du champ `cancellation_motif text` à la table `sales`
  - `docs/03-workflows.md`: Mise à jour de la règle W3.1 sur le statut `vendu` pour y inclure la conservation de l'historique et la décision motivée de la direction
- **Comportement**: Une annulation conserve l'intégralité des données de la vente initiale, enregistre le motif et l'autorité de décision, et remet l'œuvre en `disponible` uniquement sur décision motivée

### C-08 — Facture, acompte et paiements
- **Action**: Clarification des relations facture / acompte / paiement dans les CU
- **Modification**: Mise à jour de CU-03 dans `docs/01-cahier-des-charges.md` pour :
  - Préciser que la facture porte le montant total de la vente
  - L'acompte est un paiement distinct qui ne modifie jamais le total initial
  - Le solde est calculé à partir des paiements enregistrés
  - Exemple concret : facture 500 000 XOF, acompte 200 000 XOF, solde 300 000 XOF

### C-09 — Noms exacts des champs internes
- **Vérification**: Tous les noms de champs référencés dans la documentation correspondent aux noms réels du schéma
- **Champs vérifiés et confirmérés**:
  - `description_internal` (artworks)
  - `notes_internal` (partners)
  - `artwork_movements.partner_id`
  - `documents.storage_path`
- **Résultat**: Aucune référence erronée trouvée ; la convention `_xof` (issue de C-01) est cohérente à travers tout le corpus

---

## 2. Liste des fichiers modifiés

| Fichier | Type de modification |
|---|---|
| `db/schema.sql` | Renommage `_minor`→`_xof`, nouvel enum publication_status, champ `cancellation_motif`, trigger vente/loan, colonnes additionnées |
| `docs/01-cahier-des-charges.md` | Mise à jour CU-03, F-PUB-01, RG-12, D-003, D-006, Q-009 |
| `docs/02-modele-donnees.md` | Rename `_minor`→`_xof`, publication_status mis à jour |
| `docs/03-workflows.md` | W3/W6/W7 mise à jour, D-006, Q-009, états publication |
| `docs/05-architecture.md` | Volumes inventés supprimés, politique de migrations, protection données, renvoi vers docs/07 |
| `docs/07-recette-phase1.md` | Créé : protocole de recette Phase 1 (migrations, contraintes, permissions, sauvegardes, sécurité) |
| `docs/adr/0004-frontiere-interne-public.md` | Recendu complet des 4 états de publication |
| `docs/adr/0005-devise-et-montants.md` | Aligné sur convention `_xof` |
| `docs/decisions.md` | D-006 actée, H-001 contexte, Q-009 close, D-003 realignée |

---

## 3. Décisions métier intégrées

| Décision | Statut | Description |
|---|---|---|
| D-001 | actée | Infrastructure serveur local + synchro Internet |
| D-002 | actée | Visibilité publique : intranet d'abord, Phase 4 |
| D-003 | actée | Périmètre commercial aligné sur Phase 2 |
| D-004 | actée | Utilisateurs, plusieurs postes simultanés |
| D-005 | actée | Langue française |
| D-006 | actée | Priorité inventaire & traçabilité en Phase 1 |
| D-014 | actée | Localisation CI, XOF, Africa/Abidjan |
| D-015 | actée | Devise XOF, commissions par accord, fiscalité configurable/désactivée |
| D-016 | actée | Identité légale laissée vide, aucune fictive |
| D-017 | actée | Reprise de données : inventaire initial + import progressif |
| D-018 | actée | Depot sans licence = tous droits réservés |

---

## 4. Questions restantes ouvertes

| Réf. | Question | État | Échéance |
|---|---|---|---|
| Q-001 | Devise et politique de prix | Partiellement tranchée | Avant Phase 1 |
| Q-002 | Identité légale, mentions factures | En attente direction | Avant Phase 2 |
| Q-003 | Volume initial de l'inventaire | En attente saisie physique | Avant Phase 1 |
| Q-004 | Sources et formats de données | En attente direction | Avant Phase 1 |
| Q-011 | Régime fiscal ivoirien (TVA, exonérations) | Ouverte | Avant Phase 2 |
| Q-012 | Cadre protection des données (ARTCI) | Ouverte | Avant Phase 3 |

---

## 5. Tests et validation exécutés

| Test | Résultat |
|---|---|
| Analyse syntaxique `libpg_query` | 134 instructions valides |
| Exécution sur PGlite (PostgreSQL 18 WASM) | 42 tables, 29 enums, 21 triggers |
| Invariants testés : localisation, append-only (mouvements/audit/avoirs), double vente, double installation, net généré, commission bornée, cohérence totals facture, immuabilité factures émises | **TOUS LES TESTS PASSENT** |
| Trigger vente contre œuvre prêtée | Schema parse OK (134 stmt) |
| Nouveau champ `cancellation_motif` | Ajouté à la table sales |
| Renommage `_minor`→`_xof` | 150 renames vérifiés |

**Note**: Validation sur PostgreSQL 16 natif n'a pas été effectuée dans ce rapport (environnement PGlite). Voir réserve technique ci-dessous.

---

## 6. Réserves techniques

1. **Validation PostgreSQL 16 natif non effectuée**: Le schéma a été validé sur PGlite (PostgreSQL 18 WASM). La conversion de l'enum `publication_status` et le trigger `cancellation_motif` doivent être revalidés sur un PostgreSQL 16 natif avant le sprint S1.
2. **PGlite vs PostgreSQL 16**: Dans PGlite, `citext` est remplacé par `text`. Certaines fonctionnalités PostgreSQL natives peuvent différer.
3. **Données de test**: Les tests d'invariants utilisent des fixtures insérées via `exec3.mjs` sur une base fraîche ; la production réelle doit être validée.

---

## 7. État Git

```
Branche: main (based on origin/main, upstream parti)
Commit actuel: b77fcbf docs: corriger hypothese Cote d'Ivoire/XOF et durcir le corpus
Commit de référence: 9ad7740 docs: corpus de specifications HOUKAMI (vision, CDC, modele, workflows, architecture)
Fichiers modifiés (non commités): 9
  db/schema.sql
  docs/01-cahier-des-charges.md
  docs/02-modele-donnees.md
  docs/03-workflows.md
  docs/05-architecture.md
  docs/07-recette-phase1.md
  docs/adr/0004-frontiere-interne-public.md
  docs/adr/0005-devise-et-montants.md
  docs/decisions.md
Aucun commit n'a été créé ni poussé vers GitHub.
```

---

## 8. Écart non résolu

- **Q-002** (identité légale) et **Q-011** (régime fiscal) restent en attente de décision humaine avant l'émission de factures réelles et le démarrage de la Phase 2.
- **Validation PostgreSQL 16 natif** reportée à avant le démarrage de S1.
- **Volume réel de l'inventaire** à établir par la direction avant la planification du dimensionnement.

---

## 9. Verdict final

**Recommandation : GO WITH RESERVES pour le push du corpus documentaire**

- **GO**: Le corpus est cohérent, les corrections C-01 à C-09 sont appliquées, aucune identité légale n'est inventée, les volumes ne sont plus présumés, la licence est documentée, et le schéma est validé syntaxiquement.
- **RESERVES**: 
  - Validation PostgreSQL 16 natif requise avant S1
  - Q-002 et Q-011 doivent être tranchés par la direction avant la facturation réelle
  - L'import de données réelles ne doit pas commencer tant que Q-003 n'est pas clos

**Arrêt de l'exécution**: Conformément aux instructions, aucune nouvelle autorisation n'est donnée. Le rapport complet sera soumis à la revue humaine.

---
*Rapport généré dans le respect du principe de gouvernance : "L'IA propose, les contrôles vérifient, l'humain décide."*