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
- Schéma SQL de référence.
- ADR fondateurs.
- Réponses aux questions bloquantes Q-001 à Q-004.

**Critères de sortie**
- Revue métier effectuée par la direction.
- Revue technique effectuée.
- Décisions D-001 à D-006 confirmées.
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

**Critères de recette**
- CU-01, CU-02, CU-07 passent.
- 100 % des routes protégées par permission et testées.
- Journal des mouvements non modifiable (test d'intégrité).
- Sauvegarde et restauration exécutées sur un jeu réel.
- Temps de saisie d'une œuvre < 3 min.

## 4. Phase 2 — Expositions et commercial

| Sprint | Contenu | Démonstration attendue |
|---|---|---|
| S6 | Expositions, sélection d'œuvres, artistes invités | Créer une exposition collective avec 15 œuvres |
| S7 | Installations permanentes, rotations, « œuvres du mois » | Vue des œuvres exposées ce mois-ci |
| S8 | Catalogues PDF, listes de prix, affiches, dossier de production | Générer un catalogue de 40 pages |
| S9 | Réservations, ventes, factures, paiements, commissions | Vente avec acompte et facture |
| S10 | Clients, demandes, invités/RSVP, bilans, recette | Bilan d'exposition complet |

**Critères de recette**
- CU-03 passe.
- Aucune double vente possible (test de concurrence).
- Numérotation de factures sans trou.
- Catalogue généré conforme à la maquette validée.
- Un utilisateur non commercial ne voit aucun prix.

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
| Fiscalité / devise mal définies | Factures inexactes | Moyenne | Trancher Q-001 et Q-002 avant S9 |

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
2. **Répondre à Q-001 à Q-004** (devise/fiscalité, identité légale, volume, données à importer).
3. **Choisir la licence** (Q-006) avant toute publication du dépôt.
4. **Valider les ADR** fondateurs.
5. **Initialiser le monorepo** et démarrer le sprint S1.
