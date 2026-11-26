# 02 — Modèle de données

## 1. Conventions

| Sujet | Règle |
|---|---|
| Clés primaires | `id` de type `text`, **ULID** généré côté application (triable, opaque, sans fuite de volume) |
| Identifiants lisibles | Numéro d'inventaire `HG-AAAA-NNNN`, facture `FA-AAAA-NNNN`, avoir `AV-AAAA-NNNN` |
| Slugs publics | `text` unique, stable, en minuscules sans accents ; redirections conservées |
| Dates | `timestamptz` en UTC ; affichage `Africa/Abidjan` (UTC+0) |
| Montants | `bigint` en **unités minimales de la devise** + code `char(3)` ; jamais de `float` |
| Devise | `XOF` par défaut, **exposant 0** (1 XOF = 1 unité, pas de centime) ; paramètre `currency.exponent` |
| Nommage monétaire | Suffixe `_minor` (ex. `price_minor`) pour éviter toute ambiguïté avec les « centimes » |
| Suppression | Logique uniquement (`status`, `withdrawn_at`, `deleted_at`) |
| Audit | Colonnes `created_at`, `created_by`, `updated_at`, `updated_by` sur les entités modifiables |
| Journal | `artwork_movements`, `audit_log` et `credit_notes` **append-only** (trigger de protection) |
| Concurrence | Colonne `version integer` + verrouillage optimiste sur `artworks`, `exhibitions`, `sales` |
| Texte | `text` (pas de `varchar(n)` arbitraire), contraintes métier explicites |

### 1.1 Devise et fiscalité

- La devise par défaut est **XOF** (franc CFA), sans subdivision : `currency.exponent = 0`.
- Un montant `100 000` en base signifie **100 000 XOF**, jamais 1 000,00 XOF.
- La fiscalité n'est **pas présumée** : `tax.enabled = false`, `tax.rate = 0`, `tax.label = ""` par défaut.
- Les factures portent `subtotal_minor`, `tax_rate`, `tax_minor`, `tax_label` et `total_minor` ; le taux est figé à l'émission.
- Aucune règle fiscale ivoirienne n'est codée en dur : le régime applicable reste à confirmer (Q-011).

## 2. Vue d'ensemble

```mermaid
erDiagram
    USERS ||--o{ USER_ROLES : possede
    ROLES ||--o{ USER_ROLES : accorde
    USERS ||--o{ AUDIT_LOG : produit

    ARTISTS ||--o{ ARTWORKS : cree
    ARTISTS ||--o{ EXHIBITION_ARTISTS : participe
    ARTISTS ||--o{ COMMISSION_AGREEMENTS : negocie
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
    GUESTS }o--o| PARTNERS : lie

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
    COMMISSION_AGREEMENTS ||--o{ SALES : applique
    INVOICES ||--o{ INVOICE_LINES : detaille
    INVOICES ||--o{ PAYMENTS : regle
    INVOICES ||--o{ CREDIT_NOTES : corrige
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
| `before_data` / `after_data` | jsonb | diff minimal |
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
| `publication_status` | enum | `internal`, `publishable`, `public`, `unpublished` |
| `published_at` | timestamptz | |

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
| `price_minor` | bigint | ≥ 0, en unités minimales |
| `currency` | char(3) | `XOF` par défaut |
| `price_visible_public` | boolean | autorise l'affichage du prix |
| `commercial_status` | enum | `not_for_sale`, `available`, `reserved`, `sold`, `withdrawn` |
| `insured_value_minor` | bigint | |
| `condition_state` | enum | `good`, `fair`, `poor`, `critical`, `unknown` |
| `current_location_id` | text FK | **dérivé**, maintenu par trigger/service |
| `publication_status` | enum | `internal`, `publishable`, `public`, `unpublished` |
| `published_at` | timestamptz | |
| `withdrawn_at` | timestamptz | |
| `version` | int | verrouillage optimiste |

**`artwork_media`** — `artwork_id`, `document_id`, `role` (`general`, `detail`, `signature`, `frame`, `condition`), `caption`, `sort_order`, `is_public`.

**`price_history`** — `artwork_id`, `price_minor`, `currency`, `reason`, `effective_at`, `created_by`.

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
| `expected_return_at` | timestamptz | pour les sorties ; instantané, la référence reste `loans` |
| `correction_of_id` | text FK | auto-référence |
| `notes` | text | |
| `created_at` | timestamptz | |

Types : `entry`, `loan_out`, `loan_return`, `transfer`, `workshop_out`, `workshop_return`, `restoration`, `photography`, `exhibition_install`, `exhibition_remove`, `sale`, `reservation`, `inventory_check`, `write_off`.

**`condition_reports`** — `artwork_id`, `movement_id` (nullable), `inspected_at`, `inspector`, `overall_state`, `notes` ; photos et pièces jointes via `document_links`.

**`loans`** — `artwork_id`, `partner_id`, `direction` (`out`, `in`), `starts_at`, `expected_return_at`, `returned_at`, `status` (`planned`, `active`, `returned`, `overdue`, `cancelled`), `insurance_value_minor`, `transport_notes`.

> Source de vérité du prêt : la table `loans`. Les mouvements `loan_out` / `loan_return` constatent les déplacements physiques ; `expected_return_at` y est un instantané.

### 3.6 Documents

**`documents`** — stockage polymorphe.

| Champ | Type | Notes |
|---|---|---|
| `id` | text PK | |
| `kind` | enum | `certificate`, `invoice`, `credit_note`, `contract`, `condition_report`, `press`, `photo`, `catalogue`, `other` |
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

**`exhibition_artworks`** — `exhibition_id`, `artwork_id`, `price_override_minor`, `insurance_value_minor`, `status` (`selected`, `delivered`, `returned`), `position_note`, PK composite.

> `exhibition_artworks.status` suit la logistique de l'exposition. L'occupation physique réelle est portée exclusivement par `installations` (source unique de vérité pour « où est l'œuvre »).

**`installations`** — `artwork_id`, `location_id`, `exhibition_id` (nullable), `installed_at`, `removed_at`, `installed_by`.

> Contrainte : index partiel unique `(artwork_id) WHERE removed_at IS NULL` → une seule installation active par œuvre.

**`events`** — `exhibition_id`, `type` (`opening`, `talk`, `workshop`, `visit`), `title`, `starts_at`, `ends_at`, `location_id`, `capacity`, `publication_status`, `published_at`.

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

**`commission_agreements`** — conditions de commission par artiste ou par contrat.

| Champ | Type | Notes |
|---|---|---|
| `id` | text PK | |
| `artist_id` | text FK | |
| `rate` | numeric(5,4) | 0 à 1 |
| `basis` | enum | `net` (après remise) ou `gross` |
| `valid_from`, `valid_to` | date | période de validité |
| `contract_document_id` | text FK | contrat éventuel |
| `notes` | text | |

> Le taux effectivement appliqué est **figé** dans `sales.commission_rate` au moment de la confirmation, avec référence à l'accord (`commission_agreement_id`).

**`inquiries`** — `artwork_id`, `partner_id` (nullable), `contact_name`, `contact_email`, `message`, `status` (`new`, `contacted`, `closed`), `source` (`portal`, `qr`, `manual`).

**`reservations`** — `artwork_id`, `partner_id`, `status` (`pending`, `confirmed`, `expired`, `cancelled`, `converted`), `reserved_at`, `expires_at`, `deposit_minor`, `notes`.

> Index partiel unique : une seule réservation active par œuvre.
> L'acompte de réservation est une information commerciale ; il ne devient une écriture comptable qu'à la conversion en vente.

**`sales`** — `artwork_id`, `partner_id`, `exhibition_id` (nullable), `status` (`draft`, `confirmed`, `cancelled`), `sold_at`, `price_minor`, `discount_minor`, `net_minor` (**généré** = prix − remise), `commission_rate`, `commission_minor`, `commission_agreement_id`, `currency`, `notes`, `version`.

> Index partiel unique : une seule vente non annulée par œuvre.
> La commission est calculée sur `net_minor` (ou sur le brut si l'accord le prévoit) et ne peut excéder la base.

**`invoices`** — `number` unique, `sale_id`, `partner_id`, `status` (`draft`, `issued`, `partially_paid`, `paid`, `void`), `issued_at`, `due_at`, `currency`, `subtotal_minor`, `tax_rate`, `tax_minor`, `tax_label`, `total_minor`, `legal_mentions`, `pdf_document_id`.

> `total_minor = subtotal_minor + tax_minor` (contrainte de table). La fiscalité est optionnelle et configurable.

**`invoice_lines`** — `invoice_id`, `label`, `quantity`, `unit_price_minor`, `total_minor`, `sort_order`.

> `total_minor = quantity × unit_price_minor` (contrainte de table).

**`credit_notes`** — avoirs append-only : `number`, `invoice_id`, `issued_at`, `amount_minor`, `currency`, `reason`, `pdf_document_id`.

**`payments`** — `invoice_id`, `amount_minor`, `currency`, `method`, `paid_at`, `reference`, `recorded_by`.

**`commission_entries`** — `sale_id`, `artist_id`, `rate`, `base_minor`, `amount_minor`, `status` (`due`, `paid`), `paid_at`.

### 3.9 Visiteurs

**`guests`** — `partner_id` (lien facultatif vers une fiche partenaire), `display_name`, `email`, `phone`, `organization`, `tags`, `notes`.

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
| `status` | enum | `pending`, `approved`, `rejected`, `removed` |
| `moderated_by`, `moderated_at` | | |
| `ip_hash` | text | pseudonymisé, anti-spam |
| `created_at` | timestamptz | |

### 3.10 Publication

**`publication_outbox`** — `entity_type`, `entity_id`, `action` (`publish`, `unpublish`), `payload` jsonb, `status` (`pending`, `validated`, `sent`, `failed`), `attempts`, `last_error`, `created_at`, `processed_at`.

**Schéma `pub`** (projection) — tables en lecture seule, alimentées par un worker : `pub.artworks`, `pub.artists`, `pub.exhibitions`, `pub.events`. Aucune clé étrangère vers le schéma interne.

### 3.11 Paramétrage

**`settings`** — `key` PK, `value` jsonb, `updated_at`, `updated_by`.

| Clé | Valeur par défaut | Note |
|---|---|---|
| `gallery.name` | `Houkami Guyzagn` | Nom public, pas une identité légale |
| `gallery.country` | `CI` | Côte d'Ivoire |
| `gallery.legal_name` | `""` | **À compléter** avant facturation |
| `gallery.tax_id` | `""` | **À compléter** avant facturation |
| `gallery.address` | `""` | **À compléter** |
| `gallery.legal_mentions` | `""` | **À compléter** |
| `currency.default` | `XOF` | |
| `currency.exponent` | `0` | XOF sans subdivision |
| `timezone` | `Africa/Abidjan` | |
| `tax.enabled` | `false` | Aucune fiscalité présumée |
| `tax.rate` | `0` | |
| `tax.label` | `""` | |
| `inventory.prefix` | `HG` | |
| `invoice.prefix` | `FA` | |
| `credit_note.prefix` | `AV` | |
| `publication.enabled` | `false` | |
| `publication.dual_control` | `false` | |
| `sales.discount_threshold` | `0` | Seuil de validation direction |

**`counters`** — `scope` (`inventory`, `invoice`, `credit_note`), `year`, `last_value`, PK `(scope, year)` ; incrément transactionnel atomique.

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
| `credit_notes` | `(invoice_id, issued_at DESC)` | Historique des avoirs |
| `commission_agreements` | `(artist_id, valid_from DESC)` | Accord applicable |
| `guestbook_entries` | `(status, created_at DESC)` | Modération |
| `audit_log` | `(entity_type, entity_id, created_at DESC)` | Historique |

## 5. Invariants garantis en base

1. `inventory_number`, `slug`, `number` (facture/avoir) uniques ; formats vérifiés par `CHECK`.
2. `ends_on >= starts_on` pour les expositions.
3. `price_minor >= 0`, `discount_minor <= price_minor`, `commission_minor <= net_minor`.
4. `net_minor` est généré : aucune valeur incohérente ne peut être saisie.
5. `total_minor = subtotal_minor + tax_minor` pour les factures.
6. `total_minor = quantity × unit_price_minor` pour les lignes de facture.
7. Un mouvement ne peut être mis à jour ou supprimé (trigger `BEFORE UPDATE OR DELETE` → exception).
8. `audit_log` et `credit_notes` sont append-only.
9. Une seule installation active par œuvre (index partiel).
10. Une seule réservation active et une seule vente active par œuvre (index partiels).
11. `invoice.number`, les montants, la fiscalité, les mentions légales et l'échéance sont immuables après passage en `issued`.
12. Les lignes de facture ne sont modifiables que tant que la facture est en `draft`.
13. La suppression d'une facture émise est interdite.
14. `commission_entries.amount_minor <= base_minor`.

## 6. Dérivations

| Donnée dérivée | Source | Mécanisme |
|---|---|---|
| `artworks.current_location_id` | dernier mouvement `to_location_id` | trigger après insertion de mouvement |
| `artworks.commercial_status` | mouvements + réservations + ventes | service métier transactionnel |
| `sales.net_minor` | `price_minor − discount_minor` | colonne générée |
| `invoices.total_minor` | `subtotal_minor + tax_minor` | contrainte + service |
| `invoices.status` | somme des paiements vs total | recalcul après paiement |
| `loans.status` | dates + mouvements de retour | tâche planifiée quotidienne |
| `pub.*` | entités validées | worker outbox |

## 7. Volumes et reprise de données

### 7.1 Volumes

**Aucun volume n'est présumé.** Le dimensionnement (nombre d'œuvres, d'artistes, de médias) sera établi à partir de l'inventaire initial réel (Q-003). Les tests de charge de la Phase 1 seront calibrés sur ces mesures, pas sur des chiffres inventés.

### 7.2 Inventaire initial et import progressif

1. **Recensement physique** : liste des œuvres présentes, localisations, états, photos.
2. **Gabarits CSV versionnés** : `import/artists.csv`, `import/artworks.csv`, `import/locations.csv`, `import/partners.csv`.
3. **Validation ligne par ligne** : rapport d'erreurs, aucun import partiel silencieux.
4. **Import par lots** : lots de taille configurable, exécution transactionnelle par lot, reprise possible après incident.
5. **Rapprochement** : rapport lignes lues / créées / rejetées / doublons probables.
6. **Médias** : import avec calcul SHA-256, détection des doublons, vérification de l'intégrité.
7. **Contrôle final** : échantillon vérifié physiquement, puis validation par la direction.

L'import progressif est la règle : aucune reprise massive unique, aucune donnée fictive de remplissage.
