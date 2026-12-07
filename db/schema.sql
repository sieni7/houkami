-- =====================================================================
-- HOUKAMI — Gallery Management System
-- Schéma PostgreSQL de référence (BROUILLON — à valider)
--
-- Conventions :
--   * id : ULID généré côté application (text)
--   * montants : bigint en unités mineures + devise char(3)
--   * dates : timestamptz (UTC)
--   * suppression logique uniquement
--   * artwork_movements et audit_log : append-only
-- =====================================================================

BEGIN;

CREATE EXTENSION IF NOT EXISTS citext;

-- ---------------------------------------------------------------------
-- Types
-- ---------------------------------------------------------------------
CREATE TYPE user_status          AS ENUM ('active', 'suspended');
CREATE TYPE record_status        AS ENUM ('active', 'archived');
CREATE TYPE representation_status AS ENUM ('represented', 'guest', 'former');
CREATE TYPE location_type        AS ENUM ('room', 'reserve', 'workshop', 'external', 'transit');
CREATE TYPE commercial_status    AS ENUM ('not_for_sale', 'available', 'reserved', 'sold', 'withdrawn');
CREATE TYPE condition_state      AS ENUM ('good', 'fair', 'poor', 'critical', 'unknown');
-- Type de statut de publication (remplace l'ancienenum interne/publishable/public)
DROP TYPE IF EXISTS publication_status;
CREATE TYPE publication_status AS ENUM ('unpublished', 'draft', 'published', 'archived');
CREATE TYPE document_kind        AS ENUM ('certificate', 'invoice', 'credit_note', 'contract', 'condition_report', 'press', 'photo', 'catalogue', 'other');
CREATE TYPE document_visibility  AS ENUM ('internal', 'public');
CREATE TYPE movement_type        AS ENUM (
  'entry', 'loan_out', 'loan_return', 'transfer', 'workshop_out', 'workshop_return',
  'restoration', 'photography', 'exhibition_install', 'exhibition_remove',
  'sale', 'reservation', 'inventory_check', 'write_off'
);
CREATE TYPE exhibition_type      AS ENUM ('solo', 'collective', 'thematic', 'retrospective', 'touring');
CREATE TYPE exhibition_status    AS ENUM ('draft', 'planned', 'running', 'closed', 'archived');
CREATE TYPE exhibition_artwork_status AS ENUM ('selected', 'delivered', 'returned');
CREATE TYPE partner_kind         AS ENUM ('individual', 'organization');
CREATE TYPE inquiry_status       AS ENUM ('new', 'contacted', 'closed');
CREATE TYPE inquiry_source       AS ENUM ('portal', 'qr', 'manual');
CREATE TYPE reservation_status   AS ENUM ('pending', 'confirmed', 'expired', 'cancelled', 'converted');
CREATE TYPE sale_status          AS ENUM ('draft', 'confirmed', 'cancelled');
CREATE TYPE invoice_status       AS ENUM ('draft', 'issued', 'partially_paid', 'paid', 'void');
CREATE TYPE payment_method       AS ENUM ('cash', 'bank_transfer', 'card', 'mobile_money', 'cheque', 'other');
CREATE TYPE commission_status    AS ENUM ('due', 'paid');
CREATE TYPE commission_basis     AS ENUM ('net', 'gross');
CREATE TYPE loan_direction       AS ENUM ('out', 'in');
CREATE TYPE loan_status          AS ENUM ('planned', 'active', 'returned', 'overdue', 'cancelled');
CREATE TYPE event_type           AS ENUM ('opening', 'talk', 'workshop', 'visit');
CREATE TYPE rsvp_status          AS ENUM ('invited', 'accepted', 'declined', 'maybe', 'attended');
CREATE TYPE guestbook_status     AS ENUM ('pending', 'approved', 'rejected', 'removed');
CREATE TYPE outbox_action        AS ENUM ('publish', 'unpublish');
CREATE TYPE outbox_status        AS ENUM ('pending', 'validated', 'sent', 'failed');

-- ---------------------------------------------------------------------
-- Identité et accès
-- ---------------------------------------------------------------------
CREATE TABLE roles (
  code        text PRIMARY KEY,
  label       text NOT NULL,
  description text
);

CREATE TABLE users (
  id               text PRIMARY KEY,
  email            citext NOT NULL UNIQUE,
  display_name     text NOT NULL,
  password_hash    text NOT NULL,
  status           user_status NOT NULL DEFAULT 'active',
  last_login_at    timestamptz,
  failed_attempts  integer NOT NULL DEFAULT 0 CHECK (failed_attempts >= 0),
  locked_until     timestamptz,
  created_at       timestamptz NOT NULL DEFAULT now(),
  updated_at       timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE user_roles (
  user_id    text NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  role_id    text NOT NULL REFERENCES roles(code) ON DELETE RESTRICT,
  granted_at timestamptz NOT NULL DEFAULT now(),
  granted_by text REFERENCES users(id),
  PRIMARY KEY (user_id, role_id)
);

CREATE TABLE sessions (
  id         text PRIMARY KEY,
  user_id    text NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token_hash text NOT NULL UNIQUE,
  expires_at timestamptz NOT NULL,
  ip         inet,
  user_agent text,
  revoked_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX sessions_user_idx ON sessions (user_id);

CREATE TABLE audit_log (
  id            text PRIMARY KEY,
  actor_user_id text REFERENCES users(id),
  action        text NOT NULL,
  entity_type   text NOT NULL,
  entity_id     text,
  before_data   jsonb,
  after_data    jsonb,
  ip            inet,
  user_agent    text,
  created_at    timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX audit_entity_idx ON audit_log (entity_type, entity_id, created_at DESC);
CREATE INDEX audit_actor_idx  ON audit_log (actor_user_id, created_at DESC);

-- ---------------------------------------------------------------------
-- Paramétrage
-- ---------------------------------------------------------------------
CREATE TABLE settings (
  key        text PRIMARY KEY,
  value      jsonb NOT NULL,
  updated_at timestamptz NOT NULL DEFAULT now(),
  updated_by text REFERENCES users(id)
);

CREATE TABLE counters (
  scope      text NOT NULL,
  year       integer NOT NULL,
  last_value bigint NOT NULL DEFAULT 0 CHECK (last_value >= 0),
  PRIMARY KEY (scope, year)
);

-- ---------------------------------------------------------------------
-- Lieux
-- ---------------------------------------------------------------------
CREATE TABLE locations (
  id         text PRIMARY KEY,
  code       text NOT NULL UNIQUE,
  name       text NOT NULL,
  type       location_type NOT NULL,
  parent_id  text REFERENCES locations(id) ON DELETE RESTRICT,
  address    text,
  is_active  boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CHECK (parent_id IS NULL OR parent_id <> id)
);

-- ---------------------------------------------------------------------
-- Artistes
-- ---------------------------------------------------------------------
CREATE TABLE artists (
  id                    text PRIMARY KEY,
  slug                  text NOT NULL UNIQUE CHECK (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  first_name            text,
  last_name             text,
  display_name          text NOT NULL,
  birth_year            integer CHECK (birth_year BETWEEN 1000 AND 2100),
  death_year            integer CHECK (death_year BETWEEN 1000 AND 2100),
  nationality           text,
  biography_short       text CHECK (biography_short IS NULL OR char_length(biography_short) <= 600),
  biography_long        text,
  disciplines           text[] NOT NULL DEFAULT '{}',
  email                 text,
  phone                 text,
  website               text,
  address               text,
  social_links          jsonb NOT NULL DEFAULT '{}'::jsonb,
  representation_status representation_status NOT NULL DEFAULT 'guest',
  status                record_status NOT NULL DEFAULT 'active',
  publication_status    publication_status NOT NULL DEFAULT 'draft',
  published_at          timestamptz,
  created_at            timestamptz NOT NULL DEFAULT now(),
  updated_at            timestamptz NOT NULL DEFAULT now(),
  CHECK (death_year IS NULL OR birth_year IS NULL OR death_year >= birth_year)
);

CREATE TABLE artist_cv_entries (
  id           text PRIMARY KEY,
  artist_id    text NOT NULL REFERENCES artists(id) ON DELETE CASCADE,
  kind         text NOT NULL CHECK (kind IN ('education', 'residency', 'award', 'exhibition')),
  year         integer NOT NULL,
  title        text NOT NULL,
  institution  text,
  location     text,
  sort_order   integer NOT NULL DEFAULT 0
);
CREATE INDEX artist_cv_artist_idx ON artist_cv_entries (artist_id, year DESC);

-- ---------------------------------------------------------------------
-- Œuvres
-- ---------------------------------------------------------------------
CREATE TABLE artworks (
  id                    text PRIMARY KEY,
  inventory_number      text NOT NULL UNIQUE CHECK (inventory_number ~ '^[A-Z]{2,4}-[0-9]{4}-[0-9]{4}$'),
  slug                  text NOT NULL UNIQUE CHECK (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  title                 text NOT NULL,
  artist_id             text REFERENCES artists(id) ON DELETE RESTRICT,
  creation_year         integer CHECK (creation_year BETWEEN 1000 AND 2100),
  technique             text,
  support               text,
  dimensions            jsonb NOT NULL DEFAULT '{}'::jsonb,
  edition_info          text,
  signature_info        text,
  category              text,
  description_internal  text,
  description_public    text,
  price_xof           bigint CHECK (price_xof IS NULL OR price_xof >= 0),
  currency              char(3) NOT NULL DEFAULT 'XOF',
  price_visible_public  boolean NOT NULL DEFAULT false,
  commercial_status     commercial_status NOT NULL DEFAULT 'not_for_sale',
  insured_value_xof   bigint CHECK (insured_value_xof IS NULL OR insured_value_xof >= 0),
  condition_state       condition_state NOT NULL DEFAULT 'unknown',
  current_location_id   text REFERENCES locations(id) ON DELETE RESTRICT,
  publication_status    publication_status NOT NULL DEFAULT 'draft',
  published_at          timestamptz,
  withdrawn_at          timestamptz,
  version               integer NOT NULL DEFAULT 1 CHECK (version >= 1),
  created_at            timestamptz NOT NULL DEFAULT now(),
  updated_at            timestamptz NOT NULL DEFAULT now(),
  search_fr             tsvector GENERATED ALWAYS AS (
                          to_tsvector('french',
                            coalesce(title, '') || ' ' || coalesce(description_public, ''))
                        ) STORED
);
CREATE INDEX artworks_artist_idx      ON artworks (artist_id);
CREATE INDEX artworks_status_idx      ON artworks (commercial_status);
CREATE INDEX artworks_location_idx    ON artworks (current_location_id);
CREATE INDEX artworks_publication_idx ON artworks (publication_status);
CREATE INDEX artworks_search_idx      ON artworks USING gin (search_fr);

-- ---------------------------------------------------------------------
-- Documents et médias
-- ---------------------------------------------------------------------
CREATE TABLE documents (
  id           text PRIMARY KEY,
  kind         document_kind NOT NULL,
  title        text NOT NULL,
  filename     text NOT NULL,
  mime_type    text NOT NULL,
  size_bytes   bigint NOT NULL CHECK (size_bytes >= 0),
  sha256       char(64) NOT NULL UNIQUE,
  storage_path text NOT NULL UNIQUE,
  visibility   document_visibility NOT NULL DEFAULT 'internal',
  issued_at    date,
  issuer       text,
  created_at   timestamptz NOT NULL DEFAULT now(),
  created_by   text REFERENCES users(id)
);

CREATE TABLE document_links (
  document_id text NOT NULL REFERENCES documents(id) ON DELETE CASCADE,
  entity_type text NOT NULL,
  entity_id   text NOT NULL,
  PRIMARY KEY (document_id, entity_type, entity_id)
);
CREATE INDEX document_links_entity_idx ON document_links (entity_type, entity_id);

CREATE TABLE artwork_media (
  id          text PRIMARY KEY,
  artwork_id  text NOT NULL REFERENCES artworks(id) ON DELETE CASCADE,
  document_id text NOT NULL REFERENCES documents(id) ON DELETE RESTRICT,
  role        text NOT NULL DEFAULT 'general'
              CHECK (role IN ('general', 'detail', 'signature', 'frame', 'condition')),
  caption     text,
  sort_order  integer NOT NULL DEFAULT 0,
  is_public   boolean NOT NULL DEFAULT false,
  UNIQUE (artwork_id, document_id, role)
);
CREATE INDEX artwork_media_artwork_idx ON artwork_media (artwork_id, sort_order);

CREATE TABLE price_history (
  id           text PRIMARY KEY,
  artwork_id   text NOT NULL REFERENCES artworks(id) ON DELETE CASCADE,
  price_xof  bigint NOT NULL CHECK (price_xof >= 0),
  currency     char(3) NOT NULL,
  reason       text,
  effective_at timestamptz NOT NULL DEFAULT now(),
  created_by   text REFERENCES users(id)
);
CREATE INDEX price_history_artwork_idx ON price_history (artwork_id, effective_at DESC);

CREATE TABLE slug_redirects (
  entity_type text NOT NULL,
  old_slug    text NOT NULL,
  new_slug    text NOT NULL,
  created_at  timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (entity_type, old_slug)
);

-- Conditions de commission par artiste ou par contrat.
-- Le taux appliqué est figé dans la vente au moment de sa confirmation.
CREATE TABLE commission_agreements (
  id                   text PRIMARY KEY,
  artist_id            text NOT NULL REFERENCES artists(id) ON DELETE RESTRICT,
  rate                 numeric(5,4) NOT NULL CHECK (rate BETWEEN 0 AND 1),
  basis                commission_basis NOT NULL DEFAULT 'net',
  valid_from           date NOT NULL,
  valid_to             date,
  contract_document_id text REFERENCES documents(id) ON DELETE SET NULL,
  notes                text,
  created_at           timestamptz NOT NULL DEFAULT now(),
  CHECK (valid_to IS NULL OR valid_to >= valid_from)
);
CREATE INDEX commission_agreements_artist_idx
  ON commission_agreements (artist_id, valid_from DESC);

-- ---------------------------------------------------------------------
-- Mouvements et conservation
-- ---------------------------------------------------------------------
CREATE TABLE artwork_movements (
  id                 text PRIMARY KEY,
  artwork_id         text NOT NULL REFERENCES artworks(id) ON DELETE RESTRICT,
  type               movement_type NOT NULL,
  occurred_at        timestamptz NOT NULL,
  from_location_id   text REFERENCES locations(id) ON DELETE RESTRICT,
  to_location_id     text REFERENCES locations(id) ON DELETE RESTRICT,
  partner_id         text,
  responsible_user_id text REFERENCES users(id),
  reason             text,
  expected_return_at timestamptz,
  correction_of_id   text REFERENCES artwork_movements(id),
  notes              text,
  created_at         timestamptz NOT NULL DEFAULT now(),
  CHECK (to_location_id IS NULL OR from_location_id IS NULL OR to_location_id <> from_location_id)
);
CREATE INDEX movements_artwork_idx ON artwork_movements (artwork_id, occurred_at DESC);
CREATE INDEX movements_type_idx    ON artwork_movements (type, occurred_at DESC);

CREATE TABLE condition_reports (
  id           text PRIMARY KEY,
  artwork_id   text NOT NULL REFERENCES artworks(id) ON DELETE RESTRICT,
  movement_id  text REFERENCES artwork_movements(id),
  inspected_at timestamptz NOT NULL,
  inspector    text NOT NULL,
  overall_state condition_state NOT NULL,
  notes        text,
  created_at   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX condition_artwork_idx ON condition_reports (artwork_id, inspected_at DESC);

-- ---------------------------------------------------------------------
-- Partenaires, prêts
-- ---------------------------------------------------------------------
CREATE TABLE partners (
  id             text PRIMARY KEY,
  slug           text NOT NULL UNIQUE CHECK (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  kind           partner_kind NOT NULL,
  display_name   text NOT NULL,
  first_name     text,
  last_name      text,
  email          text,
  phone          text,
  address        text,
  tags           text[] NOT NULL DEFAULT '{}',
  notes_internal text,
  status         record_status NOT NULL DEFAULT 'active',
  created_at     timestamptz NOT NULL DEFAULT now(),
  updated_at     timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE artwork_movements
  ADD CONSTRAINT artwork_movements_partner_fk
  FOREIGN KEY (partner_id) REFERENCES partners(id) ON DELETE RESTRICT;

CREATE TABLE loans (
  id                    text PRIMARY KEY,
  artwork_id            text NOT NULL REFERENCES artworks(id) ON DELETE RESTRICT,
  partner_id            text NOT NULL REFERENCES partners(id) ON DELETE RESTRICT,
  direction             loan_direction NOT NULL,
  starts_at             timestamptz NOT NULL,
  expected_return_at    timestamptz NOT NULL,
  returned_at           timestamptz,
  status                loan_status NOT NULL DEFAULT 'planned',
  insurance_value_xof bigint CHECK (insurance_value_xof IS NULL OR insurance_value_xof >= 0),
  transport_notes       text,
  created_at            timestamptz NOT NULL DEFAULT now(),
  CHECK (expected_return_at >= starts_at)
);
CREATE UNIQUE INDEX loans_one_active_idx
  ON loans (artwork_id)
  WHERE status IN ('planned', 'active', 'overdue');
CREATE INDEX loans_partner_idx ON loans (partner_id, status);

-- ---------------------------------------------------------------------
-- Expositions
-- ---------------------------------------------------------------------
CREATE TABLE exhibitions (
  id                 text PRIMARY KEY,
  slug               text NOT NULL UNIQUE CHECK (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  title              text NOT NULL,
  type               exhibition_type NOT NULL,
  status             exhibition_status NOT NULL DEFAULT 'draft',
  starts_on          date,
  ends_on            date,
  opening_at         timestamptz,
  location_id        text REFERENCES locations(id) ON DELETE RESTRICT,
  curator            text,
  summary_short      text,
  summary_long       text,
  poster_document_id text REFERENCES documents(id) ON DELETE SET NULL,
  publication_status publication_status NOT NULL DEFAULT 'internal',
  version            integer NOT NULL DEFAULT 1 CHECK (version >= 1),
  created_at         timestamptz NOT NULL DEFAULT now(),
  updated_at         timestamptz NOT NULL DEFAULT now(),
  CHECK (ends_on IS NULL OR starts_on IS NULL OR ends_on >= starts_on)
);
CREATE INDEX exhibitions_status_idx ON exhibitions (status, starts_on);

CREATE TABLE exhibition_artists (
  exhibition_id text NOT NULL REFERENCES exhibitions(id) ON DELETE CASCADE,
  artist_id     text NOT NULL REFERENCES artists(id) ON DELETE RESTRICT,
  role          text NOT NULL DEFAULT 'exhibitor'
                CHECK (role IN ('exhibitor', 'invited', 'curator')),
  sort_order    integer NOT NULL DEFAULT 0,
  PRIMARY KEY (exhibition_id, artist_id, role)
);

CREATE TABLE exhibition_artworks (
  exhibition_id        text NOT NULL REFERENCES exhibitions(id) ON DELETE CASCADE,
  artwork_id           text NOT NULL REFERENCES artworks(id) ON DELETE RESTRICT,
  price_override_xof bigint CHECK (price_override_xof IS NULL OR price_override_xof >= 0),
  insurance_value_xof bigint CHECK (insurance_value_xof IS NULL OR insurance_value_xof >= 0),
  status               exhibition_artwork_status NOT NULL DEFAULT 'selected',
  position_note        text,
  PRIMARY KEY (exhibition_id, artwork_id)
);
CREATE INDEX exhibition_artworks_artwork_idx ON exhibition_artworks (artwork_id);

CREATE TABLE installations (
  id            text PRIMARY KEY,
  artwork_id    text NOT NULL REFERENCES artworks(id) ON DELETE RESTRICT,
  location_id   text NOT NULL REFERENCES locations(id) ON DELETE RESTRICT,
  exhibition_id text REFERENCES exhibitions(id) ON DELETE SET NULL,
  installed_at  timestamptz NOT NULL,
  removed_at    timestamptz,
  installed_by  text REFERENCES users(id),
  CHECK (removed_at IS NULL OR removed_at >= installed_at)
);
CREATE UNIQUE INDEX installations_one_active_idx
  ON installations (artwork_id)
  WHERE removed_at IS NULL;

CREATE TABLE events (
  id            text PRIMARY KEY,
  exhibition_id text REFERENCES exhibitions(id) ON DELETE CASCADE,
  type          event_type NOT NULL,
  title         text NOT NULL,
  starts_at     timestamptz NOT NULL,
  ends_at       timestamptz,
  location_id   text REFERENCES locations(id) ON DELETE SET NULL,
  capacity      integer CHECK (capacity IS NULL OR capacity >= 0),
  publication_status publication_status NOT NULL DEFAULT 'internal',
  published_at  timestamptz,
  updated_at    timestamptz NOT NULL DEFAULT now(),
  CHECK (ends_at IS NULL OR ends_at >= starts_at)
);
CREATE INDEX events_start_idx ON events (starts_at);

-- ---------------------------------------------------------------------
-- Commercial
-- ---------------------------------------------------------------------
CREATE TABLE inquiries (
  id            text PRIMARY KEY,
  artwork_id    text REFERENCES artworks(id) ON DELETE SET NULL,
  partner_id    text REFERENCES partners(id) ON DELETE SET NULL,
  contact_name  text,
  contact_email text,
  message       text NOT NULL,
  status        inquiry_status NOT NULL DEFAULT 'new',
  source        inquiry_source NOT NULL DEFAULT 'manual',
  created_at    timestamptz NOT NULL DEFAULT now(),
  handled_by    text REFERENCES users(id),
  handled_at    timestamptz
);
CREATE INDEX inquiries_status_idx ON inquiries (status, created_at DESC);

CREATE TABLE reservations (
  id           text PRIMARY KEY,
  artwork_id   text NOT NULL REFERENCES artworks(id) ON DELETE RESTRICT,
  partner_id   text NOT NULL REFERENCES partners(id) ON DELETE RESTRICT,
  status       reservation_status NOT NULL DEFAULT 'pending',
  reserved_at  timestamptz NOT NULL DEFAULT now(),
  expires_at   timestamptz,
  deposit_xof bigint CHECK (deposit_xof IS NULL OR deposit_xof >= 0),
  notes        text,
  created_by   text REFERENCES users(id),
  CHECK (expires_at IS NULL OR expires_at >= reserved_at)
);
CREATE UNIQUE INDEX reservations_one_active_idx
  ON reservations (artwork_id)
  WHERE status IN ('pending', 'confirmed');
CREATE INDEX reservations_partner_idx ON reservations (partner_id, status);

CREATE TABLE sales (
  id              text PRIMARY KEY,
  artwork_id      text NOT NULL REFERENCES artworks(id) ON DELETE RESTRICT,
  partner_id      text NOT NULL REFERENCES partners(id) ON DELETE RESTRICT,
  exhibition_id   text REFERENCES exhibitions(id) ON DELETE SET NULL,
  status          sale_status NOT NULL DEFAULT 'draft',
  sold_at         timestamptz NOT NULL DEFAULT now(),
  price_xof     bigint NOT NULL CHECK (price_xof >= 0),
  discount_xof  bigint NOT NULL DEFAULT 0 CHECK (discount_xof >= 0),
  net_xof       bigint GENERATED ALWAYS AS (price_xof - discount_xof) STORED,
  commission_rate numeric(5,4) NOT NULL DEFAULT 0 CHECK (commission_rate BETWEEN 0 AND 1),
  commission_xof bigint NOT NULL DEFAULT 0 CHECK (commission_xof >= 0),
  commission_agreement_id text REFERENCES commission_agreements(id) ON DELETE SET NULL,
  currency        char(3) NOT NULL,
  notes           text,
  version         integer NOT NULL DEFAULT 1 CHECK (version >= 1),
  created_by           text REFERENCES users(id),
  validated_by         text REFERENCES users(id),
  created_at           timestamptz NOT NULL DEFAULT now(),
  updated_at           timestamptz NOT NULL DEFAULT now,
  cancellation_motif   text, cancellation_status text NOT NULL DEFAULT 'pending', cancellation_requested_at timestamptz, cancellation_approved_at timestamptz, cancellation_author_id text REFERENCES users(id), cancellation_approver_id text REFERENCES users(id)
  CHECK (discount_xof <= price_xof),
  CHECK (commission_xof <= net_xof)
);
CREATE UNIQUE INDEX sales_one_active_idx
  ON sales (artwork_id)
  WHERE status <> 'cancelled';
CREATE INDEX sales_partner_idx ON sales (partner_id, sold_at DESC);

CREATE TABLE invoices (
  id              text PRIMARY KEY,
  number          text NOT NULL UNIQUE CHECK (number ~ '^[A-Z]{2,4}-[0-9]{4}-[0-9]{4}$'),
  sale_id         text NOT NULL UNIQUE REFERENCES sales(id) ON DELETE RESTRICT,
  partner_id      text NOT NULL REFERENCES partners(id) ON DELETE RESTRICT,
  status          invoice_status NOT NULL DEFAULT 'draft',
  issued_at       timestamptz,
  due_at          timestamptz,
  currency        char(3) NOT NULL,
  subtotal_xof  bigint NOT NULL DEFAULT 0 CHECK (subtotal_xof >= 0),
  tax_rate        numeric(5,4) NOT NULL DEFAULT 0 CHECK (tax_rate BETWEEN 0 AND 1),
  tax_xof       bigint NOT NULL DEFAULT 0 CHECK (tax_xof >= 0),
  tax_label       text,
  total_xof     bigint NOT NULL DEFAULT 0 CHECK (total_xof >= 0),
  legal_mentions  text,
  pdf_document_id text REFERENCES documents(id) ON DELETE SET NULL,
  created_at      timestamptz NOT NULL DEFAULT now(),
  CHECK (total_xof = subtotal_xof + tax_xof)
);
CREATE INDEX invoices_partner_idx ON invoices (partner_id, issued_at DESC);

CREATE TABLE invoice_lines (
  id               text PRIMARY KEY,
  invoice_id       text NOT NULL REFERENCES invoices(id) ON DELETE CASCADE,
  label            text NOT NULL,
  quantity         integer NOT NULL DEFAULT 1 CHECK (quantity > 0),
  unit_price_xof bigint NOT NULL CHECK (unit_price_xof >= 0),
  total_xof      bigint NOT NULL CHECK (total_xof = quantity * unit_price_xof),
  sort_order       integer NOT NULL DEFAULT 0
);
CREATE INDEX invoice_lines_invoice_idx ON invoice_lines (invoice_id, sort_order);

-- Avoir : document append-only, émis pour corriger une facture.
CREATE TABLE credit_notes (
  id              text PRIMARY KEY,
  number          text NOT NULL UNIQUE CHECK (number ~ '^[A-Z]{2,4}-[0-9]{4}-[0-9]{4}$'),
  invoice_id      text NOT NULL REFERENCES invoices(id) ON DELETE RESTRICT,
  issued_at       timestamptz NOT NULL DEFAULT now(),
  amount_xof    bigint NOT NULL CHECK (amount_xof > 0),
  currency        char(3) NOT NULL,
  reason          text NOT NULL,
  pdf_document_id text REFERENCES documents(id) ON DELETE SET NULL,
  created_at      timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX credit_notes_invoice_idx ON credit_notes (invoice_id, issued_at DESC);

CREATE TABLE payments (
  id           text PRIMARY KEY,
  invoice_id   text NOT NULL REFERENCES invoices(id) ON DELETE RESTRICT,
  amount_xof bigint NOT NULL CHECK (amount_xof > 0),
  currency     char(3) NOT NULL,
  method       payment_method NOT NULL,
  paid_at      timestamptz NOT NULL,
  reference    text,
  recorded_by  text REFERENCES users(id),
  created_at   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX payments_invoice_idx ON payments (invoice_id, paid_at);

CREATE TABLE commission_entries (
  id           text PRIMARY KEY,
  sale_id      text NOT NULL REFERENCES sales(id) ON DELETE RESTRICT,
  artist_id    text NOT NULL REFERENCES artists(id) ON DELETE RESTRICT,
  rate         numeric(5,4) NOT NULL CHECK (rate BETWEEN 0 AND 1),
  base_xof   bigint NOT NULL CHECK (base_xof >= 0),
  amount_xof bigint NOT NULL CHECK (amount_xof >= 0),
  status       commission_status NOT NULL DEFAULT 'due',
  paid_at      timestamptz,
  CHECK (amount_xof <= base_xof)
);
CREATE INDEX commission_artist_idx ON commission_entries (artist_id, status);

-- ---------------------------------------------------------------------
-- Visiteurs et événements
-- ---------------------------------------------------------------------
CREATE TABLE guests (
  id           text PRIMARY KEY,
  partner_id   text REFERENCES partners(id) ON DELETE SET NULL,
  display_name text NOT NULL,
  email        text,
  phone        text,
  organization text,
  tags         text[] NOT NULL DEFAULT '{}',
  notes        text,
  created_at   timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE invitations (
  id            text PRIMARY KEY,
  event_id      text NOT NULL REFERENCES events(id) ON DELETE CASCADE,
  guest_id      text NOT NULL REFERENCES guests(id) ON DELETE CASCADE,
  status        rsvp_status NOT NULL DEFAULT 'invited',
  plus_ones     integer NOT NULL DEFAULT 0 CHECK (plus_ones >= 0),
  sent_at       timestamptz,
  checked_in_at timestamptz,
  UNIQUE (event_id, guest_id)
);
CREATE INDEX invitations_event_idx ON invitations (event_id, status);

CREATE TABLE guestbook_entries (
  id                 text PRIMARY KEY,
  author_name        text,
  message            text NOT NULL CHECK (char_length(message) BETWEEN 10 AND 1000),
  rating             integer CHECK (rating IS NULL OR rating BETWEEN 1 AND 5),
  favorite_artwork_id text REFERENCES artworks(id) ON DELETE SET NULL,
  exhibition_id      text REFERENCES exhibitions(id) ON DELETE SET NULL,
  status             guestbook_status NOT NULL DEFAULT 'pending',
  moderated_by       text REFERENCES users(id),
  moderated_at       timestamptz,
  ip_hash            text,
  created_at         timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX guestbook_moderation_idx ON guestbook_entries (status, created_at DESC);

-- ---------------------------------------------------------------------
-- Publication externe
-- ---------------------------------------------------------------------
CREATE TABLE publication_outbox (
  id           text PRIMARY KEY,
  entity_type  text NOT NULL,
  entity_id    text NOT NULL,
  action       outbox_action NOT NULL,
  payload      jsonb,
  status       outbox_status NOT NULL DEFAULT 'pending',
  attempts     integer NOT NULL DEFAULT 0 CHECK (attempts >= 0),
  last_error   text,
  created_at   timestamptz NOT NULL DEFAULT now(),
  processed_at timestamptz
);
CREATE INDEX outbox_pending_idx ON publication_outbox (status, created_at)
  WHERE status IN ('pending', 'validated', 'failed');

-- Projection publique : AUCUNE clé étrangère vers le schéma interne.
CREATE SCHEMA pub;

CREATE TABLE pub.artists (
  id           text PRIMARY KEY,
  slug         text NOT NULL UNIQUE,
  display_name text NOT NULL,
  nationality  text,
  biography    text,
  portrait_url text,
  updated_at   timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE pub.artworks (
  id              text PRIMARY KEY,
  slug            text NOT NULL UNIQUE,
  title           text NOT NULL,
  artist_slug     text,
  artist_name     text,
  creation_year   integer,
  technique       text,
  dimensions      text,
  description     text,
  price_display   text,   -- NULL si prix non autorisé à la publication
  image_url       text,
  exhibition_slug text,
  updated_at      timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE pub.exhibitions (
  id          text PRIMARY KEY,
  slug        text NOT NULL UNIQUE,
  title       text NOT NULL,
  type        text NOT NULL,
  starts_on   date,
  ends_on     date,
  summary     text,
  poster_url  text,
  updated_at  timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE pub.events (
  id              text PRIMARY KEY,
  exhibition_slug text,
  title           text NOT NULL,
  type            text NOT NULL,
  starts_at       timestamptz NOT NULL,
  updated_at      timestamptz NOT NULL DEFAULT now()
);

-- ---------------------------------------------------------------------
-- Fonctions et triggers
-- ---------------------------------------------------------------------

-- Horodatage automatique
CREATE OR REPLACE FUNCTION set_updated_at() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;

-- Protection append-only
CREATE OR REPLACE FUNCTION forbid_mutation() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION 'Table % : opération % interdite (append-only)', TG_TABLE_NAME, TG_OP;
END;
$$;

-- Localisation courante dérivée du dernier mouvement
CREATE OR REPLACE FUNCTION apply_movement() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.to_location_id IS NOT NULL THEN
    UPDATE artworks
       SET current_location_id = NEW.to_location_id,
           updated_at = now()
     WHERE id = NEW.artwork_id;
  END IF;
  RETURN NEW;
END;
$$;

-- Immuabilité des factures émises
CREATE OR REPLACE FUNCTION guard_invoice_mutation() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF OLD.status <> 'draft' THEN
    IF NEW.number      IS DISTINCT FROM OLD.number
       OR NEW.sale_id  IS DISTINCT FROM OLD.sale_id
       OR NEW.partner_id IS DISTINCT FROM OLD.partner_id
       OR NEW.subtotal_xof IS DISTINCT FROM OLD.subtotal_xof
       OR NEW.tax_rate IS DISTINCT FROM OLD.tax_rate
       OR NEW.tax_xof IS DISTINCT FROM OLD.tax_xof
       OR NEW.total_xof IS DISTINCT FROM OLD.total_xof
       OR NEW.legal_mentions IS DISTINCT FROM OLD.legal_mentions
       OR NEW.due_at IS DISTINCT FROM OLD.due_at
       OR NEW.issued_at IS DISTINCT FROM OLD.issued_at THEN
      RAISE EXCEPTION 'Facture % émise : modification interdite', OLD.number;
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION guard_invoice_delete() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF OLD.status <> 'draft' THEN
    RAISE EXCEPTION 'Facture % émise : suppression interdite', OLD.number;
  END IF;
  RETURN OLD;
END;
$$;

-- Lignes modifiables uniquement tant que la facture est en brouillon
CREATE OR REPLACE FUNCTION guard_invoice_line() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
  v_invoice_id text;
  v_status     invoice_status;
BEGIN
  IF TG_OP = 'DELETE' THEN
    v_invoice_id := OLD.invoice_id;
  ELSE
    v_invoice_id := NEW.invoice_id;
  END IF;

  SELECT status INTO v_status FROM invoices WHERE id = v_invoice_id;
  IF v_status IS DISTINCT FROM 'draft' THEN
    RAISE EXCEPTION 'Facture % : lignes non modifiables hors brouillon', v_invoice_id;
  END IF;

  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END;
$$;

-- Compteur transactionnel (inventaire, factures)
CREATE OR REPLACE FUNCTION next_counter(p_scope text, p_year integer) RETURNS bigint
LANGUAGE plpgsql AS $$
DECLARE
  v bigint;
BEGIN
  INSERT INTO counters (scope, year, last_value)
  VALUES (p_scope, p_year, 1)
  ON CONFLICT (scope, year)
  DO UPDATE SET last_value = counters.last_value + 1
  RETURNING last_value INTO v;
  RETURN v;
END;
$$;

-- Triggers : updated_at
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['users', 'locations', 'artists', 'artworks', 'partners', 'exhibitions', 'events', 'sales', 'settings']
  LOOP
    EXECUTE format(
      'CREATE TRIGGER %I_set_updated_at BEFORE UPDATE ON %I FOR EACH ROW EXECUTE FUNCTION set_updated_at()',
      t, t
    );
  END LOOP;
END;
$$;

-- Triggers : append-only
CREATE TRIGGER artwork_movements_no_update_delete
  BEFORE UPDATE OR DELETE ON artwork_movements
  FOR EACH ROW EXECUTE FUNCTION forbid_mutation();

CREATE TRIGGER artwork_movements_no_truncate
  BEFORE TRUNCATE ON artwork_movements
  FOR EACH STATEMENT EXECUTE FUNCTION forbid_mutation();

CREATE TRIGGER audit_log_no_update_delete
  BEFORE UPDATE OR DELETE ON audit_log
  FOR EACH ROW EXECUTE FUNCTION forbid_mutation();

CREATE TRIGGER audit_log_no_truncate
  BEFORE TRUNCATE ON audit_log
  FOR EACH STATEMENT EXECUTE FUNCTION forbid_mutation();

CREATE TRIGGER credit_notes_no_update_delete
  BEFORE UPDATE OR DELETE ON credit_notes
  FOR EACH ROW EXECUTE FUNCTION forbid_mutation();

CREATE TRIGGER credit_notes_no_truncate
  BEFORE TRUNCATE ON credit_notes
  FOR EACH STATEMENT EXECUTE FUNCTION forbid_mutation();

-- Triggers : dérivations et garde-fous
CREATE TRIGGER artwork_movements_apply
  AFTER INSERT ON artwork_movements
  FOR EACH ROW EXECUTE FUNCTION apply_movement();

CREATE TRIGGER invoices_guard
  BEFORE UPDATE ON invoices
  FOR EACH ROW EXECUTE FUNCTION guard_invoice_mutation();

CREATE TRIGGER invoices_guard_delete
  BEFORE DELETE ON invoices
  FOR EACH ROW EXECUTE FUNCTION guard_invoice_delete();

CREATE TRIGGER invoice_lines_guard
  BEFORE INSERT OR UPDATE OR DELETE ON invoice_lines
  FOR EACH ROW EXECUTE FUNCTION guard_invoice_line();

-- ---------------------------------------------------------------------
-- Données de référence
-- ---------------------------------------------------------------------
INSERT INTO roles (code, label, description) VALUES
  ('admin',         'Administrateur',        'Système, comptes, paramètres, sauvegardes'),
  ('director',      'Direction',             'Supervision, validation, finances, publication'),
  ('curator',       'Responsable artistique','Artistes, œuvres, sélections, expositions'),
  ('registrar',     'Régisseur',             'Inventaire, mouvements, constats, prêts'),
  ('sales',         'Commercial',            'Clients, réservations, ventes, factures'),
  ('communication', 'Communication',         'Catalogues, affiches, contenus, livre d''or'),
  ('front_desk',    'Accueil',               'Visiteurs, livre d''or, invités, programme')
ON CONFLICT (code) DO NOTHING;

INSERT INTO settings (key, value) VALUES
  ('gallery.name',            '"Houkami Guyzagn"'),
  ('gallery.country',         '"CI"'),
  ('gallery.legal_name',      '""'),
  ('gallery.tax_id',          '""'),
  ('gallery.address',         '""'),
  ('gallery.legal_mentions',  '""'),
  ('currency.default',        '"XOF"'),
  ('currency.exponent',       '0'),
  ('timezone',                '"Africa/Abidjan"'),
  ('tax.enabled',             'false'),
  ('tax.rate',                '0'),
  ('tax.label',               '""'),
  ('inventory.prefix',        '"HG"'),
  ('invoice.prefix',          '"FA"'),
  ('credit_note.prefix',      '"AV"'),
  ('publication.enabled',     'false'),
  ('publication.dual_control','false'),
  ('sales.discount_threshold','0')
ON CONFLICT (key) DO NOTHING;

-- Interdiction de vendre une œuvre prêtee
CREATE OR REPLACE FUNCTION guard_sale_against_loaned_artwork() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
  v_loan_status loan_status;
BEGIN
  -- Vérifie s'il existe un prêt actif ou en planification pour cet artwork
  SELECT status INTO v_loan_status FROM loans WHERE artwork_id = NEW.artwork_id AND status IN ('planned', 'active', 'overdue');
  IF v_loan_status IS NOT NULL THEN
    RAISE EXCEPTION 'Vente interdite : l\'œuvre % est actuellement en prêt (statut : %)', NEW.artwork_id, v_loan_status;
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER sale_against_loaned_artwork BEFORE INSERT OR UPDATE ON sales FOR EACH ROW EXECUTE FUNCTION guard_sale_against_loaned_artwork();

COMMIT;
