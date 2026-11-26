# 06 — Plan de livraison

## 1. Approche

Livraison **par blocs verticaux** : chaque phase produit une fonctionnalité complète, testée et utilisable, jamais une couche technique isolée. Les estimations sont indicatives, en semaines-homme, pour un développeur assisté.

| Phase | Objet | Effort indicatif |
|---|---|---|
| 0 | Spécifications | 1–2 sem. (en cours) |
| 1 | Socle : admin, artistes, œuvres, mouvements | 6–8 sem. |
| 2 | Expositions, permanent, ventes, facturation | 6–8 sem. |
| 3 | Visiteurs : portail, QR, livre d'or | 3–4 sem. |
| 4 | Publication externe | 3–4 sem. |
| 5 | Pilotage et archives | 2–3 sem. |

## 2. Phase 0 — Spécifications (en cours)

**Objectif** : figer le périmètre, le modèle de données et les workflows avant d'écrire du code.

**Livrables**
- Corpus `docs/` (vision, CDC, modèle, workflows, rôles, architecture, plan).
- Schéma SQL de référence validé.
- ADR fondateurs (dont ADR 0005 sur la devise XOF).
- Réponses aux questions bloquantes Q-001 à Q-004.

**Critères de sortie**
- Revue métier effectuée par la direction.
- Revue technique effectuée.
- Décisions D-001 à D-005 confirmées ; D-006 reclassée en hypothèse.
- Aucune question bloquante ouverte pour la Phase 1.

## 3. Phase 1 — Socle de gestion

**Objectif** : disposer d'un inventaire fiable et traçable, utilisable au quotidien.

| Sprint | Contenu | Démonstration attendue |
|---|---|---|
| S1 | Monorepo, Docker, CI, base, migrations, authentification, rôles, audit | Connexion, création d'utilisateurs, journal d'audit |
| S2 | Lieux, artistes, documents, médias | Fiche artiste complète avec portrait et CV |
| S3 | Œuvres, numérotation, médias, recherche, étiquettes QR | Créer 20 œuvres, imprimer les étiquettes |
| S4 | Mouvements, localisation dérivée, constats, prêts | Prêt sortant + retour avec constats |
| S5 | Tableau de bord, exports, PDF fiches, durcissement, recette | Parcours complet de bout en bout |

**Tests obligatoires en Phase 1**

| Domaine | Test | Critère |
|---|---|---|
| Migrations | Application sur base vierge puis sur copie de production | Aucune erreur, schéma identique à `db/schema.sql` |
| Migrations | Retour arrière / plan de repli documenté | Procédure exécutée sur environnement isolé |
| Contraintes | Jeu de tests SQL (unicité, montants, append-only, double vente/installation) | 100 % des invariants de `docs/02` §5 passent |
| Permissions | Test d'autorisation par route et par rôle | Aucune route non protégée ; 403 attendu pour chaque rôle insuffisant |
| Permissions | Admin sans accès financier (prix, commissions, rapports) | Refus vérifié par test automatisé |
| Sauvegardes | `pg_dump` + `restic`, restauration sur environnement isolé | RPO 24 h / RTO 4 h respectés, restauration testée |
| Sécurité | Injection SQL, XSS, CSRF, upload malveillant, traversée de chemin | Aucune vulnérabilité critique ouverte |
| Sécurité | Test d'accès VLAN visiteurs → API/base | Aucun accès possible |
| Audit | Modification/suppression d'un mouvement ou d'un avoir | Rejet par trigger vérifié |
| PostgreSQL natif | Revalidation du schéma sur PostgreSQL 16 | `citext` et extensions disponibles, 0 erreur |

**Critères de recette**
- CU-01, CU-02, CU-07 passent.
- 100 % des routes protégées par permission et testées.
- Journal des mouvements non modifiable (test d'intégrité).
- Sauvegarde et restauration exécutées sur un jeu réel.
- Temps de saisie d'une œuvre < 3 min.
- La procédure `docs/07-recette-phase1.md` est exécutée et signée.

## 4. Phase 2 — Expositions et commercial

| Sprint | Contenu | Démonstration attendue |
|---|---|---|
| S6 | Expositions, sélection d'œuvres, artistes invités | Créer une exposition collective avec 15 œuvres |
| S7 | Installations permanentes, rotations, « œuvres du mois » | Vue des œuvres exposées ce mois-ci |
| S8 | Catalogues PDF, listes de prix, affiches, dossier de production | Générer un catalogue de 40 pages |
| S9 | Réservations, ventes, factures, paiements, commissions, avoirs | Vente avec acompte et facture, puis avoir |
| S10 | Clients, demandes, invités/RSVP, bilans, recette | Bilan d'exposition complet |

**Critères de recette**
- CU-03, CU-08 et CU-09 passent.
- Aucune double vente possible (test de concurrence).
- Numérotation de factures et d'avoirs sans trou.
- Fiscalité désactivée par défaut ; aucune règle fiscale codée en dur.
- Un utilisateur non commercial ne voit aucun prix ni commission.
- Catalogue généré conforme à la maquette validée.

## 5. Phase 3 — Expérience visiteurs

| Sprint | Contenu | Démonstration attendue |
|---|---|---|
| S11 | Portail captif, catalogue public local, pages QR | Visiteur connecté au Wi-Fi voit l'exposition |
| S12 | Livre d'or, modération, anti-spam, statistiques | Message soumis, modéré, publié |
| S13 | Tests réseau réels, fallback QR, formation accueil | Parcours visiteur complet sur 3 téléphones |

**Critères de recette**
- CU-05 et CU-06 passent.
- Portail accessible sans Internet.
- Aucun accès du VLAN visiteurs aux données internes (test d'intrusion simple).
- Le livre d'or résiste à 100 soumissions automatisées.

## 6. Phase 4 — Visibilité externe

| Sprint | Contenu | Démonstration attendue |
|---|---|---|
| S14 | Projection publique, worker outbox, validation | Publier une œuvre, vérifier l'absence de champs internes |
| S15 | Site public : accueil, expositions, artistes, catalogue | Site consultable hors LAN |
| S16 | Synchronisation différée, retrait, supervision | Coupure Internet simulée puis reprise |

**Critères de recette**
- CU-04 passe.
- Test automatisé : aucun champ interdit dans `pub.*`.
- Retrait effectif en < 5 min après validation.
- Aucune perte d'événement en cas de coupure.

## 7. Phase 5 — Pilotage et archives

- Tableau de bord direction (inventaire, valeur, ventes, fréquentation).
- Rapports d'activité annuels PDF.
- Archives institutionnelles consultables.
- Statistiques du livre d'or et des expositions.

## 8. Définition de « terminé » (DoD)

Une fonctionnalité est terminée lorsque :

1. Le comportement est couvert par des tests (unitaire + intégration, E2E si parcours critique).
2. Les permissions sont vérifiées côté serveur et testées.
3. Les erreurs sont gérées avec un message compréhensible en français.
4. L'action est auditée si sensible.
5. La documentation utilisateur correspondante est rédigée.
6. La recette métier est signée par le responsable concerné.
7. La sauvegarde/restauration n'est pas impactée (ou la migration est testée).

## 9. Risques et parades

| Risque | Impact | Probabilité | Parade |
|---|---|---|---|
| Périmètre qui s'élargit en cours de route | Retards, dette | Élevée | Phases verrouillées, toute ajout passe par `decisions.md` |
| Données initiales incomplètes ou sales | Inventaire peu fiable | Élevée | Import contrôlé, rapport de rapprochement, saisie progressive |
| Portail captif incompatible avec le routeur | Phase 3 bloquée | Moyenne | Vérifier le matériel avant S11 ; fallback QR |
| Certificat TLS refusé sur les téléphones | Portail inutilisable | Moyenne | Option A (domaine + DNS-01) ; tests sur iOS et Android |
| Faible adoption par l'équipe | Retour aux tableurs | Moyenne | Formation, saisie simplifiée, écrans tablette, ambassadeur interne |
| Sauvegarde jamais testée | Perte définitive | Faible mais critique | Test mensuel obligatoire, rapport signé |
| Dépendance à une seule personne | Projet orphelin | Moyenne | Documentation, code lisible, accès partagés |
| Fuite de données internes | Réputation, litiges | Faible | Frontière de publication, tests d'allowlist, revue |
| **Identité légale non confirmée (Q-002)** | Factures non conformes | Élevée | Bloquer l'émission de factures tant que les champs légaux sont vides |
| **Régime fiscal non confirmé (Q-011)** | Factures inexactes | Moyenne | Fiscalité désactivée par défaut ; validation comptable avant activation |
| **Cadre de protection des données à confirmer (Q-012)** | Non-conformité ARTCI | Moyenne | Revue juridique avant publication externe |
| Validation PostgreSQL natif non faite | Écarts PGlite/PostgreSQL 16 | Moyenne | Revalider le schéma avant S1 |

## 10. Indicateurs de pilotage

| Indicateur | Fréquence | Cible |
|---|---|---|
| Fonctionnalités livrées / planifiées | Par sprint | ≥ 85 % |
| Tests automatisés au vert | À chaque merge | 100 % |
| Incidents bloquants | Mensuel | 0 |
| Sauvegardes réussies | Quotidien | 100 % |
| Restaurations testées | Mensuel | 1 |
| Satisfaction utilisateurs | Trimestriel | ≥ 4/5 |

## 11. Prochaines actions immédiates

1. **Revue du corpus** par la direction (vision, CDC, rôles).
2. **Répondre à Q-002** (identité légale) et **Q-003** (volume/inventaire) — bloquantes pour la facturation et le dimensionnement.
3. **Confirmer Q-011** (régime fiscal) et **Q-012** (protection des données) avec un conseil juridique/comptable.
4. **Décision sur la licence (Q-006)** : dépôt actuellement sans licence, donc tous droits réservés ; documenter toute évolution.
5. **Revalider le schéma sur PostgreSQL 16 natif** avant S1.
6. **Valider les ADR** fondateurs, dont ADR 0005 (devise XOF).
7. **Initialiser le monorepo** et démarrer le sprint S1 uniquement après les points ci-dessus.
