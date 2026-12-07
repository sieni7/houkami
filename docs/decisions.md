# Journal des décisions

> Toute décision structurante est datée, motivée et réversible via un nouvel enregistrement.
> Format : `D-xxx`. Les ADR détaillés se trouvent dans `docs/adr/`.
> Statuts : **actée** (validée par la direction), **proposée** (à valider), **hypothèse** (non confirmée, utilisée comme valeur par défaut révisable).

## Décisions actées

| Réf. | Date | Statut | Sujet | Décision | Motivation |
|---|---|---|---|---|---|
| D-001 | 2026-11-25 | actée | Infrastructure | Serveur local + synchronisation Internet | Fonctionnement garanti hors ligne ; Internet utilisé pour sauvegarde et publication |
| D-002 | 2026-11-25 | actée | Visibilité publique | Intranet d'abord, public en Phase 4 | Fiabiliser les données avant toute exposition externe |
| D-003 | 2026-11-25 | actée | Périmètre commercial | Ventes + réservations + facturation intégrées | Sous réserve d'une réalisation en Phase 2 ; Phase 1 couvre artistes, œuvres, inventaire, mouvements, prêts, expositions de base. Ventes et facturation pleinement en Phase 2. |
| D-004 | 2026-11-25 | actée | Utilisateurs | Plusieurs postes simultanés | Réalité de la galerie : direction, régie, commercial, accueil |
| D-005 | 2026-11-25 | actée | Langue | Français uniquement | Décision de la direction ; chaînes centralisées pour une évolution ultérieure |
| D-006 | 2026-11-25 | actée | Priorité métier | Inventaire + traçabilité des œuvres | La Phase 1 donne la priorité aux artistes, œuvres, inventaire et traçabilité. La Phase 1 comprend : 1. Gestion des artistes. 2. Gestion des œuvres. 3. Inventaire et localisation. 4. Journal et traçabilité des mouvements. 5. Prêts entrants et sortants. 6. Gestion de base des expositions et des installations. |
| D-014 | 2026-11-26 | actée | Localisation | Côte d'Ivoire ; devise `XOF`, fuseau `Africa/Abidjan`, pays `CI` | Implantation réelle de la Galerie Houkami Guyzagn ; aucune hypothèse zambienne ne subsiste |
| D-015 | 2026-11-26 | actée | Devise, commissions, fiscalité | Montants en XOF (exposant 0) ; commissions paramétrables par artiste ou contrat ; fiscalité configurable et **désactivée par défaut** | Éviter toute règle fiscale présumée ; permettre des accords de commission variables |
| D-016 | 2026-11-26 | actée | Identité légale | Informations juridiques de la galerie **laissées vides** jusqu'à confirmation ; aucune identité fictive | Une facture ne doit jamais porter une identité inventée |
| D-017 | 2026-11-26 | actée | Reprise de données | Inventaire initial + import progressif par lots ; **aucun volume présumé** | Les volumes réels ne sont pas connus ; l'import doit être contrôlable et reprenable |
| D-018 | 2026-11-26 | actée | Licence | Dépôt **sans licence** pour l'instant | Décision explicite : absence de licence = tous droits réservés par défaut |

## Hypothèses (non confirmées)

| Réf. | Date | Sujet | Hypothèse retenue | À confirmer |
|---|---|---|---|---|
| H-001 | 2026-11-26 | hypothèse | Priorité métier | Inventaire + traçabilité comme socle (contexte historique) | D-006 rétablie en décisions actées ; H-001 conservé en contexte historique |

## Décisions techniques proposées (à valider)

| Réf. | Statut | Sujet | Proposition | ADR |
|---|---|---|---|---|
| D-010 | proposée | Stack | TypeScript de bout en bout : Fastify + React + PostgreSQL + Docker | `adr/0001-stack-technique.md` |
| D-011 | proposée | Identifiants | ULID technique + numéro d'inventaire + slug public stable | `adr/0002-identifiants.md` |
| D-012 | proposée | Historique | Journal des mouvements append-only, état dérivé | `adr/0003-journal-append-only.md` |
| D-013 | proposée | Publication | Projection publique séparée + outbox | `adr/0004-frontiere-interne-public.md` |
| D-019 | proposée | Devise et montants | XOF sans subdivision, stockage en `bigint` d'unités minimales, suffixe `_xof` | `adr/0005-devise-et-montants.md` |

## Questions ouvertes

| Réf. | Question | Impact | Échéance | État |
|---|---|---|---|---|
| Q-001 | **Devise** et politique de prix (TTC/TVA, commissions artistes) ? | Modèle de données, factures, catalogues | Avant Phase 1 | **Partiellement tranchée** : XOF, commissions par accord, fiscalité configurable et désactivée par défaut (D-014, D-015). Reste à confirmer le régime fiscal (Q-011) |
| Q-002 | Adresse, identité légale et mentions des documents (factures) ? | Facturation, PDF | Avant Phase 2 | **En attente** : champs légaux vides (D-016). Aucune facture ne peut être émise avant complétion |
| Q-003 | Volume initial : nombre d'œuvres, d'artistes, de documents à reprendre ? | Migration, dimensionnement | Avant Phase 1 | **En attente** : aucun volume présumé ; à établir par l'inventaire initial (D-017) |
| Q-004 | Existe-t-il des données à importer (tableurs, photos, PDF) ? | Effort de reprise | Avant Phase 1 | **En attente** : import progressif prévu (D-017) ; sources et formats à confirmer |
| Q-005 | Modèle de routeur / borne Wi-Fi de la galerie ? | Portail captif (Phase 3) | Avant Phase 3 | Ouverte |
| Q-006 | Licence du code (propriétaire, MIT, autre) ? | Dépôt public | Avant première publication | **Tranchée provisoirement** : aucune licence pour l'instant (D-018) ; réévaluation possible |
| Q-007 | Nom de domaine public et hébergement du site (Phase 4) ? | Publication | Avant Phase 4 | Ouverte |
| Q-008 | Politique de conservation des données visiteurs (durée, base légale) ? | Livre d'or, conformité | Avant Phase 3 | Ouverte |
| Q-009 | Faut-il gérer les prêts **entrants** (œuvres d'autres collections) dès la Phase 1 ? | Modèle, workflows | Avant Phase 1 | **Fermée** : gestion des prêts entrants validée pour la Phase 1 ; voir W4 et CU-02 |
| Q-010 | Qui valide une remise commerciale et à partir de quel seuil ? | Permissions, ventes | Avant Phase 2 | Ouverte |
| Q-011 | Quel régime fiscal ivoirien s'applique (TVA, exonérations, mentions obligatoires) ? | Factures, conformité | Avant Phase 2 | **Ouverte** ; fiscalité désactivée par défaut |
| Q-012 | Quel cadre de protection des données confirmer (loi ivoirienne n° 2013-450, ARTCI) ? | Livre d'or, clients, conformité | Avant Phase 3 | **Ouverte** ; à valider juridiquement |

## Règles de gouvernance

1. Une décision actée ne se modifie pas : elle est **remplacée** par une nouvelle entrée qui référence l'ancienne.
2. Toute décision technique impactant les données exige un ADR.
3. Les questions ouvertes bloquantes doivent être tranchées avant le démarrage de la phase concernée.
4. Une hypothèse non confirmée ne doit jamais être présentée comme une décision actée.
