# 03 — Workflows métier

Chaque workflow décrit les étapes, les acteurs, les contrôles et les invariants. Les workflows sont la référence d'implémentation des services métier.

---

## W1 — Cycle de vie d'une œuvre

### W1.1 Cycle physique

```mermaid
stateDiagram-v2
    [*] --> Entree: réception / création
    Entree --> Reserve: rangement
    Reserve --> Installee: installation (permanente ou expo)
    Installee --> Reserve: retrait
    Installee --> Pret: sortie pour exposition externe
    Reserve --> Pret: sortie
    Pret --> Reserve: retour
    Reserve --> Atelier: encadrement / restauration
    Atelier --> Reserve: retour d'atelier
    Reserve --> Sortie: vente / radiation
    Sortie --> [*]
```

**Règles**
- L'entrée crée un mouvement `entry` et attribue le numéro d'inventaire.
- La localisation courante est **toujours** le `to_location_id` du dernier mouvement.
- Une œuvre en prêt ou en atelier n'est pas installable et n'est pas vendable.
- La sortie définitive (`sale` ou `write_off`) est irréversible ; elle conserve tout l'historique.

### W1.2 Cycle commercial

```mermaid
stateDiagram-v2
    [*] --> non_a_vendre
    non_a_vendre --> disponible: mise en vente
    disponible --> reservee: réservation confirmée
    reservee --> disponible: expiration / annulation
    reservee --> vendue: conversion en vente
    disponible --> vendue: vente directe
    disponible --> retiree: retrait
    reservee --> retiree: retrait
    vendue --> [*]
    retiree --> [*]
```

**Règles**
- `vendue` est terminal : aucune réactivation (une annulation exceptionnelle de vente crée une écriture compensatoire, conserve l'historique complet de la vente initiale et remet l'œuvre en `disponible` uniquement par décision de la direction).
- Une réservation active bloque la vente à un autre client.
- Le statut commercial ne dépend **pas** de la localisation : une œuvre en prêt peut rester `disponible` mais non livrable.

---

## W2 — Enregistrement d'un mouvement

```mermaid
sequenceDiagram
    actor R as Régisseur
    participant UI
    participant API
    participant DB
    R->>UI: Choisit l'œuvre et le type de mouvement
    UI->>API: GET /artworks/:id/context
    API-->>UI: Localisation courante, statut, prêts actifs
    R->>UI: Renseigne destination, motif, date, responsable
    UI->>API: POST /artworks/:id/movements
    API->>API: Valide les règles (type, destination, prêt, statut)
    API->>DB: BEGIN
    API->>DB: INSERT artwork_movements
    API->>DB: UPDATE artworks.current_location_id
    API->>DB: INSERT audit_log
    API->>DB: COMMIT
    API-->>UI: Mouvement créé + nouvelle localisation
```

**Contrôles**
1. Type autorisé pour l'état courant (ex. `loan_return` exige un prêt actif).
2. Destination obligatoire pour `transfer`, `loan_out`, `workshop_out`.
3. Date non antérieure au dernier mouvement de l'œuvre (sauf correction explicite).
4. Constat d'état requis à la sortie et au retour d'un prêt (paramétrable).
5. Un mouvement erroné se corrige par un mouvement inverse référencé (`correction_of_id`), jamais par modification.

**Invariant** : `artworks.current_location_id` = `to_location_id` du dernier mouvement par `occurred_at`, recalculable à tout moment.

---

## W3 — Vente et facturation

```mermaid
sequenceDiagram
    actor C as Commercial
    actor D as Direction
    participant API
    participant DB
    C->>API: Crée une demande / réservation
    API->>DB: Vérifie disponibilité (index unique)
    C->>API: Enregistre la vente (prix, remise, client)
    alt remise > seuil
        API->>D: Demande de validation
        D-->>API: Approuve
    end
    API->>DB: BEGIN
    API->>DB: INSERT sales (confirmed)
    API->>DB: UPDATE artworks (sold)
    API->>DB: INSERT invoice (issued, numéro séquentiel)
    API->>DB: INSERT invoice_lines
    API->>DB: INSERT commission_entries
    API->>DB: INSERT movement (sale)
    API->>DB: INSERT audit_log
    API->>DB: COMMIT
    C->>API: Enregistre un paiement
    API->>DB: INSERT payment + recalcul statut facture
```

**Règles**
- Prix saisi en unités entières (XOF, exposant 0) ; remise ≤ prix ; la commission suit l'accord applicable (base `net` ou `gross`, taux, période) et ne peut excéder sa base.
- Le taux et l'accord de commission sont **figés** dans la vente à la confirmation.
- La facture est émise dans la même transaction que la vente : pas de vente sans facture. **Prérequis** : les champs légaux de la galerie (`gallery.legal_name`, `gallery.tax_id`, `gallery.address`) doivent être renseignés (Q-002) ; sinon l'émission est bloquée.
- Numérotation séquentielle par année, sans trou, verrouillée (`SELECT … FOR UPDATE`).
- Une facture émise est immuable ; la correction se fait par un **avoir** numéroté (`AV-AAAA-NNNN`), la facture d'origine restant inchangée.
- Une vente confirmée ne peut être annulée que par la direction, avec motif.
- Le solde et le statut de la facture sont recalculés après chaque paiement.

**Cas limites**
- Œuvre réservée : la vente convertit la réservation (`converted`).
- Acompte déjà versé : il devient un paiement rattaché à la facture.
- Vente à un client non fiché : création de la fiche partenaire dans la même transaction.

---

## W4 — Prêt d'œuvre

```mermaid
stateDiagram-v2
    [*] --> planifie: dossier de prêt
    planifie --> actif: sortie + constat
    actif --> en_retard: date dépassée
    en_retard --> retourne: retour + constat
    actif --> retourne: retour + constat
    planifie --> annule: annulation
    retourne --> [*]
    annule --> [*]
```

**Étapes**
1. Création du prêt : partenaire, dates, valeur assurée, transport, conditions.
2. Validation par la direction (sauf prêt interne).
3. Sortie : mouvement `loan_out`, constat d'état, documents (contrat, assurance).
4. Suivi : alerte automatique à J-7 et à la date d'échéance.
5. Retour : mouvement `loan_return`, constat de retour, comparaison photo avant/après.
6. Clôture : statut `returned`, archivage du dossier.

**Règles**
- Pas de sortie sans constat d'état ni contrat signé (paramétrable).
- Un prêt en retard apparaît sur le tableau de bord.
- Les prêts entrants suivent le même modèle avec `direction = in`.

---

## W5 — Production d'une exposition

```mermaid
flowchart LR
    A[Brouillon] --> B[Planifiée]
    B --> C[En cours]
    C --> D[Clôturée]
    D --> E[Archivée]
    B -->|annulation| E
```

**Checklist de production (dossier)**

| Étape | Livrable | Responsable |
|---|---|---|
| Concept | Note d'intention, titre, commissaire | Responsable artistique |
| Sélection | Liste des œuvres, prêts nécessaires | Responsable artistique + Régisseur |
| Logistique | Transport, assurance, planning d'accrochage | Régisseur |
| Communication | Affiche, carton, communiqué, visuels | Communication |
| Catalogue | PDF (textes, notices, prix) | Communication + Direction |
| Vernissage | Liste d'invités, RSVP, plan de salle | Accueil |
| Exploitation | Ventes, réservations, livre d'or | Commercial + Accueil |
| Bilan | Fréquentation, ventes, retours, photos | Direction |

**Règles**
- Une exposition `running` verrouille ses œuvres installées (pas de sortie sans retrait préalable).
- La clôture exige : retrait de toutes les œuvres, bilan saisi, catalogue archivé.
- L'archivage est irréversible et conserve tous les documents.

---

## W6 — Publication externe

```mermaid
sequenceDiagram
    participant U as Communication
    participant API
    participant DB
    participant W as Worker
    participant P as Site public
    U->>API: Marque `draft` + demande publication
    API->>DB: Vérifie publication_status et champs obligatoires
    API->>DB: INSERT publication_outbox (pending)
    Note over U,API: La Direction valide
    API->>DB: UPDATE outbox (validated)
    W->>DB: Récupère les événements validés
    W->>W: Construit la projection (allowlist de champs)
    W->>P: Envoi HTTPS signé
    P-->>W: 200 OK
    W->>DB: UPDATE outbox (sent)
```

**Règles**
- Quatre états de publication : `unpublished` (jamais publié), `draft` (brouillon interne), `published` (publié, visible sur site public), `archivé` (historique, conservation uniquement).
- La projection ne contient **que** : titre, artiste, année, technique, dimensions, description publique, photos publiques, prix si autorisé, exposition courante.
- Aucun champ interne (prix d'achat, client, notes, documents) ne quitte le LAN.
- En cas de coupure Internet, les événements restent `pending` et sont rejoués automatiquement.
- Le retrait (`unpublish`) est prioritaire et immédiat côté projection.

---

## W7 — Livre d'or

```mermaid
stateDiagram-v2
    [*] --> en_attente: soumission visiteur
    en_attente --> approuve: modération positive
    en_attente --> rejete: spam / contenu inapproprié
    approuve --> retire: retrait a posteriori
    retire --> [*]
    rejete --> [*]
```

**Contrôles**
- Message 10–1000 caractères, nom facultatif, note 1–5 facultative.
- Limitation : 3 messages / heure / adresse (hachée), champ piège anti-robot.
- Modération par l'accueil ou la communication ; motif obligatoire en cas de rejet.
- Aucun message n'est visible avant approbation.
- Conservation : durée à définir (Q-008) ; purge automatique configurable.

---

## W8 — Sauvegarde et restauration

**Sauvegarde quotidienne (02:00)**
1. `pg_dump --format=custom` de la base.
2. Synchronisation incrémentale des médias.
3. Chiffrement et copie vers disque externe (restic).
4. Vérification d'intégrité (`restic check`).
5. Journalisation + indicateur de succès sur le tableau de bord.

**Rétention** : 30 sauvegardes quotidiennes, 12 mensuelles, 1 annuelle.
**RPO** : 24 h. **RTO** : 4 h.
**Test de restauration** : mensuel, sur environnement isolé, avec rapport signé.

**Procédure de restauration**
1. Arrêt des services applicatifs.
2. Restauration de la base dans une base neuve.
3. Restauration des médias.
4. Vérification : nombre d'œuvres, intégrité des documents, dernier mouvement.
5. Redémarrage, contrôle fonctionnel, entrée dans le journal d'audit.

---

## 9. Invariants transverses

| Réf. | Invariant | Vérification |
|---|---|---|
| INV-01 | Une seule localisation courante par œuvre | Trigger + recalcul |
| INV-02 | Un seul prêt actif par œuvre | Index partiel |
| INV-03 | Une seule réservation active par œuvre | Index partiel |
| INV-04 | Une seule vente active par œuvre | Index partiel |
| INV-05 | Une seule installation active par œuvre | Index partiel |
| INV-06 | Facture émise immuable | Trigger |
| INV-07 | Journal des mouvements immuable | Trigger |
| INV-08 | Toute vente a une facture | Contrainte applicative transactionnelle |
| INV-09 | Toute publication est validée | Contrainte applicative + audit |
| INV-10 | Aucune donnée interne dans la projection | Allowlist + tests automatisés |
| INV-11 | La commission ne peut excéder sa base | Contrainte SQL (`commission_xof <= net_xof`, `amount_xof <= base_xof`) |
| INV-12 | Les avoirs sont append-only | Trigger `BEFORE UPDATE OR DELETE` |
