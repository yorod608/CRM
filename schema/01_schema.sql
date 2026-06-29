-- =====================================================
-- NEOFARM CRM — Schema PostgreSQL
-- Système de suivi des bons de pré-commande agricoles
-- =====================================================

-- Table des ambassadeurs (agents terrain)
CREATE TABLE ambassadeurs (
  id SERIAL PRIMARY KEY,
  nom TEXT NOT NULL UNIQUE,
  telephone TEXT,
  region TEXT,
  taux_commission NUMERIC(5,2) DEFAULT 5.00,
  actif BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP DEFAULT NOW()
);

-- Table des clients (producteurs)
CREATE TABLE clients (
  id SERIAL PRIMARY KEY,
  nom_complet TEXT NOT NULL,
  telephone TEXT,
  localite TEXT,
  region TEXT,
  type_culture TEXT,
  surface_cultivee_ha NUMERIC(8,2),
  cartographie_analyse_sol BOOLEAN DEFAULT FALSE,
  notes TEXT,
  created_at TIMESTAMP DEFAULT NOW()
);

-- Table des bons de pré-commande
CREATE TABLE bons_precommande (
  id SERIAL PRIMARY KEY,
  reference TEXT NOT NULL UNIQUE,
  client_id INTEGER REFERENCES clients(id) ON DELETE RESTRICT,
  ambassadeur_id INTEGER REFERENCES ambassadeurs(id) ON DELETE SET NULL,
  prix_unitaire NUMERIC(12,2) NOT NULL,
  quantite_sacs INTEGER NOT NULL,
  montant NUMERIC(14,2) GENERATED ALWAYS AS (prix_unitaire * quantite_sacs) STORED,
  remise_ambassadeur NUMERIC(14,2) DEFAULT 0,
  total_ttc NUMERIC(14,2) NOT NULL,
  date_signature DATE,
  signataire_ambassadeur TEXT,
  modalite_paiement TEXT,
  remarques TEXT,
  commentaires TEXT,
  statut TEXT DEFAULT 'En attente' CHECK (statut IN ('En attente','Confirmé','Livré','Annulé')),
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

-- Table des paiements
CREATE TABLE paiements (
  id SERIAL PRIMARY KEY,
  bon_id INTEGER NOT NULL REFERENCES bons_precommande(id) ON DELETE CASCADE,
  type_paiement TEXT NOT NULL CHECK (type_paiement IN ('Acompte','Solde','Autre')),
  montant NUMERIC(14,2) NOT NULL,
  date_paiement DATE,
  mode_paiement TEXT,
  statut TEXT DEFAULT 'En attente' CHECK (statut IN ('En attente','Payé','Annulé')),
  reference_transaction TEXT,
  notes TEXT,
  echeance DATE,
  created_at TIMESTAMP DEFAULT NOW()
);

-- Table des livraisons
CREATE TABLE livraisons (
  id SERIAL PRIMARY KEY,
  bon_id INTEGER NOT NULL REFERENCES bons_precommande(id) ON DELETE CASCADE,
  lieu_livraison TEXT,
  mode_livraison TEXT,
  date_prevue DATE,
  date_effective DATE,
  statut TEXT DEFAULT 'Planifiée' CHECK (statut IN ('Planifiée','En cours','Livrée','Reportée','Annulée')),
  notes TEXT,
  created_at TIMESTAMP DEFAULT NOW()
);

-- Table des commissions ambassadeurs
CREATE TABLE commissions (
  id SERIAL PRIMARY KEY,
  bon_id INTEGER NOT NULL UNIQUE REFERENCES bons_precommande(id) ON DELETE CASCADE,
  ambassadeur_id INTEGER REFERENCES ambassadeurs(id) ON DELETE SET NULL,
  base_ttc NUMERIC(14,2) NOT NULL,
  taux NUMERIC(5,2) NOT NULL,
  montant NUMERIC(14,2) NOT NULL,
  periode DATE NOT NULL,
  statut TEXT NOT NULL DEFAULT 'À payer' CHECK (statut IN ('À payer','Payée','Annulée','Déduite')),
  date_paiement DATE,
  notes TEXT,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

-- Index
CREATE INDEX idx_bons_client ON bons_precommande(client_id);
CREATE INDEX idx_bons_ambassadeur ON bons_precommande(ambassadeur_id);
CREATE INDEX idx_paiements_bon ON paiements(bon_id);
CREATE INDEX idx_livraisons_bon ON livraisons(bon_id);
CREATE INDEX idx_comm_ambassadeur ON commissions(ambassadeur_id);
CREATE INDEX idx_comm_periode ON commissions(periode);
CREATE INDEX idx_comm_statut ON commissions(statut);

-- Vues d'alertes
CREATE OR REPLACE VIEW v_alertes_paiements AS
SELECT p.id, p.bon_id, b.reference, c.nom_complet AS client,
       p.type_paiement, p.montant, p.echeance,
       (CURRENT_DATE - p.echeance) AS jours_retard
FROM paiements p
JOIN bons_precommande b ON b.id = p.bon_id
JOIN clients c ON c.id = b.client_id
WHERE p.statut = 'En attente'
  AND p.echeance IS NOT NULL
  AND p.echeance < CURRENT_DATE
  AND b.statut <> 'Annulé';

CREATE OR REPLACE VIEW v_alertes_livraisons AS
SELECT l.id, l.bon_id, b.reference, c.nom_complet AS client,
       l.lieu_livraison, l.date_prevue,
       (CURRENT_DATE - l.date_prevue) AS jours_retard
FROM livraisons l
JOIN bons_precommande b ON b.id = l.bon_id
JOIN clients c ON c.id = b.client_id
WHERE l.statut IN ('Planifiée','En cours','Reportée')
  AND l.date_prevue IS NOT NULL
  AND l.date_prevue < CURRENT_DATE
  AND b.statut <> 'Annulé';
