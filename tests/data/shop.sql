-- Small example.
CREATE TABLE clients (id INTEGER PRIMARY KEY, name TEXT);
CREATE TABLE sales (id INTEGER, client_id INTEGER REFERENCES clients (id), amount NUMERIC(10, 2));
INSERT INTO clients VALUES (1, 'L''Hermitte'), (2, NULL);
INSERT INTO sales (client_id, id, amount) VALUES (1, 1, -3.5), (2, 2, 1e3);
