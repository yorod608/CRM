# NEOFARM CRM — Suivi des Bons de Pré-commande

Système CRM agricole pour le suivi des bons de pré-commande, clients, livraisons, paiements et commissions ambassadeurs.

Construit sur **AgentDB** (PostgreSQL hébergé + interactive views HTML/JS).

## Fonctionnalités

- **Tableau de bord** — KPIs, bannière d'alertes, vues par région / culture / ambassadeur, tables paiements en attente, livraisons à venir.
- **Suivi des commissions** — calcul automatique par bon, filtres par période / ambassadeur / statut, actions (marquer payée, déduire, annuler).
- **Formulaire de saisie** — validation complète (référence unique, téléphone sénégalais, dates cohérentes, montants), crée client + bon + paiements + livraison + commission en une soumission.
- **Bon PDF imprimable** — modèle A4 professionnel (en-tête, articles, encadrés acompte/solde, signatures), export PDF natif via Ctrl+P.
- **Alertes automatiques** — paiements et livraisons en retard détectés via vues SQL.

## Structure du dépôt

```
.
├── schema/
│   ├── 01_schema.sql       # DDL : 6 tables + 2 vues + index
│   └── 02_seed_data.sql    # Données initiales (3 bons d'exemple)
├── apps/
│   ├── 01-dashboard/       # Tableau de bord (HTML + queries.sql)
│   ├── 02-commissions/     # Suivi des commissions
│   ├── 03-formulaire/      # Formulaire nouveau bon
│   └── 04-bon-pdf/         # Bon PDF imprimable
├── config/
│   └── layout.json         # Sidebar, vues par table, badges colorés
└── README.md
```

## Modèle de données

| Table | Rôle |
|---|---|
| `ambassadeurs` | Agents terrain (nom, téléphone, taux de commission) |
| `clients` | Producteurs (localité, région, culture, surface, cartographie sol) |
| `bons_precommande` | Bons (référence, prix, quantité, montant auto-calculé, statut) |
| `paiements` | Acompte + Solde par bon (avec échéance) |
| `livraisons` | Lieu, date prévue/effective, statut |
| `commissions` | 1 ligne par bon, calculée selon `taux_commission` × `total_ttc` |

Deux vues SQL `v_alertes_paiements` et `v_alertes_livraisons` détectent automatiquement les retards (échéance ou date prévue < aujourd'hui).

## Règles métier

- Référence unique au format `NF-AMB-AAAA-NNN` (ex: `NF-AMB-2026-001`)
- Acompte 50% (échéance = signature + 7 jours)
- Solde 50% (échéance = date de livraison prévue)
- Commission par défaut 5% du total TTC, période = mois de signature
- Téléphone sénégalais : 9 chiffres, préfixe 33/70/75/76/77/78

## Déploiement sur AgentDB

Ce projet est conçu pour tourner sur AgentDB ([agentdb.dev](https://agentdb.dev)) :

1. Créer un workspace vide
2. Exécuter `schema/01_schema.sql` puis `schema/02_seed_data.sql`
3. Créer 4 interactive views (scope workspace), copier les fichiers `index.html`
4. Pour chaque view, enregistrer les requêtes définies dans `queries.sql` via `agentdb_upsert_app_query`
5. Appliquer la configuration `config/layout.json` via `agentdb_update_layout_config`

## Réutiliser hors AgentDB

Les fichiers `index.html` utilisent l'API `window.agentdb` injectée par AgentDB. Pour les porter ailleurs :

- Remplacer `window.agentdb.executeQuery(name, params)` par votre couche d'API (REST/GraphQL/Supabase)
- Charger les SQL depuis `queries.sql` côté backend
- Le schéma PostgreSQL est standard et portable (à l'identique sur Supabase, Neon, Postgres local…)

## Source des données

Données d'exemple issues de `Bons_PreCommande_NEOFARM.xlsx` (3 bons, région Fatick, juin 2026, total 98 000 F CFA).

## Licence

À définir par le propriétaire du dépôt.
