# 04 — Rôles et permissions

## 1. Principes

1. **Moindre privilège** : chaque rôle reçoit le minimum nécessaire.
2. **Séparation des tâches** : celui qui saisit une vente ne peut pas la valider au-delà du seuil ; celui qui propose une publication ne la valide pas seul.
3. **Traçabilité** : toute action sensible est attribuée nominativement.
4. **Cumul autorisé** : un utilisateur peut porter plusieurs rôles (ex. Direction + Commercial dans une petite structure).
5. **Aucun rôle « super-utilisateur » implicite** : l'administrateur gère le système, pas les contenus métier. Son accès aux données métier est en lecture seule, limité dans le temps, audité, et exclut les données financières.

## 2. Rôles

| Code | Rôle | Mission |
|---|---|---|
| `admin` | Administrateur | Système, comptes, paramètres, sauvegardes |
| `director` | Direction | Supervision, validation, finances, publication |
| `curator` | Responsable artistique | Artistes, œuvres, sélections, expositions |
| `registrar` | Régisseur | Inventaire, mouvements, constats, prêts |
| `sales` | Commercial | Clients, réservations, ventes, factures |
| `communication` | Communication | Catalogues, affiches, contenus, livre d'or |
| `front_desk` | Accueil | Visiteurs, livre d'or, invités, programme |

## 3. Légende

`C` créer · `L` lire · `M` modifier · `R` retirer/annuler · `V` valider · `P` publier · `—` aucun accès

## 4. Matrice de permissions

### 4.1 Référentiels et inventaire

| Capacité | admin | director | curator | registrar | sales | communication | front_desk |
|---|---|---|---|---|---|---|---|
| Artistes — consulter | L | L | L | L | L | L | L |
| Artistes — créer/modifier | — | M | C/M | — | — | — | — |
| Artistes — archiver | — | R | — | — | — | — | — |
| Œuvres — consulter | L | L | L | L | L | L | L |
| Œuvres — créer/modifier | — | M | C/M | C/M | — | — | — |
| Œuvres — retirer | — | R | — | — | — | — | — |
| Prix — consulter | — | L | L | — | L | — | — |
| Prix — modifier | — | M | — | — | M | — | — |
| Valeur assurée — consulter | — | L | L | L | — | — | — |
| Valeur assurée — modifier | — | M | — | M | — | — | — |
| Localisations — gérer | M | L | L | M | — | — | — |

### 4.2 Mouvements, conservation, documents

| Capacité | admin | director | curator | registrar | sales | communication | front_desk |
|---|---|---|---|---|---|---|---|
| Mouvements — consulter | L | L | L | L | L | — | — |
| Mouvements — enregistrer | — | M | — | C/M | — | — | — |
| Mouvements — corriger | — | V | — | C | — | — | — |
| Constats d'état — créer | — | — | — | C/M | — | — | — |
| Constats d'état — consulter | L | L | L | L | — | — | — |
| Prêts — créer | — | V | L | C/M | — | — | — |
| Documents internes | L | L | L | L | L | L | — |
| Documents publics | L | L | L | L | L | C/M | L |

### 4.3 Expositions

| Capacité | admin | director | curator | registrar | sales | communication | front_desk |
|---|---|---|---|---|---|---|---|
| Expositions — consulter | L | L | L | L | L | L | L |
| Expositions — créer/modifier | — | M | C/M | — | — | — | — |
| Expositions — valider le planning | — | V | — | — | — | — | — |
| Sélection des œuvres | — | M | C/M | L | — | — | — |
| Installations (accrochage) | — | — | M | C/M | — | — | — |
| Catalogues / listes de prix — générer | — | L | L | — | L | C/M | — |
| Catalogues — valider | — | V | — | — | — | — | — |
| Expositions — clôturer | — | V | — | — | — | — | — |

### 4.4 Commercial

| Capacité | admin | director | curator | registrar | sales | communication | front_desk |
|---|---|---|---|---|---|---|---|
| Clients — consulter | L | L | L | — | L | — | L |
| Clients — créer/modifier | — | M | — | — | C/M | — | C |
| Notes internes clients | — | L | — | — | C/M | — | — |
| Demandes d'information — traiter | — | L | — | — | C/M | — | C/M |
| Réservations — créer | — | — | — | — | C/M | — | — |
| Réservations — annuler | — | R | — | — | R | — | — |
| Ventes — créer | — | — | — | — | C | — | — |
| Ventes — valider (remise > seuil) | — | V | — | — | — | — | — |
| Ventes — annuler | — | R | — | — | — | — | — |
| Factures — émettre | — | — | — | — | C | — | — |
| Avoirs — émettre | — | C/V | — | — | C | — | — |
| Factures — annuler | — | V | — | — | — | — | — |
| Paiements — enregistrer | — | — | — | — | C | — | — |
| Commissions — consulter | — | L | L | — | L | — | — |
| Accords de commission — consulter | — | L | L | — | L | — | — |
| Accords de commission — gérer | — | M | C/M | — | — | — | — |
| Rapports financiers | — | L | — | — | L | — | — |

### 4.5 Visiteurs, événements, publication

| Capacité | admin | director | curator | registrar | sales | communication | front_desk |
|---|---|---|---|---|---|---|---|
| Événements — créer/modifier | — | M | C/M | — | — | C/M | — |
| Invités — gérer / RSVP | — | L | — | — | — | L | C/M |
| Livre d'or — modérer | — | M | — | — | — | M | C/M |
| Livre d'or — consulter | L | L | L | — | — | L | L |
| Publication — proposer | — | M | M | — | — | C/M | — |
| Publication — valider/publier | — | V/P | — | — | — | — | — |
| Publication — retirer | — | R | — | — | — | R | — |

### 4.6 Administration et pilotage

| Capacité | admin | director | curator | registrar | sales | communication | front_desk |
|---|---|---|---|---|---|---|---|
| Utilisateurs et rôles | C/M | L | — | — | — | — | — |
| Paramètres système | C/M | L | — | — | — | — | — |
| Fiscalité — paramétrer | — | M | — | — | — | — | — |
| Sauvegardes — lancer | C | — | — | — | — | — | — |
| Sauvegardes — restaurer | C/V | V | — | — | — | — | — |
| Journal d'audit | L | L | — | — | — | — | — |
| Tableau de bord global | L | L | L | L | L | L | L |
| Rapports d'activité | L | V | L | — | — | L | — |

## 5. Règles d'application

| Réf. | Règle |
|---|---|
| RP-01 | Les permissions sont vérifiées **côté serveur** à chaque requête ; l'interface ne fait que masquer. |
| RP-02 | Un utilisateur sans rôle actif ne peut pas se connecter. |
| RP-03 | La désactivation d'un compte révoque immédiatement toutes ses sessions. |
| RP-04 | Le seuil de remise validée par la Direction est un paramètre (`sales.discount_threshold`). |
| RP-05 | Un utilisateur ne peut pas valider sa propre vente au-delà du seuil. |
| RP-06 | La publication exige deux personnes distinctes si `publication.dual_control = true`. |
| RP-07 | L'administrateur ne peut pas modifier le journal d'audit ni les mouvements. |
| RP-08 | Les exports contenant des données personnelles sont audités. |
| RP-09 | Toute élévation de privilège est journalisée. |
| RP-10 | L'accès de support de l'administrateur aux données métier est en lecture seule, limité dans le temps et audité ; il exclut prix, commissions, notes internes et rapports financiers. |
| RP-11 | Toute création ou modification d'un accord de commission est auditée et validée par la direction. |

## 6. Politique d'authentification

| Sujet | Règle |
|---|---|
| Mot de passe | 12 caractères minimum, comparaison Argon2id |
| Verrouillage | 5 échecs → 15 minutes |
| Session | Cookie `HttpOnly`, `Secure`, `SameSite=Lax`, expiration 8 h, renouvellement glissant |
| Déconnexion | Révocation serveur du jeton |
| MFA | Optionnel en v1, recommandé pour `admin` et `director` en Phase 2 |
| Comptes partagés | Interdits (un compte par personne) |
| Compte de secours | Un compte `admin` de secours scellé, procédure documentée |
