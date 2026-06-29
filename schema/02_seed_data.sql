-- =====================================================
-- NEOFARM CRM — Données initiales (seed)
-- Issues du fichier Bons_PreCommande_NEOFARM.xlsx
-- =====================================================

-- Ambassadeurs
INSERT INTO ambassadeurs (id, nom, telephone, region, taux_commission, actif) VALUES
(1, 'Bassirou Seck', '78 275 92 62', 'Fatick', 5.00, TRUE);
SELECT setval('ambassadeurs_id_seq', (SELECT MAX(id) FROM ambassadeurs));

-- Clients
INSERT INTO clients (id, nom_complet, telephone, localite, region, type_culture, surface_cultivee_ha, cartographie_analyse_sol, notes) VALUES
(1, 'Bassirou Seck', '78 275 92 62', 'Saloum DIANE', 'Fatick', 'Poivron', 2.00, TRUE, NULL),
(2, 'Cheikh Lamine Diop', '77 505 68 99', 'Keur Amath Sene', 'Fatick', 'Maraichage', 2.00, FALSE, 'Cartographie + Analyse sol à programmer'),
(3, 'Matar Diassé', '78 169 65 25', 'Thiamène Birane', 'Fatick', 'Poivron', NULL, FALSE, 'Cartographie + Analyse sol à programmer');
SELECT setval('clients_id_seq', (SELECT MAX(id) FROM clients));

-- Bons de pré-commande
INSERT INTO bons_precommande (id, reference, client_id, ambassadeur_id, prix_unitaire, quantite_sacs, remise_ambassadeur, total_ttc, date_signature, signataire_ambassadeur, modalite_paiement, remarques, commentaires, statut) VALUES
(1, 'NF-AMB-2026-001', 1, 1, 7000, 10, 0, 70000, '2026-06-17', 'BASSIROU SECK', 'Acompte 50% + solde à la livraison', 'Montant à déduire sur les commissions', NULL, 'Confirmé'),
(2, 'NF-AMB-2026-090', 2, 1, 7000, 2, 0, 14000, '2026-06-24', 'Cheikh Lamine Diop', 'Acompte 50% + solde à la livraison', 'Recouvrement à faire par Bassirou', 'Cartographie + Analyse sol à programmer', 'Confirmé'),
(3, 'NF-AMB-2026-002', 3, 1, 7000, 2, 0, 14000, '2026-06-24', 'Matar Diassé', 'Acompte 50% + solde à la livraison', 'Recouvrement à faire par Bassirou', 'Cartographie + Analyse sol à programmer', 'Confirmé');
SELECT setval('bons_precommande_id_seq', (SELECT MAX(id) FROM bons_precommande));

-- Paiements (acompte 50% + solde, échéances calculées)
INSERT INTO paiements (bon_id, type_paiement, montant, statut, echeance)
SELECT b.id, 'Acompte', b.total_ttc * 0.5, 'En attente',
       (b.date_signature + INTERVAL '7 days')::date
FROM bons_precommande b;

INSERT INTO paiements (bon_id, type_paiement, montant, statut, echeance)
SELECT b.id, 'Solde', b.total_ttc * 0.5, 'En attente',
       COALESCE((SELECT MIN(l.date_prevue) FROM livraisons l WHERE l.bon_id = b.id),
                (b.date_signature + INTERVAL '30 days')::date)
FROM bons_precommande b;

-- Livraisons (Départ lundi 29 juin 2026)
INSERT INTO livraisons (bon_id, lieu_livraison, mode_livraison, date_prevue, statut)
SELECT b.id, c.localite, 'Départ lundi 29 juin 2026', '2026-06-29', 'Planifiée'
FROM bons_precommande b JOIN clients c ON c.id = b.client_id;

-- Commissions (5% du total TTC pour Bassirou Seck)
INSERT INTO commissions (bon_id, ambassadeur_id, base_ttc, taux, montant, periode, statut)
SELECT b.id, b.ambassadeur_id, b.total_ttc,
       COALESCE(a.taux_commission, 5),
       ROUND(b.total_ttc * COALESCE(a.taux_commission, 5) / 100.0, 2),
       date_trunc('month', b.date_signature)::date,
       'À payer'
FROM bons_precommande b
LEFT JOIN ambassadeurs a ON a.id = b.ambassadeur_id
WHERE b.ambassadeur_id IS NOT NULL;
