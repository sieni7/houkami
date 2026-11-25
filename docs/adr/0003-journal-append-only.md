# ADR 0003 — Journal des mouvements append-only

- **Statut** : proposé
- **Date** : 2026-11-25

## Contexte

Le cœur métier est la traçabilité : savoir où est une œuvre, dans quel état, chez qui, et comment elle y est arrivée. Un simple champ « statut » mis à jour écrase l'histoire et rend tout litige insoluble. Les galeries perdent régulièrement la mémoire des prêts, des retours et des interventions.

## Décision

Le journal `artwork_movements` est **append-only** :

- Interdiction d'`UPDATE` et de `DELETE`, garantie par un trigger PostgreSQL.
- Toute erreur est corrigée par un **mouvement compensatoire** référençant l'original (`correction_of_id`).
- L'état courant (localisation, statut commercial) est **dérivé** du journal, jamais saisi directement.
- Chaque mouvement porte : type, date/heure, origine, destination, motif, responsable, partenaire éventuel, retour prévu, pièces justificatives.

## Conséquences

**Positives**
- Histoire complète et opposable (assurance, contentieux, audit).
- Reconstruction possible de l'état à n'importe quelle date.
- Détection des incohérences par recalcul.

**Négatives**
- Le volume croît indéfiniment (acceptable : quelques milliers de lignes par an).
- Les corrections sont moins intuitives : l'interface doit expliquer le mouvement compensatoire.
- Toute évolution du modèle exige de la prudence (pas de réécriture rétroactive).

## Mise en œuvre

```sql
CREATE TRIGGER artwork_movements_append_only
BEFORE UPDATE OR DELETE ON artwork_movements
FOR EACH ROW EXECUTE FUNCTION forbid_mutation();
```

Le même mécanisme protège `audit_log`.

## Alternatives écartées

| Alternative | Raison |
|---|---|
| Champ `status` mutable | Perte d'historique, litiges |
| Table d'audit générique seule | Ne porte pas la sémantique métier (prêt, atelier, constat) |
| Event sourcing intégral | Complexité disproportionnée pour la taille du projet |
