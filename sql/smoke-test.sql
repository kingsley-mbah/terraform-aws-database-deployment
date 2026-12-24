-- Run only against the disposable appdb lab database.
-- Synthetic records, isolated schema; rollback leaves no persistent test table.
BEGIN;
CREATE SCHEMA portfolio_smoke;
CREATE TABLE portfolio_smoke.orders (
    order_id bigint PRIMARY KEY,
    customer_id bigint NOT NULL,
    status text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now()
);
INSERT INTO portfolio_smoke.orders (order_id, customer_id, status)
SELECT n, n % 100, 'open'
FROM generate_series(1, 10000) AS n;

CREATE INDEX orders_customer_id_idx ON portfolio_smoke.orders (customer_id);
ANALYZE portfolio_smoke.orders;
SELECT count(*) AS expected_10000 FROM portfolio_smoke.orders;
EXPLAIN (ANALYZE, BUFFERS)
SELECT order_id, status FROM portfolio_smoke.orders WHERE customer_id = 42;
ROLLBACK;
