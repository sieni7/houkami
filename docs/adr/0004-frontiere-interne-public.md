# ADR 0004 — Frontière interne / public

- **Statut** : proposé
- **Date** : 2026-11-25

## Contexte

La galerie veut publier des œuvres, artistes et expositions sur Internet, tout en protégeant des données sensibles : prix d'achat, identité des acheteurs, notes internes, contrats, coordonnées. Une erreur de requête ou un `SELECT *` peut exposer irrémédiablement ces informations.

## Décision

Séparation stricte en trois niveaux et une projection :

1. **`internal`** — visible uniquement dans l'intranet authentifié.
2. **`publishable`** — candidat à la publication, validé par un humain.
3. **`public`** — publié, visible sur le site externe.

La publication passe par une **file d'attente** (`publication_outbox`) traitée par un worker qui construit un **payload en liste blanche**. Le site public lit un **schéma séparé** (`pub`), jamais la base interne.

## Règles

- Aucune connexion du site public à la base interne.
- Aucun `SELECT *` dans le worker de publication : sérialisation explicite champ par champ.
- Tests automatisés vérifiant l'absence de champs interdits dans `pub.*` (prix d'achat, `notes_internal`, `partner_id`, documents).
- Validation humaine obligatoire ; double contrôle optionnel (`publication.dual_control`).
- Retrait immédiat possible ; les événements en attente survivent aux coupures Internet.
- Signature HMAC et clé d'idempotence pour les envois.

## Conséquences

**Positives**
- Une erreur de code ne peut pas exposer la base entière.
- Le site public peut être hébergé ailleurs, redémarrage indépendant.
- La publication est auditable et réversible.

**Négatives**
- Duplication maîtrisée des données publiques.
- Latence de synchronisation (acceptable : quelques minutes).
- Nécessité de maintenir un mapping explicite.

## Alternatives écartées

| Alternative | Raison |
|---|---|
| Vues SQL exposées directement | Trop facile à élargir par erreur, pas d'audit de publication |
| Même base, drapeau `is_public` | Un oubli de filtre expose tout ; pas de validation |
| Export manuel de fichiers | Fonctionne mais ne permet pas le retrait rapide ni la traçabilité |
