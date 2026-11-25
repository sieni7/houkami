# ADR 0001 — Stack technique

- **Statut** : proposé
- **Date** : 2026-11-25
- **Décideurs** : Direction, développement

## Contexte

Le système doit fonctionner sur un serveur local, sans dépendance à Internet, avec une équipe de 5 à 10 utilisateurs, et couvrir à terme gestion, PDF, portail captif et publication externe. L'équipe de développement est réduite et assistée par IA : la lisibilité et la stabilité priment sur l'originalité.

## Décision

- **TypeScript strict** de bout en bout.
- **Fastify 5 + Zod** pour l'API.
- **PostgreSQL 16** avec migrations SQL versionnées (Drizzle ORM).
- **React 19 + Vite + TanStack Router/Query** pour l'interface.
- **Playwright** pour la génération PDF (HTML/CSS → PDF).
- **Docker Compose** et **Caddy 2** pour le déploiement et le TLS.
- **pnpm workspaces** pour le monorepo.

## Conséquences

**Positives**
- Un seul langage : types partagés entre API, interface et PDF.
- PostgreSQL couvre contraintes, index partiels, JSONB et recherche plein texte.
- Déploiement reproductible sur une seule machine.
- Écosystème mature, documentation abondante, remplacement aisé de chaque brique.

**Négatives**
- Deux processus (API + worker) à superviser.
- Chromium embarqué pour le PDF : image Docker plus lourde (~500 Mo).
- Pas de framework « tout-en-un » : discipline nécessaire sur la structure.

## Alternatives écartées

| Alternative | Raison du rejet |
|---|---|
| Next.js full-stack | Complexité de déploiement LAN, mélange rendu serveur/client, moins adapté à une SPA interne |
| Django / Python | Deux langages, perte du typage partagé |
| SQLite | Concurrence en écriture insuffisante pour plusieurs postes, pas de rôles fins |
| MongoDB | Contraintes métier fortes, besoin de transactions et d'intégrité relationnelle |
| Cloud managé | Contraire à l'exigence LAN-first |

## Révision

À revoir si : plus de 50 utilisateurs simultanés, besoin de temps réel poussé, ou contrainte matérielle empêchant Chromium.
