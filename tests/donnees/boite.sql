-- Petit exemple.
CREATE TABLE gens (id INTEGER PRIMARY KEY, nom TEXT);
CREATE TABLE ventes (id INTEGER, gens_id INTEGER REFERENCES gens (id), montant NUMERIC(10, 2));
INSERT INTO gens VALUES (1, 'L''Hermitte'), (2, NULL);
INSERT INTO ventes (gens_id, id, montant) VALUES (1, 1, -3.5), (2, 2, 1e3);
