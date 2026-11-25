# ADR 0002 — Identifiants, numéros et slugs

- **Statut** : proposé
- **Date** : 2026-11-25

## Contexte

Une œuvre est référencée dans des contextes très différents : base de données, étiquettes imprimées, QR codes, factures, catalogues, URL publiques. Un identifiant unique « à tout faire » finit toujours par poser problème : il fuit le volume, casse quand on migre, ou devient illisible pour l'humain.

## Décision

Trois identifiants distincts, avec des rôles séparés :

| Identifiant | Format | Usage | Stabilité |
|---|---|---|---|
| `id` technique | ULID (26 car.) | Clés étrangères, API interne | Immuable |
| `inventory_number` | `HG-AAAA-NNNN` | Étiquettes, documents, conversation | Immuable, non réutilisable |
| `slug` | `titre-artiste-AAAA` | URL publiques, QR codes | Immuable ; changement = redirection |

Le même principe s'applique aux artistes, expositions et factures (`FA-AAAA-NNNN`).

## Règles

1. Les ULID sont générés côté application, jamais par la base.
2. La numérotation d'inventaire utilise une table `counters` verrouillée par transaction ; aucun trou, aucune réutilisation, même en cas d'annulation.
3. Le slug est généré à la création, dédupliqué par suffixe (`-2`), puis **figé**. Toute modification crée une entrée dans `slug_redirects`.
4. Le QR code encode l'URL du slug, jamais l'ULID ni le numéro d'inventaire.
5. Un numéro d'inventaire erroné ne se corrige pas : il est retiré avec un motif et un nouveau numéro est attribué (traçabilité).

## Conséquences

- Les QR codes imprimés restent valides malgré les changements d'exposition, de salle ou de titre.
- Les URL publiques ne révèlent ni le volume d'œuvres ni l'ordre de création.
- Un léger surcoût de génération et de gestion des redirections, largement compensé par la robustesse.

## Alternatives écartées

| Alternative | Raison |
|---|---|
| UUID v4 partout | Non triable, illisible à l'oral, ne résout pas le besoin d'URL stable |
| Numéro d'inventaire comme clé primaire | Changement impossible, couplage fort, fuite d'information |
| Slug dérivé du titre à chaque affichage | URL instables, QR codes morts |
