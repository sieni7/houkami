# 01 — Cahier des charges fonctionnel

## 1. Objet et conventions

Ce document décrit les exigences **fonctionnelles** du système HOUKAMI. Il sert de référence pour le développement et la recette.

- `F-XXX-nn` : exigence fonctionnelle.
- `RG-nn` : règle de gestion transverse.
- `CU-nn` : cas d'utilisation / critère de recette.
- Priorité : **M** (must), **S** (should), **C** (could).

## 2. Exigences transverses

| Réf. | Exigence | Priorité |
|---|---|---|
| F-SYS-01 | Toute action de création/modification/suppression est horodatée et attribuée à un utilisateur | M |
| F-SYS-02 | Toute entité majeure possède un identifiant technique, un identifiant lisible et, si publiée, un slug stable | M |
| F-SYS-03 | Recherche globale (œuvres, artistes, expositions, clients) avec filtres et tri | M |
| F-SYS-04 | Interface responsive utilisable sur tablette en galerie | M |
| F-SYS-05 | Interface en français, libellés centralisés | M |
| F-SYS-06 | Export CSV de toute liste filtrée | S |
| F-SYS-07 | Génération PDF côté serveur (catalogues, fiches, listes de prix, factures) | M |
| F-SYS-08 | Journal d'audit consultable, non modifiable | M |
| F-SYS-09 | Fonctionnement complet sans Internet (hors publication externe) | M |
| F-SYS-10 | Messages d'erreur explicites, sans perte de saisie | M |

## 3. HOUKAMI ADMIN

| Réf. | Exigence | Priorité |
|---|---|---|
| F-ADM-01 | Créer, modifier, désactiver un utilisateur (jamais de suppression physique) | M |
| F-ADM-02 | Attribuer plusieurs rôles à un utilisateur | M |
| F-ADM-03 | Gérer les salles, réserves, ateliers et lieux externes | M |
| F-ADM-04 | Paramétrer les catégories, techniques et statuts | M |
| F-ADM-05 | Paramétrer la devise (XOF par défaut) et la numérotation ; la fiscalité (désactivée par défaut) et les mentions légales (en attente de confirmation) sont validées par la direction | M |
| F-ADM-06 | Consulter l'état des sauvegardes et lancer une sauvegarde manuelle | M |
| F-ADM-07 | Restaurer une sauvegarde (procédure guidée, réservée à l'administrateur) | M |
| F-ADM-08 | Consulter le journal d'audit avec filtres (utilisateur, entité, date) | M |
| F-ADM-09 | Gérer les séquences de numérotation (inventaire, factures, avoirs) | M |
| F-ADM-10 | Exporter l'inventaire complet (CSV + PDF) | S |

## 4. HOUKAMI STUDIO — Artistes

| Réf. | Exigence | Priorité |
|---|---|---|
| F-STU-01 | Créer une fiche artiste : nom, prénom, nom d'usage, nationalité, années de naissance/décès | M |
| F-STU-02 | Biographie longue et courte (catalogue / affiche) | M |
| F-STU-03 | Disciplines (peinture, sculpture, photographie…), multiples | M |
| F-STU-04 | Coordonnées : e-mail, téléphone, site, réseaux sociaux, adresse | M |
| F-STU-05 | CV artistique structuré (formations, résidences, prix, expositions) | S |
| F-STU-06 | Portrait et documents (contrats, accord de représentation) | M |
| F-STU-07 | Liste des œuvres de l'artiste avec statut et localisation | M |
| F-STU-08 | Historique des collaborations et expositions de l'artiste | M |
| F-STU-09 | Slug public stable pour la page artiste (Phase 4) | S |
| F-STU-10 | Indicateur de complétude de la fiche (champs manquants) | C |

## 5. HOUKAMI STUDIO — Œuvres et inventaire

| Réf. | Exigence | Priorité |
|---|---|---|
| F-ART-01 | Créer une œuvre avec numéro d'inventaire automatique (préfixe `HG` par défaut, format `XX-AAAA-NNNN`) | M |
| F-ART-02 | Renseigner titre, artiste, année, technique, support, dimensions, signature, édition | M |
| F-ART-03 | Rattacher plusieurs photographies (vue générale, détail, signature, encadrement) avec ordre et légende | M |
| F-ART-04 | Description interne et texte de présentation publique distincts | M |
| F-ART-05 | Prix de vente (XOF par défaut), devise, statut commercial, valeur assurée | M |
| F-ART-06 | Localisation physique précise (site → salle → cimaise/emplacement) | M |
| F-ART-07 | État de conservation courant et constats d'état | M |
| F-ART-08 | Documents rattachés : certificat, facture, contrat, assurance | M |
| F-ART-09 | Historique complet des mouvements et présentations | M |
| F-ART-10 | Interdire la suppression d'une œuvre ayant un historique ; proposer un retrait (`withdrawn`) | M |
| F-ART-11 | Détecter les doublons probables (même artiste + titre + année) | S |
| F-ART-12 | Étiquettes PDF avec QR code par lot | M |
| F-ART-13 | Champs personnalisés par catégorie d'œuvre (ex. sculpture : poids, socle) | C |

## 6. HOUKAMI STUDIO — Mouvements

| Réf. | Exigence | Priorité |
|---|---|---|
| F-MVT-01 | Enregistrer un mouvement : type, date/heure, origine, destination, motif, responsable | M |
| F-MVT-02 | Types : entrée, sortie (prêt), retour, transfert interne, atelier, restauration, photographie, installation, retrait, vente, réservation, contrôle d'inventaire, radiation | M |
| F-MVT-03 | Un mouvement ne peut être ni modifié ni supprimé ; une correction crée un mouvement compensatoire référencé | M |
| F-MVT-04 | Calculer automatiquement la localisation courante à partir du dernier mouvement | M |
| F-MVT-05 | Exiger un constat d'état à la sortie et au retour d'un prêt | S |
| F-MVT-06 | Alerter sur les retours de prêt en retard | M |
| F-MVT-07 | Historique filtrable par œuvre, type, période, responsable | M |
| F-MVT-08 | Export du journal pour un audit externe | S |

## 7. HOUKAMI STUDIO — Conservation et documents

| Réf. | Exigence | Priorité |
|---|---|---|
| F-CON-01 | Créer un constat d'état : date, inspecteur, état global, observations, photos | M |
| F-CON-02 | Suivre les interventions : encadrement, restauration, photographie, avec avant/après | M |
| F-CON-03 | Signaler une œuvre nécessitant une attention (état critique) | M |
| F-DOC-01 | Stocker tout document avec type, date, émetteur, visibilité | M |
| F-DOC-02 | Contrôler le type MIME et la taille ; calculer une empreinte SHA-256 | M |
| F-DOC-03 | Rattacher un document à une ou plusieurs entités (œuvre, artiste, exposition, vente) | M |
| F-DOC-04 | Empêcher l'accès public à un document marqué interne | M |

## 8. HOUKAMI EXPO — Expositions

| Réf. | Exigence | Priorité |
|---|---|---|
| F-EXH-01 | Créer une exposition : titre, type (solo, collective, thématique, rétrospective, itinérante), dates, lieu, commissaire | M |
| F-EXH-02 | Statuts : brouillon → planifiée → en cours → clôturée → archivée | M |
| F-EXH-03 | Sélectionner les œuvres exposées avec prix éventuel spécifique et valeur assurée | M |
| F-EXH-04 | Associer des artistes invités même sans œuvre sélectionnée | S |
| F-EXH-05 | Gérer le vernissage et les événements liés (date, horaire, lieu) | M |
| F-EXH-06 | Générer le dossier de production (liste d'œuvres, checklist, contacts, plan) | M |
| F-EXH-07 | Générer le catalogue PDF et la liste de prix | M |
| F-EXH-08 | Importer/afficher l'affiche et les visuels de communication | M |
| F-EXH-09 | Suivre les réservations et ventes rattachées à l'exposition | M |
| F-EXH-10 | Produire un bilan de fin d'exposition (fréquentation, ventes, retours) | S |
| F-EXH-11 | Conserver l'historique des œuvres présentées par exposition | M |
| F-EXH-12 | Dupliquer une exposition comme modèle | C |

## 9. HOUKAMI EXPO — Exposition permanente

| Réf. | Exigence | Priorité |
|---|---|---|
| F-PER-01 | Gérer les installations : œuvre, emplacement, date d'installation, date de retrait | M |
| F-PER-02 | Une œuvre ne peut être installée qu'à un seul endroit à la fois | M |
| F-PER-03 | Publier « Les œuvres exposées ce mois-ci » à partir des installations actives | M |
| F-PER-04 | Planifier les rotations mensuelles | S |
| F-PER-05 | Historiser toutes les présentations | M |
| F-PER-06 | Visualiser l'occupation par salle | S |

## 10. HOUKAMI EXPO — Commercial

| Réf. | Exigence | Priorité |
|---|---|---|
| F-COM-01 | Enregistrer une demande d'information (œuvre, client, message, statut) | M |
| F-COM-02 | Créer une réservation avec durée, acompte éventuel et date d'expiration | M |
| F-COM-03 | Une œuvre réservée ne peut pas être vendue à un autre client | M |
| F-COM-04 | Enregistrer une vente : œuvre, client, prix, remise, taux de commission issu d'un accord, date | M |
| F-COM-05 | Générer une facture numérotée séquentiellement, non modifiable après émission | M |
| F-COM-06 | Enregistrer les paiements (espèces, virement, carte, mobile money, chèque) | M |
| F-COM-07 | Calculer le solde d'une facture et son statut | M |
| F-COM-08 | Suivre la commission due à l'artiste selon l'accord applicable (taux, base net/brut, période) | M |
| F-COM-09 | Interdire la vente d'une œuvre déjà vendue ou retirée | M |
| F-COM-10 | Tracer l'historique des prix d'une œuvre | S |
| F-COM-11 | Annuler une vente avec motif et écritures compensatoires | M |
| F-COM-12 | Gérer les accords de commission par artiste ou par contrat (taux, base net/brut, période, document) | M |
| F-COM-13 | Émettre un avoir numéroté pour corriger une facture, sans modifier la facture d'origine | M |
| F-COM-14 | Configurer la fiscalité (activation, taux, libellé) sans règle présumée | M |

## 11. HOUKAMI EXPO — Clients et invités

| Réf. | Exigence | Priorité |
|---|---|---|
| F-CLI-01 | Fiche client/partenaire : particulier ou organisation, coordonnées, type | M |
| F-CLI-02 | Historique des demandes, réservations, achats et invitations | M |
| F-CLI-03 | Étiquettes : collectionneur, journaliste, institution, partenaire | S |
| F-CLI-04 | Gérer les invités d'un événement : invitation, RSVP, présence | M |
| F-CLI-05 | Importer une liste d'invités (CSV) | S |
| F-CLI-06 | Générer les invitations PDF | S |

## 12. HOUKAMI VISITOR

| Réf. | Exigence | Priorité |
|---|---|---|
| F-VIS-01 | Portail captif affichant l'exposition en cours, sans Internet | M |
| F-VIS-02 | Catalogue local : œuvres publiées, artistes, prix autorisés | M |
| F-VIS-03 | QR code par œuvre menant à une fiche publique stable | M |
| F-VIS-04 | Livre d'or : nom facultatif, message, appréciation, œuvre préférée | M |
| F-VIS-05 | Modération obligatoire avant publication d'un message | M |
| F-VIS-06 | Limitation anti-spam (débit par adresse, champ piège) | M |
| F-VIS-07 | Affichage des messages approuvés sur le portail | S |
| F-VIS-08 | Demande de renseignement sur une œuvre depuis la fiche publique | S |
| F-VIS-09 | Fonctionnement sur téléphone sans installation d'application | M |

## 13. Publication externe (Phase 4)

| Réf. | Exigence | Priorité |
|---|---|---|
| F-PUB-01 | Marquer chaque entité `unpublished`, `draft`, `published` ou `archivé` | M |
| F-PUB-02 | Valider humainement avant publication | M |
| F-PUB-03 | Publier via une projection séparée, jamais par accès direct à la base interne | M |
| F-PUB-04 | Retirer une publication à tout moment | M |
| F-PUB-05 | Journaliser chaque publication et son résultat | M |
| F-PUB-06 | Fonctionner en différé si Internet est indisponible (file d'attente) | M |

## 14. Rapports et archives

| Réf. | Exigence | Priorité |
|---|---|---|
| F-RPT-01 | Tableau de bord : œuvres, valeur d'inventaire, expositions en cours, ventes du mois | M |
| F-RPT-02 | Rapport d'activité annuel (PDF) | S |
| F-RPT-03 | Statistiques de fréquentation et retours du livre d'or | S |
| F-RPT-04 | Archive institutionnelle : expositions, artistes accueillis, publications | M |
| F-RPT-05 | Analyse des ventes par artiste, période, type d'œuvre | S |

## 15. Règles de gestion transverses

| Réf. | Règle |
|---|---|
| RG-01 | Aucune suppression physique d'une œuvre, d'un artiste, d'une vente ou d'un mouvement. On utilise un statut de retrait ou une écriture compensatoire. |
| RG-02 | Le numéro d'inventaire est unique, définitif et non réutilisable. |
| RG-03 | Le slug public d'une œuvre ne change jamais ; un changement crée une redirection. |
| RG-04 | Un mouvement est append-only : ni `UPDATE` ni `DELETE` en base. |
| RG-05 | La localisation courante d'une œuvre est dérivée du dernier mouvement valide. |
| RG-06 | Une œuvre ne peut être installée qu'à un seul emplacement à la fois. |
| RG-07 | Une œuvre vendue ne peut plus être réservée ni revendue ; elle sort de l'inventaire disponible. |
| RG-08 | Une facture émise est immuable ; une correction passe par un avoir. |
| RG-09 | Les montants sont stockés en unités minimales de la devise (XOF : francs, exposant 0), jamais en flottants. |
| RG-10 | Les dates sont stockées en UTC et affichées en heure locale de la galerie (`Africa/Abidjan`). |
| RG-11 | Une donnée interne n'est jamais accessible sans authentification. |
| RG-12 | La publication externe exige un statut `published` **et** une validation humaine. |
| RG-13 | Les documents internes (contrats, factures) ne sont jamais publics. |
| RG-14 | Les messages du livre d'or sont invisibles jusqu'à approbation. |
| RG-15 | Toute action sensible (vente, remise, suppression logique, publication) est auditée. |
| RG-16 | Aucune règle fiscale ni mention légale n'est présumée : les paramètres restent vides ou désactivés jusqu'à validation. |
| RG-17 | Les commissions sont paramétrées par accord (artiste ou contrat) et figées dans la vente au moment de sa confirmation. |
| RG-18 | Un avoir corrige une facture sans modifier la facture d'origine. |

## 16. Critères de recette (extraits)

### CU-01 — Création d'une œuvre
```gherkin
Étant donné un régisseur authentifié
Quand il crée une œuvre avec un artiste, un titre et une année
Alors un numéro d'inventaire unique HG-AAAA-NNNN est attribué
Et un slug public stable est généré
Et l'œuvre apparaît dans l'inventaire avec le statut « non à la vente »
Et une entrée d'audit est créée
```

### CU-02 — Prêt sortant et retour
```gherkin
Étant donné une œuvre localisée en salle 1
Quand le régisseur enregistre une sortie vers un musée partenaire
Alors un mouvement « sortie » est créé avec la destination et la date de retour prévue
Et la localisation courante devient « externe »
Et l'œuvre ne peut pas être vendue pendant le prêt
Quand le retour est enregistré
Alors un mouvement « retour » est ajouté, l'historique reste intact
Et la localisation redevient celle de la galerie
```

### CU-03 — Vente et facture
```gherkin
Étant donné une œuvre disponible au prix de 500 000 XOF
Quand le commercial enregistre une vente avec un acompte de 200 000 XOF
Alors une facture numérotée est émise pour le prix net de 500 000 XOF
Et l'acompte est enregistré comme paiement
Et la facture passe au statut « partiellement payée »
Et le solde restant (300 000 XOF) est calculé automatiquement
Et l'œuvre passe au statut « vendue »
Et la réservation éventuelle est clôturée
```

### CU-04 — Publication contrôlée
```gherkin
Étant donné une œuvre marquée « interne »
Quand un utilisateur tente de la publier
Alors la publication est refusée
Étant donné une œuvre marquée « publiable » et validée par la direction
Quand la publication est lancée
Alors seuls le titre, l'artiste, la technique, les photos publiques et le prix autorisé sont exposés
Et aucun champ interne (prix d'achat, client, notes) n'est transmis
```

### CU-05 — Livre d'or
```gherkin
Étant donné un visiteur sur le portail captif
Quand il soumet un message
Alors le message est enregistré avec le statut « en attente »
Et il n'est pas visible publiquement
Quand l'accueil l'approuve
Alors il devient visible sur le portail
```

### CU-06 — QR code stable
```gherkin
Étant donné une œuvre dont le QR code a été imprimé
Quand l'œuvre change d'exposition ou de salle
Alors le QR code continue de pointer vers la même fiche publique
Et la fiche affiche la nouvelle exposition courante
```

### CU-07 — Restauration
```gherkin
Étant donné une sauvegarde datée de la veille
Quand l'administrateur restaure cette sauvegarde sur un environnement de test
Alors les données et les médias sont cohérents
Et le journal d'audit confirme la restauration
```

### CU-08 — Commission paramétrée
```gherkin
Étant donné un accord de commission de 40 % sur le net pour un artiste
Quand une vente de 500 000 XOF avec une remise de 50 000 XOF est confirmée
Alors le net est de 450 000 XOF
Et la commission est de 180 000 XOF
Et le taux et l'accord sont figés dans la vente
```

### CU-09 — Avoir
```gherkin
Étant donné une facture émise
Quand la direction émet un avoir
Alors un document AV-AAAA-NNNN est créé
Et la facture d'origine reste inchangée
Et l'avoir est append-only
```

## 17. Traçabilité phases / exigences

| Phase | Modules | Exigences |
|---|---|---|
| 1 — Socle | Admin, Studio | F-SYS, F-ADM, F-STU, F-ART, F-MVT, F-CON, F-DOC |
| 2 — Expositions & ventes | Expo | F-EXH, F-PER, F-COM, F-CLI |
| 3 — Visiteurs | Visitor | F-VIS, F-CLI (invités) |
| 4 — Visibilité | Publication | F-PUB |
| 5 — Pilotage | Rapports | F-RPT |
