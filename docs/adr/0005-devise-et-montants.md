# ADR 0005 — Devise et montants (XOF)

- **Statut** : proposé
- **Date** : 2026-11-26

## Contexte

La galerie est implantée en **Côte d'Ivoire**. La devise locale est le **franc CFA (XOF)**, qui ne possède pas de subdivision couramment utilisée : 1 XOF = 1 unité, sans centime. Le corpus initial présumait à tort une devise zambienne (ZMW) et un stockage en « centimes », ce qui aurait produit des montants faux d'un facteur 100 et des factures incohérentes.

Par ailleurs, les commissions artistes ne sont pas uniformes : elles dépendent d'accords négociés, et le régime fiscal applicable n'est pas encore confirmé (Q-011).

## Décision

1. **Devise par défaut : `XOF`**, avec `currency.exponent = 0` dans les paramètres.
2. **Stockage en unités minimales** : colonnes `bigint` suffixées `_xof` (ex. `price_xof`), accompagnées d'un code `char(3)`.
3. **Aucune subdivision** : un montant `100 000` en base signifie `100 000 XOF`, jamais `1 000,00 XOF`.
4. **Aucun flottant** pour les montants ; calculs en entiers, arrondis explicites si nécessaire.
5. **Commissions paramétrables** par artiste ou par contrat (`commission_agreements` : taux, base `net`/`gross`, période, document), figées dans la vente à la confirmation.
6. **Fiscalité non présumée** : `tax.enabled = false`, `tax.rate = 0`, `tax.label = ""` par défaut. Les factures portent `subtotal_xof`, `tax_rate`, `tax_xof`, `tax_label`, `total_xof`.
7. **Fuseau** : `Africa/Abidjan` (UTC+0) pour l'affichage ; stockage en `timestamptz` UTC.

## Règles

- Le suffixe `_xof` remplace `_cents` partout pour éviter l'ambiguïté.
- `sales.net_xof` est une colonne **générée** (`price_xof − discount_xof`).
- `commission_xof <= net_xof` et `commission_entries.amount_xof <= base_xof`.
- `invoices.total_xof = subtotal_xof + tax_xof` (contrainte de table).
- `invoice_lines.total_xof = quantity × unit_price_xof` (contrainte de table).
- Aucune règle fiscale ivoirienne n'est codée en dur avant confirmation (Q-011).

## Conséquences

**Positives**
- Montants exacts, sans erreur d'échelle.
- Commissions adaptables à chaque artiste/contrat.
- Fiscalité activable sans migration de schéma.

**Négatives**
- Toute intégration future avec une devise à subdivision (EUR, USD) devra lire `currency.exponent` et non supposer 2 décimales.
- L'absence de règles fiscales par défaut impose une validation comptable avant la première facture réelle.

## Références

- `docs/02-modele-donnees.md` §1.1 et §3.8
- `docs/decisions.md` D-014, D-015, Q-011
- `db/schema.sql` (`settings`, `commission_agreements`, `sales`, `invoices`)
