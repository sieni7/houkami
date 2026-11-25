# 02 — Modèle de données

## 1. Conventions

| Sujet | Règle |
|---|---|
| Clés primaires | `id` de type `text`, **ULID** généré côté application (triable, opaque, sans fuite de volume) |
| Identifiants lisibles | Numéro d'inventaire `HG-AAAA-NNNN`, numéro de facture `FA-AAAA-NNNN` |
| Slugs publics | `text` unique, stable, en minuscules sans accents ; redirections conservées |
| Dates | `timestamptz` en UTC ; affichage `Africa/Lusaka` (UTC+2) |
| Montants | `bigint` en unités mineures + code devise `char(3)` ; jamais de `float` |
| Suppression | Logique uniquement (`status`, `withdrawn_at`, `deleted_at`) |
| Audit | Colonnes `created_at`, `created_by`, `updated_at`, `updated_by` sur les entités modifiables |
| Journal | `artwork_movements` et `audit_log` **append-only** (trigger de protection) |
| Concurrence | Colonne `version integer` + verrouillage optimiste sur `artworks`, `exhibitions`, `sales` |
| Texte | `text` (pas de `varchar(n)` arbitraire), contraintes métier explicites |

## 2. Vue d'ensemble

```mermaid
erDiagram
    USERS ||--o{ USER_ROLES : possede
    ROLES ||--o{ USER_ROLES : accorde
    USERS ||--o{ AUDIT_LOG : produit

    ARTISTS ||--o{ ARTWORKS : cree
    ARTISTS ||--o{ EXHIBITION_ARTISTS : participe
    ARTWORKS ||--o{ ARTWORK_MEDIA : illustre
    ARTWORKS ||--o{ ARTWORK_MOVEMENTS : historise
    ARTWORKS ||--o{ CONDITION_REPORTS : constate
    ARTWORKS ||--o{ PRICE_HISTORY : evalue
    ARTWORKS ||--o{ SLUG_REDIRECTS : redirige
    ARTWORKS ||--o{ INSTALLATIONS : expose
    LOCATIONS ||--o{ INSTALLATIONS : accueille
    LOCATIONS ||--o{ ARTWORK_MOVEMENTS : origine
    LOCATIONS ||--o{ ARTWORK_MOVEMENTS : destination

    EXHIBITIONS ||--o{ EXHIBITION_ARTWORKS : selectionne
    EXHIBITIONS ||--o{ EXHIBITION_ARTISTS : invite
    EXHIBITIONS ||--o{ EVENTS : programme
    EXHIBITIONS ||--o{ GUESTBOOK_ENTRIES : recoit
    EVENTS ||--o{ INVITATIONS : convoque
    GUESTS ||--o{ INVITATIONS : repond

    PARTNERS ||--o{ INQUIRIES : demande
    PARTNERS ||--o{ RESERVATIONS : reserve
    PARTNERS ||--o{ SALES : achete
    PARTNERS ||--o{ INVOICES : facture
    PARTNERS ||--o{ LOANS : prete
    ARTWORKS ||--o{ INQUIRIES : concerne
    ARTWORKS ||--o{ RESERVATIONS : concerne
    ARTWORKS ||--o{ SALES : vend
    ARTWORKS ||--o{ LOANS : prete

    SALES ||--|| INVOICES : genere
    INVOICES ||--o{ INVOICE_LINES : detaille
    INVOICES ||--o{ PAYMENTS : regle
    ARTWORKS ||--o{ GUESTBOOK_ENTRIES : cite
```

## 3. Domaines

### 3.1 Identité et accès

**`users`** — comptes internes (jamais supprimés, seulement désactivés).

| Champ | Type | Contraintes |
|---|---|---|
| `id` | text PK | ULID |
| `email` | citext | unique, obligatoire |
| `display_name` | text | obligatoire |
| `password_hash` | text | Argon2id |
| `status` | enum | `active`, `suspended` |
| `last_login_at` | timestamptz | nullable |
| `failed_attempts` | int | défaut 0 |
| `locked_until` | timestamptz | nullable |

**`roles`** — `admin`, `director`, `curator`, `registrar`, `sales`, `communication`, `front_desk`.
**`user_roles`** — `(user_id, role_id)` PK composite.
**`sessions`** — `id`, `user_id`, `token_hash`, `expires_at`, `ip`, `user_agent`, `revoked_at`.

**`audit_log`** — append-only.

| Champ | Type | Notes |
|---|---|---|
| `id` | text PK | ULID |
| `actor_user_id` | text FK | nullable si action système |
| `action` | text | ex. `artwork.update`, `sale.confirm` |
| `entity_type` | text | ex. `artwork` |
| `entity_id` | text | |
| `before` / `after` | jsonb | diff minimal |
| `ip` / `user_agent` | text | |
| `created_at` | timestamptz | |

### 3.2 Lieux

**`locations`**

| Champ | Type | Notes |
|---|---|---|
| `id` | text PK | |
| `code` | text | unique, ex. `S1-C03` |
| `name` | text | ex. « Salle 1 — cimaise 3 » |
| `type` | enum | `room`, `reserve`, `workshop`, `external`, `transit` |
| `parent_id` | text FK | hiérarchie site → salle → emplacement |
| `address` | text | pour les lieux externes |
| `is_active` | boolean | |

### 3.3 Artistes

**`artists`**

| Champ | Type | Notes |
|---|---|---|
| `id` | text PK | |
| `slug` | text | unique, stable |
| `first_name`, `last_name`, `display_name` | text | `display_name` obligatoire |
| `birth_year`, `death_year` | int | contrôles de cohérence |
| `nationality` | text | |
| `biography_short` | text | ≤ 600 caractères (catalogue) |
| `biography_long` | text | |
| `disciplines` | text[] | |
| `email`, `phone`, `website` | text | |
| `address` | text | |
| `social_links` | jsonb | |
| `representation_status` | enum | `represented`, `guest`, `former` |
| `status` | enum | `active`, `archived` |

**`artist_cv_entries`** — `artist_id`, `kind` (`education`, `residency`, `award`, `exhibition`), `year`, `title`, `institution`, `location`, `sort_order`.

### 3.4 Œuvres

**`artworks`**

| Champ | Type | Notes |
|---|---|---|
| `id` | text PK | ULID |
| `inventory_number` | text | unique, définitif |
| `slug` | text | unique, stable |
| `title` | text | obligatoire |
| `artist_id` | text FK | nullable (artiste inconnu / anonyme) |
| `creation_year` | int | nullable si inconnue |
| `technique` | text | |
| `support` | text | |
| `dimensions` | jsonb | `{height_cm, width_cm, depth_cm, diameter_cm}` |
| `edition_info` | text | ex. « 3/8 » |
| `signature_info` | text | |
| `category` | text | peinture, sculpture, photographie… |
| `description_internal` | text | jamais public |
| `description_public` | text | |
| `price_cents` | bigint | ≥ 0 |
| `currency` | char(3) | |
| `price_visible_public` | boolean | autorise l'affichage du prix |
| `commercial_status` | enum | `not_for_sale`, `available`, `reserved`, `sold`, `withdrawn` |
| `insured_value_cents` | bigint | |
| `condition_state` | enum | `good`, `fair`, `poor`, `critical`, `unknown` |
| `current_location_id` | text FK | **dérivé**, maintenu par trigger/service |
| `publication_status` | enum | `internal`, `publishable`, `public`, `unpublished` |
| `published_at` | timestamptz | |
| `withdrawn_at` | timestamptz | |
| `version` | int | verrouillage optimiste |

**`artwork_media`** — `artwork_id`, `document_id`, `role` (`general`, `detail`, `signature`, `frame`, `condition`), `caption`, `sort_order`, `is_public`.

**`price_history`** — `artwork_id`, `price_cents`, `currency`, `reason`, `effective_at`, `created_by`.

**`slug_redirects`** — `entity_type`, `old_slug`, `new_slug`, `created_at`.

### 3.5 Mouvements et conservation

**`artwork_movements`** — append-only.

| Champ | Type | Notes |
|---|---|---|
| `id` | text PK | |
| `artwork_id` | text FK | |
| `type` | enum | voir ci-dessous |
| `occurred_at` | timestamptz | |
| `from_location_id` | text FK | nullable |
| `to_location_id` | text FK | nullable |
| `partner_id` | text FK | prêt, vente, atelier externe |
| `responsible_user_id` | text FK | |
| `reason` | text | |
| `expected_return_at` | timestamptz | pour les sorties |
| `correction_of_id` | text FK | auto-référence |
| `notes` | text | |
| `created_at` | timestamptz | |

Types : `entry`, `loan_out`, `loan_return`, `transfer`, `workshop_out`, `workshop_return`, `restoration`, `photography`, `exhibition_install`, `exhibition_remove`, `sale`, `reservation`, `inventory_check`, `write_off`.

**`condition_reports`** — `artwork_id`, `movement_id` (nullable), `inspected_at`, `inspector`, `overall_state`, `notes` ; photos et pièces jointes via `document_links`.

**`loans`** — `artwork_id`, `partner_id`, `direction` (`out`, `in`), `starts_at`, `expected_return_at`, `returned_at`, `status` (`planned`, `active`, `returned`, `overdue`, `cancelled`), `insurance_value_cents`, `transport_notes`.

### 3.6 Documents

**`documents`** — stockage polymorphe.

| Champ | Type | Notes |
|---|---|---|
| `id` | text PK | |
| `kind` | enum | `certificate`, `invoice`, `contract`, `condition_report`, `press`, `photo`, `catalogue`, `other` |
| `title` | text | |
| `filename` | text | nom d'origine |
| `mime_type` | text | liste blanche |
| `size_bytes` | bigint | |
| `sha256` | char(64) | déduplication |
| `storage_path` | text | chemin relatif, jamais exposé |
| `visibility` | enum | `internal`, `public` |
| `issued_at` | date | |
| `issuer` | text | |

**`document_links`** — `document_id`, `entity_type`, `entity_id` (index sur `(entity_type, entity_id)`).

### 3.7 Expositions

**`exhibitions`**

| Champ | Type | Notes |
|---|---|---|
| `id`, `slug`, `title` | | slug unique |
| `type` | enum | `solo`, `collective`, `thematic`, `retrospective`, `touring` |
| `status` | enum | `draft`, `planned`, `running`, `closed`, `archived` |
| `starts_on`, `ends_on` | date | `ends_on >= starts_on` |
| `opening_at` | timestamptz | vernissage |
| `location_id` | text FK | |
| `curator` | text | |
| `summary_short`, `summary_long` | text | |
| `poster_document_id` | text FK | |
| `publication_status` | enum | |
| `version` | int | |

**`exhibition_artists`** — `exhibition_id`, `artist_id`, `role` (`exhibitor`, `invited`, `curator`), `sort_order`.

**`exhibition_artworks`** — `exhibition_id`, `artwork_id`, `price_override_cents`, `insurance_value_cents`, `status` (`selected`, `delivered`, `installed`, `removed`, `returned`), `position_note`, PK composite.

**`installations`** — `artwork_id`, `location_id`, `exhibition_id` (nullable), `installed_at`, `removed_at`, `installed_by`.

> Contrainte : index partiel unique `(artwork_id) WHERE removed_at IS NULL` → une seule installation active par œuvre.

**`events`** — `exhibition_id`, `type` (`opening`, `talk`, `workshop`, `visit`), `title`, `starts_at`, `ends_at`, `location_id`, `capacity`.

### 3.8 Commercial

**`partners`** — clients, collectionneurs, institutions, fournisseurs.

| Champ | Type | Notes |
|---|---|---|
| `id`, `slug` | | |
| `kind` | enum | `individual`, `organization` |
| `display_name` | text | |
| `first_name`, `last_name` | text | si particulier |
| `email`, `phone`, `address` | text | |
| `tags` | text[] | `collector`, `press`, `institution`, `partner` |
| `notes_internal` | text | jamais public |
| `status` | enum | `active`, `archived` |

**`inquiries`** — `artwork_id`, `partner_id` (nullable), `contact_name`, `contact_email`, `message`, `status` (`new`, `contacted`, `closed`), `source` (`portal`, `qr`, `manual`).

**`reservations`** — `artwork_id`, `partner_id`, `status` (`pending`, `confirmed`, `expired`, `cancelled`, `converted`), `reserved_at`, `expires_at`, `deposit_cents`, `notes`.

> Index partiel unique : une seule réservation active par œuvre.

**`sales`** — `artwork_id`, `partner_id`, `exhibition_id` (nullable), `status` (`draft`, `confirmed`, `cancelled`), `sold_at`, `price_cents`, `discount_cents`, `commission_rate`, `commission_cents`, `currency`, `notes`, `version`.

> Index partiel unique : une seule vente non annulée par œuvre.

**`invoices`** — `number` unique, `sale_id`, `partner_id`, `status` (`draft`, `issued`, `partially_paid`, `paid`, `void`), `issued_at`, `due_at`, `currency`, `total_cents`, `legal_mentions`, `pdf_document_id`.

**`invoice_lines`** — `invoice_id`, `label`, `quantity`, `unit_price_cents`, `total_cents`, `sort_order`.

**`payments`** — `invoice_id`, `amount_cents`, `currency`, `method`, `paid_at`, `reference`, `recorded_by`.

**`commission_entries`** — `sale_id`, `artist_id`, `rate`, `amount_cents`, `status` (`due`, `paid`), `paid_at`.

### 3.9 Visiteurs

**`guests`** — `display_name`, `email`, `phone`, `organization`, `tags`, `notes`.

**`invitations`** — `event_id`, `guest_id`, `status` (`invited`, `accepted`, `declined`, `maybe`, `attended`), `plus_ones`, `sent_at`, `checked_in_at`.

**`guestbook_entries`**

| Champ | Type | Notes |
|---|---|---|
| `id` | text PK | |
| `author_name` | text | facultatif |
| `message` | text | 10–1000 caractères |
| `rating` | int | 1–5, nullable |
| `favorite_artwork_id` | text FK | nullable |
| `exhibition_id` | text FK | nullable |
| `status` | enum | `pending`, `approved`, `rejected` |
| `moderated_by`, `moderated_at` | | |
| `ip_hash` | text | pseudonymisé, anti-spam |
| `created_at` | timestamptz | |

### 3.10 Publication

**`publication_outbox`** — `entity_type`, `entity_id`, `action` (`publish`, `unpublish`), `payload` jsonb, `status` (`pending`, `validated`, `sent`, `failed`), `attempts`, `last_error`, `created_at`, `processed_at`.

**Schéma `pub`** (projection) — tables en lecture seule, alimentées par un worker : `pub.artworks`, `pub.artists`, `pub.exhibitions`, `pub.events`. Aucune clé étrangère vers le schéma interne.

### 3.11 Paramétrage

**`settings`** — `key` PK, `value` jsonb, `updated_at`, `updated_by`.
Clés prévues : `gallery.name`, `gallery.address`, `gallery.legal_mentions`, `currency.default`, `timezone`, `inventory.prefix`, `publication.enabled`.

**`counters`** — `scope` (`inventory`, `invoice`), `year`, `last_value`, PK `(scope, year)` ; incrément transactionnel avec `SELECT … FOR UPDATE`.

## 4. Index principaux

| Table | Index | Raison |
|---|---|---|
| `artworks` | `(artist_id)`, `(commercial_status)`, `(current_location_id)`, `(publication_status)` | Filtres fréquents |
| `artworks` | GIN sur `to_tsvector('french', title || description_public)` | Recherche plein texte |
| `artwork_movements` | `(artwork_id, occurred_at DESC)` | Dernier mouvement |
| `exhibition_artworks` | `(exhibition_id)`, `(artwork_id)` | Sélections |
| `installations` | unique partiel `(artwork_id) WHERE removed_at IS NULL` | Une installation active |
| `reservations` | unique partiel `(artwork_id) WHERE status IN ('pending','confirmed')` | Pas de double réservation |
| `sales` | unique partiel `(artwork_id) WHERE status <> 'cancelled'` | Pas de double vente |
| `invoices` | `(number)` unique, `(partner_id)` | Recherche |
| `guestbook_entries` | `(status, created_at DESC)` | Modération |
| `audit_log` | `(entity_type, entity_id, created_at DESC)` | Historique |

## 5. Invariants garantis en base

1. `inventory_number` et `slug` uniques ; formats vérifiés par `CHECK`.
2. `ends_on >= starts_on` pour les expositions.
3. `price_cents >= 0`, `discount_cents <= price_cents`.
4. Un mouvement ne peut être mis à jour ou supprimé (trigger `BEFORE UPDATE OR DELETE` → exception).
5. `audit_log` idem.
6. Une seule installation active par œuvre (index partiel).
7. Une seule réservation active et une seule vente active par œuvre (index partiels).
8. `invoice.number` immuable après passage en `issued` (trigger).
9. Toute ligne de facture appartient à une facture en `draft` pour être modifiable.

## 6. Dérivations

| Donnée dérivée | Source | Mécanisme |
|---|---|---|
| `artworks.current_location_id` | dernier mouvement `to_location_id` | trigger après insertion de mouvement |
| `artworks.commercial_status` | mouvements + réservations + ventes | service métier transactionnel |
| `invoices.status` | somme des paiements vs total | recalcul après paiement |
| `loans.status` | dates + mouvements de retour | tâche planifiée quotidienne |
| `pub.*` | entités validées | worker outbox |

## 7. Reprise de données (à préciser — Q-003/Q-004)

Procédure prévue :

1. Modèles CSV versionnés (`import/artists.csv`, `import/artworks.csv`, `import/locations.csv`).
2. Validation ligne par ligne avec rapport d'erreurs (aucun import partiel silencieux).
3. Import en transaction, génération des numéros d'inventaire manquants.
4. Rapport de rapprochement (lignes lues / créées / rejetées).
5. Import des médias avec calcul SHA-256 et détection des doublons.
