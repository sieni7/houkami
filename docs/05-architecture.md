# 05 — Architecture technique

## 1. Vue d'ensemble

```mermaid
flowchart TB
    subgraph LAN["Réseau local HOUKAMI"]
        subgraph Postes["Postes de travail"]
            P1[Direction / Admin]
            P2[Régie]
            P3[Commercial]
            P4[Accueil / tablette]
        end
        subgraph Serveur["Serveur local (Docker)"]
            RP[Caddy — reverse proxy TLS]
            API[API Fastify]
            WEB[SPA React]
            PORTAL[Portail captif]
            WORKER[Worker outbox / tâches]
            DB[(PostgreSQL 16)]
            MEDIA[(Stockage médias)]
            BK[Service de sauvegarde]
        end
        subgraph Invites["Wi-Fi visiteurs (VLAN isolé)"]
            V1[Téléphone visiteur]
        end
        ROUTER[Routeur / borne Wi-Fi]
    end

    P1 & P2 & P3 & P4 -->|HTTPS| RP
    V1 --> ROUTER --> PORTAL
    RP --> API
    RP --> WEB
    RP --> PORTAL
    API --> DB
    API --> MEDIA
    WORKER --> DB
    WORKER --> MEDIA
    BK --> DB
    BK --> MEDIA
    BK -->|chiffré| EXT[(Disque externe / hors site)]
    WORKER -.->|HTTPS si Internet| PUB[Site public — Phase 4]
```

**Principe** : une seule machine héberge tout le cœur. Aucun composant critique ne dépend d'Internet. Le routeur isole le Wi-Fi visiteurs du réseau de gestion.

## 2. Stack retenue

| Couche | Choix | Justification |
|---|---|---|
| Langage | TypeScript strict, de bout en bout | Un seul langage, typage partagé, écosystème mature |
| Runtime | Node.js 22 LTS | Support long, performances suffisantes |
| API | Fastify 5 + Zod | Rapide, validation déclarative, logs structurés |
| ORM / migrations | Drizzle ORM + SQL versionné | Typage, migrations lisibles, pas de magie |
| Base | PostgreSQL 16 | Transactions, contraintes, index partiels, JSONB, plein texte |
| Frontend | React 19 + Vite + TanStack Router/Query | SPA rapide, cache serveur, routage typé |
| UI | Tailwind CSS + Radix/shadcn | Accessible, sobre, responsive |
| PDF | Playwright (Chromium) HTML → PDF | Fidélité de mise en page, templates HTML/CSS versionnés |
| Auth | Sessions serveur + Argon2id | Simple, révocable, adapté au LAN |
| Tests | Vitest + Playwright | Unitaires, intégration, E2E |
| Reverse proxy | Caddy 2 | TLS automatique, configuration courte |
| Conteneurs | Docker Compose | Déploiement reproductible sur une machine |
| Monorepo | pnpm workspaces | Partage des schémas et types |
| Qualité | ESLint, Prettier, CI GitHub Actions | Contrôles automatiques avant merge |

**Aucune dépendance CDN** : polices, icônes et bibliothèques sont servies localement (exigence LAN-first).

## 3. Organisation du dépôt (cible)

```
houkami/
  apps/
    api/            API REST + services métier
    web/            Interface interne (SPA)
    portal/         Portail captif (statique, minimal)
    worker/         Outbox, tâches planifiées, génération PDF
  packages/
    db/             Schéma Drizzle, migrations, seeds
    shared/         Schémas Zod, types, constantes, permissions
    ui/             Composants partagés
    pdf/            Templates HTML/CSS et moteur de rendu
  infra/
    compose/        docker-compose.yml, Caddyfile
    backup/         Scripts de sauvegarde et restauration
  db/
    schema.sql      Référence lisible du schéma
  docs/
  scripts/
```

## 4. Réseau et nommage

| Élément | Valeur proposée |
|---|---|
| Sous-réseau | `192.168.10.0/24` |
| Serveur | IP fixe `192.168.10.10` |
| Nom interne | `houkami.lan` (DNS local du routeur ou dnsmasq) |
| Wi-Fi personnel | SSID dédié, WPA2/3, VLAN gestion |
| Wi-Fi visiteurs | SSID séparé, VLAN isolé, accès uniquement au portail |
| Ports exposés | 443 (interne), 80 (redirection), 53/67 sur le routeur uniquement |

**Règles de pare-feu**

| Source | Destination | Port | Autorisation |
|---|---|---|---|
| VLAN gestion | Serveur | 443 | Oui |
| VLAN visiteurs | Serveur (portail) | 443/80 | Oui, uniquement `/portal` et `/public` |
| VLAN visiteurs | Serveur (API interne) | 443 | Non |
| VLAN visiteurs | Base de données | 5432 | Non |
| Internet | Serveur | — | Aucun entrant |
| Serveur | Internet | 443 | Sortant, pour sauvegarde et publication |

## 5. TLS sur le réseau local — point critique

Un portail captif et une PWA exigent du HTTPS. Trois options :

| Option | Fonctionnement | Avantages | Limites |
|---|---|---|---|
| **A. Domaine public + DNS split-horizon** *(recommandé)* | `houkami.example` résout vers l'IP LAN en interne ; certificat Let's Encrypt wildcard via DNS-01, renouvelé quand Internet est disponible | Certificat valide partout, QR codes durables, portail sans avertissement | Nécessite un domaine et un accès DNS |
| **B. Autorité de certification interne** | Caddy génère un CA local ; le certificat racine est installé sur les postes de la galerie | Aucun domaine requis | Avertissements sur les téléphones visiteurs ; installation manuelle |
| **C. HTTP pour le portail uniquement** | Portail en clair, aucune donnée sensible | Simple | Avertissements navigateur, PWA impossible |

**Recommandation** : option A dès que le domaine est disponible (Q-007). À défaut, option B pour le personnel + portail en HTTP avec QR code de secours.

## 6. Portail captif

**Chaîne technique**

1. Le visiteur rejoint le SSID « Houkami Visiteurs ».
2. Le routeur (OpenWrt, UniFi, pfSense…) intercepte et redirige vers `https://houkami.lan/portal`.
3. Le portail affiche l'exposition en cours, le programme, le catalogue et le livre d'or.
4. Les appels publics passent par des routes dédiées `/public/*`, en lecture seule, avec limitation de débit.

**Contraintes à respecter**

- Le routeur doit supporter un **portail externe** et une **walled garden** (liste blanche des domaines/IP du portail).
- Certains appareils testent la connectivité avant d'afficher le portail : prévoir les endpoints de détection ou s'appuyer sur le routeur.
- **Toujours prévoir un fallback** : QR code affiché en galerie + URL courte, indépendants du portail.
- Le VLAN visiteurs ne doit **jamais** atteindre l'API interne ni la base.

**Hors périmètre du portail** : aucune authentification visiteur, aucun paiement, aucun dépôt de fichier.

## 7. Stockage des médias

- **Contenu adressé** : `data/media/{2 premiers caractères du SHA-256}/{sha256}.{ext}`.
- Déduplication naturelle par empreinte ; les originaux ne sont jamais modifiés.
- Variantes générées (`thumb`, `web`, `print`) avec `sharp`, à la demande puis mises en cache.
- Métadonnées en base (`documents`, `artwork_media`) ; chemins jamais exposés au client.
- Service des fichiers via l'API : contrôle d'accès selon `visibility`.
- Types autorisés : JPEG, PNG, WebP, PDF. Taille max : 25 Mo (paramétrable).
- Sauvegarde des originaux uniquement (les variantes sont régénérables).

## 8. Sauvegarde et restauration

| Élément | Choix |
|---|---|
| Base | `pg_dump --format=custom` quotidien à 02:00 |
| Médias | Synchronisation incrémentale + empreintes |
| Chiffrement | restic (AES-256), clé conservée hors serveur |
| Cibles | Disque USB externe + copie hors site hebdomadaire (Q-007) |
| Rétention | 30 quotidiennes, 12 mensuelles, 1 annuelle |
| Vérification | `restic check` quotidien, restauration testée mensuellement |
| RPO / RTO | 24 h / 4 h |

**Interdits** : sauvegarde sur le même disque que la base, sauvegarde non testée, clé de chiffrement stockée sur le serveur.

## 9. Frontière de publication

```
Base interne ──(allowlist)──► publication_outbox ──(worker)──► Schéma pub ──► Site public
```

- Le site public ne se connecte **jamais** à la base interne.
- Le worker construit un payload explicite (liste blanche de champs), jamais un `SELECT *`.
- Tests automatisés : aucun champ interne (`price_minor` d'achat, `notes_internal`, `partner_id`, documents) ne doit apparaître dans `pub.*`.
- Signature HMAC des envois + clé d'idempotence.
- File d'attente persistante : une coupure Internet ne perd rien.

## 10. Sécurité applicative

| Risque | Contrôle |
|---|---|
| Vol de session | Cookie `HttpOnly`/`Secure`, expiration, révocation serveur |
| Force brute | Argon2id, verrouillage après 5 échecs, limitation de débit |
| Élévation de privilèges | RBAC serveur, tests d'autorisation par route |
| Injection SQL | Requêtes paramétrées (Drizzle), aucune concaténation |
| XSS | Échappement React, CSP stricte, pas de `dangerouslySetInnerHTML` |
| CSRF | Jeton anti-CSRF sur les mutations, `SameSite` |
| Upload malveillant | Liste blanche MIME + vérification magique, taille limitée, stockage hors web root, pas d'exécution |
| Traversée de chemin | Chemins dérivés de l'empreinte, jamais du nom utilisateur |
| Fuite de documents | Contrôle d'accès par document, liens signés à durée courte |
| Ransomware | Sauvegardes hors ligne, comptes à privilège minimal, mises à jour régulières |
| Accès réseau | VLAN, pare-feu, aucun port base exposé, SSH par clé |

**Le LAN n'est pas une zone de confiance.** Tout visiteur du Wi-Fi, tout appareil compromis, tout prestataire doit être traité comme non fiable.

## 11. Performance et dimensionnement

| Métrique | Cible |
|---|---|
| Utilisateurs simultanés | à mesurer (Q-003) |
| Œuvres | **non présumé** — à établir par l'inventaire initial (Q-003) |
| Documents / médias | **non présumé** — dérivé du volume réel d'œuvres |
| Latence API p95 (LAN) | < 300 ms |
| Affichage d'une liste de 50 œuvres | < 1 s |
| Génération d'un catalogue de 60 pages | < 60 s |
| Disponibilité | 99 % sur les heures d'ouverture |

**Aucun volume n'est inventé.** Le dimensionnement matériel et les tests de charge seront calibrés après l'inventaire initial réel (Q-003). Les cibles de latence restent des objectifs d'ingénierie, indépendants du volume.

**Matériel de départ (à ajuster après mesure)** : mini-PC 6 cœurs, 16 Go RAM, SSD NVMe 1 To, disque USB de sauvegarde, onduleur. Alternative : NAS + machine virtuelle.

## 12. Politique de migrations

- Le schéma de référence est `db/schema.sql` ; l'application utilise des **migrations versionnées** (Drizzle) générées à partir de ce schéma, jamais de modification manuelle en production.
- Chaque migration est :
  1. **testée sur une copie anonymisée** de la base avant application ;
  2. **appliquée en transaction** quand PostgreSQL le permet ;
  3. **précédée d'une sauvegarde** (`pg_dump` vérifié) ;
  4. **réversible ou accompagnée d'un plan de retour arrière** documenté.
- Les migrations destructrices (suppression de colonne, changement de type) sont interdites en une étape : on procède par ajout, double écriture, bascule, puis nettoyage.
- La procédure complète de recette (migrations, contraintes, permissions, sauvegardes, tests de sécurité) est décrite dans `docs/07-recette-phase1.md`.
- Le schéma doit être revalidé sur **PostgreSQL 16 natif** avant le sprint S1 : la validation actuelle repose sur PGlite (PostgreSQL 18 WASM), où `citext` est remplacé par `text`.

## 13. Protection des données personnelles

- Le cadre applicable est celui de la **Côte d'Ivoire** (loi n° 2013-450 relative à la protection des données à caractère personnel, autorité ARTCI) — **à confirmer avec un conseil juridique** avant toute publication externe.
- Données concernées : clients, invités, artistes, utilisateurs internes, livre d'or.
- Principes retenus : minimisation, finalité explicite, durée de conservation définie, droit d'accès et de rectification, journalisation des accès sensibles.
- Le livre d'or pseudonymise l'adresse IP (`ip_hash`) et modère avant publication.
- Aucun transfert de données personnelles vers le site public sans base légale et consentement documentés.
- Les exports de production sont anonymisés avant tout usage en `dev` ou `staging`.

## 14. Exploitation

| Opération | Procédure |
|---|---|
| Démarrage | `docker compose up -d`, contrôle des healthchecks |
| Mise à jour | sauvegarde → tirage de version → migrations → redémarrage → tests de fumée |
| Sauvegarde manuelle | script `backup/run.sh`, journalisée |
| Restauration | procédure W8, sur environnement isolé d'abord |
| Rotation des logs | `logrotate` / limites Docker |
| Certificats | renouvellement automatique, alerte à J-14 |
| Disque | alerte à 80 %, purge des variantes, archivage des médias |
| Incident | runbook : constat → isolement → restauration → rapport |

## 15. Environnements

| Environnement | Usage | Données |
|---|---|---|
| `dev` | Développement local | Données de démonstration |
| `staging` (optionnel) | Recette avant mise en production | Copie anonymisée |
| `prod` | Galerie | Données réelles, sauvegardées |

Aucune donnée réelle dans `dev`. Les exports de production sont anonymisés (noms, e-mails, téléphones).

## 16. Décisions techniques reportées

| Sujet | Échéance |
|---|---|
| Domaine public et stratégie TLS (Q-007) | Avant Phase 3 |
| Modèle de routeur / borne Wi-Fi (Q-005) | Avant Phase 3 |
| MFA pour les rôles sensibles | Phase 2 |
| Réplication ou WAL archiving (RPO < 24 h) | Après Phase 2 |
| Hébergement du site public | Phase 4 |
