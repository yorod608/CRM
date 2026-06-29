-- Queries pour le Bon de Commande (PDF)

-- @name list_bons
SELECT b.id, b.reference, c.nom_complet AS client, b.total_ttc, b.date_signature
FROM bons_precommande b JOIN clients c ON c.id=b.client_id
ORDER BY b.date_signature DESC NULLS LAST, b.id DESC;

-- @name bon_detail (params: bon_id integer)
SELECT
  b.id, b.reference, b.prix_unitaire, b.quantite_sacs, b.montant, b.remise_ambassadeur,
  b.total_ttc, b.date_signature, b.signataire_ambassadeur, b.modalite_paiement,
  b.remarques, b.commentaires, b.statut,
  c.nom_complet AS client_nom, c.telephone AS client_tel, c.localite AS client_localite,
  c.region AS client_region, c.type_culture, c.surface_cultivee_ha,
  a.nom AS ambassadeur_nom, a.telephone AS ambassadeur_tel,
  (SELECT json_agg(json_build_object('type',p.type_paiement,'montant',p.montant,'echeance',p.echeance,'statut',p.statut) ORDER BY p.type_paiement DESC)
     FROM paiements p WHERE p.bon_id=b.id) AS paiements,
  (SELECT row_to_json(l) FROM (SELECT lieu_livraison, mode_livraison, date_prevue, statut FROM livraisons WHERE bon_id=b.id LIMIT 1) l) AS livraison
FROM bons_precommande b
JOIN clients c ON c.id=b.client_id
LEFT JOIN ambassadeurs a ON a.id=b.ambassadeur_id
WHERE b.id=$1;
