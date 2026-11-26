# 00 — Vision et périmètre

## 1. Contexte

**Houkami Guyzagn** est un espace culturel **situé en Côte d'Ivoire** qui produit des expositions, accompagne des artistes et commercialise des œuvres. Aujourd'hui, la gestion repose sur des fichiers dispersés (tableurs, dossiers, messageries) : l'information sur une œuvre est reconstituée à chaque fois, les prix et disponibilités divergent, et l'historique des prêts, ventes et présentations se perd.

Le projet **HOUKAMI** consiste à doter la galerie d'un **système d'information unique**, local d'abord, qui couvre trois dimensions :

1. **Gestion interne** — artistes, œuvres, mouvements, expositions, ventes, événements.
2. **Expérience visiteur** — expositions, catalogues, livre d'or, QR codes, portail événementiel.
3. **Visibilité externe** — site public, galerie virtuelle, catalogues numériques (Phase 4).

## 2. Problème à résoudre

| Symptôme actuel | Conséquence | Réponse HOUKAMI |
|---|---|---|
| Fiches œuvres éparpillées | Doublons, erreurs de prix, perte de documents | Fiche œuvre unique, identifiant stable, documents rattachés |
| Statuts mis à jour « à la main » | Historique non fiable, litiges | Journal des mouvements append-only |
| Expositions préparées par e-mails | Oublis, retards, confusion des œuvres | Dossier de production d'exposition |
| Aucune mémoire institutionnelle | Impossible de valoriser le parcours | Archives et rapports d'activité |
| Visiteurs non captés | Pas de retours, pas de base de contacts | Portail captif, livre d'or, QR codes |
| Dépendance à Internet | Panne = galerie paralysée | Architecture LAN-first |

## 3. Vision

> **Une œuvre, une fiche, un historique, une vérité.**
> Toute information publiée (catalogue, prix, exposition) découle de la même base, sans ressaisie.

À terme, HOUKAMI doit permettre à la galerie de :

- savoir **où est chaque œuvre** et **dans quel état**, à tout instant ;
- produire un catalogue ou une liste de prix **en quelques minutes** ;
- raconter l'**histoire complète** d'une œuvre (création, expositions, prêts, ventes) ;
- accueillir les visiteurs avec un **dispositif numérique local**, même sans Internet ;
- publier vers l'extérieur **uniquement ce qui a été validé**.

## 4. Les quatre espaces fonctionnels

| Espace | Utilisateurs | Fonctions principales |
|---|---|---|
| **HOUKAMI ADMIN** | Administrateur, Direction | Utilisateurs, rôles, paramètres, sauvegardes, journal d'audit |
| **HOUKAMI STUDIO** | Responsable artistique, Régisseur | Artistes, œuvres, inventaire, mouvements, constats d'état, documents |
| **HOUKAMI EXPO** | Direction, Responsable artistique, Commercial | Expositions, sélection d'œuvres, catalogues, ventes, réservations, invités |
| **HOUKAMI VISITOR** | Visiteurs, Accueil | Portail captif, QR codes, livre d'or, catalogue public local |

## 5. Principes directeurs

1. **Source unique de vérité.** Une donnée est saisie une fois, réutilisée partout.
2. **Traçabilité avant confort.** Aucune suppression d'historique ; les erreurs se corrigent par compensation.
3. **LAN-first.** Le cœur métier fonctionne sans Internet. La synchronisation est un mécanisme de sortie, pas une dépendance d'entrée.
4. **Séparation interne / publiable / public.** Trois niveaux distincts, avec validation humaine avant publication.
5. **Identifiants stables.** Un QR code imprimé aujourd'hui doit fonctionner dans dix ans.
6. **Simplicité d'exploitation.** Une seule machine, Docker Compose, sauvegardes automatiques, restauration testée.
7. **Sobriété visuelle.** Interface lisible par des non-informaticiens, en français, utilisable sur tablette.
8. **Réversibilité.** Formats ouverts (PostgreSQL, PDF, JPEG/PNG), aucune dépendance à un service propriétaire.

## 6. Périmètre

### Dans le périmètre (Phases 1–5)

- Authentification, rôles et permissions.
- Artistes, œuvres, inventaire, mouvements, constats d'état, documents.
- Expositions événementielles et permanentes, dossier de production.
- Réservations, ventes, factures, paiements, commissions.
- CRM acheteurs et prospects, demandes d'information.
- Portail captif, QR codes, livre d'or modéré.
- Génération PDF : catalogues, fiches d'œuvres, listes de prix, invitations.
- Prêts entrants et sortants, assurance, transport.
- Sauvegarde, restauration, journal d'audit.
- Publication externe (Phase 4) via projection contrôlée.

### Hors périmètre initial

- Comptabilité générale complète (grand livre, TVA déclarative).
- Gestion de paie et ressources humaines.
- Billetterie payante en ligne.
- Application mobile native (une PWA suffit).
- Enchères en ligne.
- Multilingue (décision D-005 : français uniquement ; architecture prête à évoluer).

## 7. Personas

| Persona | Besoin principal | Contrainte |
|---|---|---|
| **Direction** | Vue d'ensemble, validation, rapports | Peu de temps, veut des synthèses |
| **Responsable artistique** | Fiches artistes, sélections, catalogues | Travail créatif, peu technique |
| **Régisseur** | Localisation, état, mouvements | Travaille souvent debout, sur tablette |
| **Commercial** | Prix, réservations, ventes, clients | Confidentialité des montants |
| **Communication** | Visuels, affiches, publications | Doit publier sans risque d'erreur |
| **Accueil** | Visiteurs, livre d'or, programme | Rotation de personnel, formation rapide |
| **Visiteur** | Découvrir, s'informer, laisser un message | Téléphone personnel, réseau invité |
| **Artiste** | Suivre ses œuvres, être valorisé | Pas d'accès au système en v1 |

## 8. Glossaire

| Terme | Définition |
|---|---|
| **Œuvre** | Objet physique ou pièce unique référencé dans l'inventaire |
| **Mouvement** | Événement daté modifiant la localisation ou le statut d'une œuvre |
| **Constat d'état** | Description horodatée de l'état de conservation, avec photos |
| **Exposition événementielle** | Exposition temporaire avec dates de début et de fin |
| **Exposition permanente** | Présentation continue, avec rotations d'œuvres |
| **Dossier de production** | Ensemble des documents et listes nécessaires à une exposition |
| **Projection publique** | Copie filtrée des données internes, destinée au site public |
| **Slug** | Identifiant textuel stable utilisé dans les URL et les QR codes |
| **Numéro d'inventaire** | Identifiant lisible par l'humain, ex. `HG-2026-0001` |

## 9. Indicateurs de succès

| Indicateur | Cible à 12 mois |
|---|---|
| Œuvres avec fiche complète et localisation à jour | 100 % |
| Mouvements saisis le jour même | > 90 % |
| Temps de production d'un catalogue PDF | < 15 min (vs plusieurs jours) |
| Écarts d'inventaire constatés | < 2 % |
| Sauvegardes réussies et testées | 100 % mensuel |
| Visiteurs ayant laissé un message | > 10 % des visiteurs d'exposition |
| Fonctionnement en cas de coupure Internet | 100 % des fonctions internes |
