-- Queries pour le Tableau de Bord NEOFARM
-- Chaque bloc -- @name définit une requête nommée (registered via agentdb_upsert_app_query)

-- @name kpis
SELECT
  (SELECT COUNT(*) FROM bons_precommande) AS nb_bons,
  (SELECT COUNT(*) FROM clients) AS nb_clients,
  (SELECT COUNT(*) FROM ambassadeurs WHERE actif) AS nb_ambassadeurs,
  COALESCE((SELECT SUM(total_ttc) FROM bons_precommande WHERE statut <> 'Annulé'),0) AS total_ttc,
  COALESCE((SELECT SUM(montant) FROM paiements WHERE statut='Payé'),0) AS total_encaisse,
  COALESCE((SELECT SUM(montant) FROM paiements WHERE statut='En attente'),0) AS total_du,
  COALESCE((SELECT SUM(montant) FROM paiements WHERE type_paiement='Acompte' AND statut='En attente'),0) AS acomptes_attente,
  (SELECT COUNT(*) FROM livraisons WHERE statut IN ('Planifiée','En cours')) AS livraisons_attente,
  (SELECT COUNT(*) FROM livraisons WHERE statut='Livrée') AS livraisons_faites,
  (SELECT COUNT(*) FROM clients WHERE cartographie_analyse_sol = FALSE) AS cartographies_a_programmer,
  (SELECT COUNT(*) FROM v_alertes_paiements) AS paiements_retard,
  COALESCE((SELECT SUM(montant) FROM v_alertes_paiements),0) AS montant_retard,
  (SELECT COUNT(*) FROM v_alertes_livraisons) AS livraisons_retard,
  COALESCE((SELECT SUM(montant) FROM commissions WHERE statut='À payer'),0) AS commissions_dues;

-- @name par_region
SELECT c.region AS label, COUNT(b.id) AS nb_bons, COALESCE(SUM(b.total_ttc),0)::numeric AS total_ttc
FROM bons_precommande b JOIN clients c ON c.id = b.client_id
GROUP BY c.region ORDER BY total_ttc DESC;

-- @name par_culture
SELECT c.type_culture AS label, COUNT(b.id) AS nb_bons,
       COALESCE(SUM(b.quantite_sacs),0) AS sacs,
       COALESCE(SUM(b.total_ttc),0)::numeric AS total_ttc
FROM bons_precommande b JOIN clients c ON c.id=b.client_id
GROUP BY c.type_culture ORDER BY total_ttc DESC;

-- @name par_ambassadeur
SELECT a.nom AS label,
       COUNT(b.id) AS nb_bons,
       COALESCE(SUM(b.total_ttc),0)::numeric AS total_ttc,
       COALESCE(SUM(b.total_ttc) * (a.taux_commission/100.0), 0)::numeric AS commission_estimee
FROM ambassadeurs a LEFT JOIN bons_precommande b ON b.ambassadeur_id=a.id
GROUP BY a.id, a.nom, a.taux_commission ORDER BY total_ttc DESC;

-- @name bons_recents
SELECT b.reference, c.nom_complet AS client, c.localite, c.region, c.type_culture,
       b.quantite_sacs, b.total_ttc, b.statut, b.date_signature
FROM bons_precommande b JOIN clients c ON c.id=b.client_id
ORDER BY b.date_signature DESC NULLS LAST, b.id DESC
LIMIT 20;

-- @name livraisons_prochaines
SELECT l.id, b.reference, c.nom_complet AS client, l.lieu_livraison,
       l.date_prevue, l.statut
FROM livraisons l
JOIN bons_precommande b ON b.id=l.bon_id
JOIN clients c ON c.id=b.client_id
WHERE l.statut IN ('Planifiée','En cours','Reportée')
ORDER BY l.date_prevue ASC NULLS LAST
LIMIT 10;

-- @name paiements_attente
SELECT p.id, b.reference, c.nom_complet AS client, p.type_paiement,
       p.montant, p.statut
FROM paiements p
JOIN bons_precommande b ON b.id=p.bon_id
JOIN clients c ON c.id=b.client_id
WHERE p.statut = 'En attente'
ORDER BY b.date_signature DESC NULLS LAST, p.type_paiement
LIMIT 20;

-- @name alertes_paiements
SELECT * FROM v_alertes_paiements ORDER BY jours_retard DESC LIMIT 20;

-- @name alertes_livraisons
SELECT * FROM v_alertes_livraisons ORDER BY jours_retard DESC LIMIT 20;
