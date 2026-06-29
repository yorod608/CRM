-- Queries pour le Suivi des Commissions

-- @name commissions_kpis (params: from_date text?, to_date text?, ambassadeur_id integer?)
SELECT
  COALESCE(SUM(montant),0) AS total,
  COALESCE(SUM(montant) FILTER (WHERE statut='À payer'),0) AS a_payer,
  COALESCE(SUM(montant) FILTER (WHERE statut='Payée'),0) AS payees,
  COALESCE(SUM(montant) FILTER (WHERE statut='Déduite'),0) AS deduites,
  COUNT(*) FILTER (WHERE statut='À payer') AS nb_a_payer
FROM commissions
WHERE ($1::date IS NULL OR periode >= $1)
  AND ($2::date IS NULL OR periode <= $2)
  AND ($3::int  IS NULL OR ambassadeur_id = $3);

-- @name commissions_par_ambassadeur (params: from_date text?, to_date text?)
SELECT a.id, a.nom, a.taux_commission,
  COUNT(c.id) AS nb_bons,
  COALESCE(SUM(c.base_ttc),0) AS base_ttc,
  COALESCE(SUM(c.montant),0) AS total,
  COALESCE(SUM(c.montant) FILTER (WHERE c.statut='À payer'),0) AS du,
  COALESCE(SUM(c.montant) FILTER (WHERE c.statut='Payée'),0) AS paye,
  COALESCE(SUM(c.montant) FILTER (WHERE c.statut='Déduite'),0) AS deduit
FROM ambassadeurs a
LEFT JOIN commissions c ON c.ambassadeur_id = a.id
  AND ($1::date IS NULL OR c.periode >= $1)
  AND ($2::date IS NULL OR c.periode <= $2)
GROUP BY a.id, a.nom, a.taux_commission
ORDER BY total DESC;

-- @name commissions_par_periode (params: ambassadeur_id integer?)
SELECT to_char(periode,'YYYY-MM') AS mois,
  COUNT(*) AS nb,
  SUM(montant) AS total,
  SUM(montant) FILTER (WHERE statut='À payer') AS du,
  SUM(montant) FILTER (WHERE statut='Payée') AS paye
FROM commissions
WHERE ($1::int IS NULL OR ambassadeur_id = $1)
GROUP BY periode
ORDER BY periode DESC;

-- @name commissions_detail (params: from_date text?, to_date text?, ambassadeur_id integer?, statut text?)
SELECT c.id, c.bon_id, b.reference, a.nom AS ambassadeur, cl.nom_complet AS client,
       c.base_ttc, c.taux, c.montant, c.statut,
       to_char(c.periode,'YYYY-MM') AS periode, c.date_paiement
FROM commissions c
JOIN bons_precommande b ON b.id = c.bon_id
LEFT JOIN ambassadeurs a ON a.id = c.ambassadeur_id
JOIN clients cl ON cl.id = b.client_id
WHERE ($1::date IS NULL OR c.periode >= $1)
  AND ($2::date IS NULL OR c.periode <= $2)
  AND ($3::int  IS NULL OR c.ambassadeur_id = $3)
  AND ($4::text IS NULL OR c.statut = $4)
ORDER BY c.periode DESC, c.id DESC;

-- @name list_ambassadeurs
SELECT id, nom FROM ambassadeurs WHERE actif ORDER BY nom;

-- @name marquer_payee (params: id integer)
UPDATE commissions SET statut='Payée', date_paiement=CURRENT_DATE, updated_at=NOW() WHERE id=$1 RETURNING id;

-- @name marquer_deduite (params: id integer)
UPDATE commissions SET statut='Déduite', date_paiement=CURRENT_DATE, updated_at=NOW() WHERE id=$1 RETURNING id;

-- @name remettre_a_payer (params: id integer)
UPDATE commissions SET statut='À payer', date_paiement=NULL, updated_at=NOW() WHERE id=$1 RETURNING id;
