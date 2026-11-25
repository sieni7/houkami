# Journal des décisions

> Toute décision structurante est datée, motivée et réversible via un nouvel enregistrement.
> Format : `D-xxx`. Les ADR détaillés se trouvent dans `docs/adr/`.

## Décisions actées

| Réf. | Date | Sujet | Décision | Motivation |
|---|---|---|---|---|
| D-001 | 2026-11-25 | Infrastructure | Serveur local + synchronisation Internet | Fonctionnement garanti hors ligne ; Internet utilisé pour sauvegarde et publication |
| D-002 | 2026-11-25 | Visibilité publique | Intranet d'abord, public en Phase 4 | Fiabiliser les données avant toute exposition externe |
| D-003 | 2026-11-25 | Périmètre commercial | Ventes + réservations + facturation intégrées | Éviter la double saisie et les écarts de prix |
| D-004 | 2026-11-25 | Utilisateurs | Plusieurs postes simultanés (5–10) | Réalité de la galerie : direction, régie, commercial, accueil |
| D-005 | 2026-11-25 | Langue | Français uniquement | Décision de la direction ; chaînes centralisées pour une évolution ultérieure |
| D-006 | 2026-11-25 | Priorité métier | Inventaire + traçabilité | Socle dont dépendent expositions, ventes et publication — **à confirmer** |

## Décisions techniques proposées (à valider)

| Réf. | Sujet | Proposition | ADR |
|---|---|---|---|
| D-010 | Stack | TypeScript de bout en bout : Fastify + React + PostgreSQL + Docker | `adr/0001-stack-technique.md` |
| D-011 | Identifiants | ULID technique + numéro d'inventaire + slug public stable | `adr/0002-identifiants.md` |
| D-012 | Historique | Journal des mouvements append-only, état dérivé | `adr/0003-journal-append-only.md` |
| D-013 | Publication | Projection publique séparée + outbox | `adr/0004-frontiere-interne-public.md` |

## Questions ouvertes

| Réf. | Question | Impact | Échéance |
|---|---|---|---|
| Q-001 | **Devise** et politique de prix (TTC/TVA, commissions artistes) ? | Modèle de données, factures, catalogues | Avant Phase 1 |
| Q-002 | Adresse, identité légale et mentions des documents (factures) ? | Facturation, PDF | Avant Phase 2 |
| Q-003 | Volume initial : nombre d'œuvres, d'artistes, de documents à reprendre ? | Migration, dimensionnement | Avant Phase 1 |
| Q-004 | Existe-t-il des données à importer (tableurs, photos, PDF) ? | Effort de reprise | Avant Phase 1 |
| Q-005 | Modèle de routeur / borne Wi-Fi de la galerie ? | Portail captif (Phase 3) | Avant Phase 3 |
| Q-006 | Licence du code (propriétaire, MIT, autre) ? | Dépôt public | Avant première publication |
| Q-007 | Nom de domaine public et hébergement du site (Phase 4) ? | Publication | Avant Phase 4 |
| Q-008 | Politique de conservation des données visiteurs (durée, base légale) ? | Livre d'or, conformité | Avant Phase 3 |
| Q-009 | Faut-il gérer les prêts **entrants** (œuvres d'autres collections) dès la Phase 1 ? | Modèle, workflows | Avant Phase 1 |
| Q-010 | Qui valide une remise commerciale et à partir de quel seuil ? | Permissions, ventes | Avant Phase 2 |

## Règles de gouvernance

1. Une décision actée ne se modifie pas : elle est **remplacée** par une nouvelle entrée qui référence l'ancienne.
2. Toute décision technique impactant les données exige un ADR.
3. Les questions ouvertes bloquantes doivent être tranchées avant le démarrage de la phase concernée.
