-- Queries pour le Formulaire Nouveau Bon de Pré-commande

-- @name list_ambassadeurs
SELECT id, nom FROM ambassadeurs WHERE actif ORDER BY nom;

-- @name list_ambassadeurs_detail
SELECT id, nom, taux_commission FROM ambassadeurs WHERE actif ORDER BY nom;

-- @name next_reference
SELECT 'NF-AMB-2026-' || LPAD((COALESCE(MAX(
   NULLIF(regexp_replace(reference, '\D','','g'),'')::int
), 0) + 1)::text, 3, '0') AS suggestion
FROM bons_precommande
WHERE reference ~ '^NF-AMB-2026-\d+$';

-- @name check_reference (params: reference text)
SELECT 1 FROM bons_precommande WHERE reference=$1 LIMIT 1;

-- @name insert_client (params: nom_complet text, telephone text?, localite text?, region text?, type_culture text?, surface_cultivee_ha float?, cartographie_analyse_sol boolean?, notes text?)
INSERT INTO clients (nom_complet, telephone, localite, region, type_culture, surface_cultivee_ha, cartographie_analyse_sol, notes)
VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
RETURNING id;

-- @name insert_bon (params: reference text, client_id integer, ambassadeur_id integer?, prix_unitaire float, quantite_sacs integer, total_ttc float, date_signature text?, signataire_ambassadeur text?, modalite_paiement text?, remarques text?, commentaires text?, statut text)
INSERT INTO bons_precommande (reference, client_id, ambassadeur_id, prix_unitaire, quantite_sacs, total_ttc,
                              date_signature, signataire_ambassadeur, modalite_paiement, remarques, commentaires, statut)
VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12)
RETURNING id, total_ttc;

-- @name insert_paiement (params: bon_id integer, type_paiement text, montant float, echeance text?)
INSERT INTO paiements (bon_id, type_paiement, montant, statut, echeance)
VALUES ($1, $2, $3, 'En attente', $4) RETURNING id;

-- @name insert_livraison (params: bon_id integer, lieu_livraison text?, mode_livraison text?, date_prevue text?)
INSERT INTO livraisons (bon_id, lieu_livraison, mode_livraison, date_prevue, statut)
VALUES ($1, $2, $3, $4, 'Planifiée') RETURNING id;

-- @name insert_commission (params: bon_id integer, ambassadeur_id integer, base_ttc float, date_sig text)
INSERT INTO commissions (bon_id, ambassadeur_id, base_ttc, taux, montant, periode, statut)
SELECT $1, $2, $3, a.taux_commission, ROUND($3 * a.taux_commission/100.0, 2),
       date_trunc('month', $4::date)::date, 'À payer'
FROM ambassadeurs a WHERE a.id = $2
RETURNING id;
