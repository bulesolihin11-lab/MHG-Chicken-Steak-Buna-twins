-- Skema awal Fase 1 (PostgreSQL / Supabase-compatible)
-- MHG & King's Chicken Steak - Buna Twins

CREATE TABLE IF NOT EXISTS outlets (
  id BIGSERIAL PRIMARY KEY,
  code TEXT UNIQUE NOT NULL,
  name TEXT NOT NULL,
  address TEXT,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS roles (
  id BIGSERIAL PRIMARY KEY,
  code TEXT UNIQUE NOT NULL, -- kasir, grill_dapur, supervisor, manager, owner
  name TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS staff_profiles (
  id BIGSERIAL PRIMARY KEY,
  outlet_id BIGINT REFERENCES outlets(id),
  role_id BIGINT REFERENCES roles(id),
  full_name TEXT NOT NULL,
  pin_hash TEXT,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS menu_categories (
  id BIGSERIAL PRIMARY KEY,
  name TEXT NOT NULL,
  sort_order INT NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS menus (
  id BIGSERIAL PRIMARY KEY,
  category_id BIGINT REFERENCES menu_categories(id),
  sku TEXT UNIQUE NOT NULL,
  name TEXT NOT NULL,
  base_price NUMERIC(12,2) NOT NULL DEFAULT 0,
  cost_price NUMERIC(12,2) NOT NULL DEFAULT 0,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS ingredients (
  id BIGSERIAL PRIMARY KEY,
  sku TEXT UNIQUE NOT NULL,
  name TEXT NOT NULL,
  unit TEXT NOT NULL, -- gram, ml, pcs
  min_stock NUMERIC(12,3) NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS ingredient_batches (
  id BIGSERIAL PRIMARY KEY,
  outlet_id BIGINT REFERENCES outlets(id),
  ingredient_id BIGINT REFERENCES ingredients(id),
  batch_code TEXT NOT NULL,
  qty_remaining NUMERIC(12,3) NOT NULL DEFAULT 0,
  unit_cost NUMERIC(12,2) NOT NULL DEFAULT 0,
  expired_at DATE,
  received_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS recipes (
  id BIGSERIAL PRIMARY KEY,
  menu_id BIGINT REFERENCES menus(id) ON DELETE CASCADE,
  ingredient_id BIGINT REFERENCES ingredients(id),
  qty_per_serving NUMERIC(12,3) NOT NULL
);

CREATE TABLE IF NOT EXISTS orders (
  id BIGSERIAL PRIMARY KEY,
  outlet_id BIGINT REFERENCES outlets(id),
  cashier_id BIGINT REFERENCES staff_profiles(id),
  order_no TEXT UNIQUE NOT NULL,
  channel TEXT NOT NULL DEFAULT 'dine_in', -- dine_in, takeaway, delivery, ojol
  status TEXT NOT NULL DEFAULT 'open', -- open, paid, void
  subtotal NUMERIC(12,2) NOT NULL DEFAULT 0,
  discount_total NUMERIC(12,2) NOT NULL DEFAULT 0,
  tax_total NUMERIC(12,2) NOT NULL DEFAULT 0,
  grand_total NUMERIC(12,2) NOT NULL DEFAULT 0,
  void_reason TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS order_items (
  id BIGSERIAL PRIMARY KEY,
  order_id BIGINT REFERENCES orders(id) ON DELETE CASCADE,
  menu_id BIGINT REFERENCES menus(id),
  qty INT NOT NULL DEFAULT 1,
  unit_price NUMERIC(12,2) NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS payments (
  id BIGSERIAL PRIMARY KEY,
  order_id BIGINT REFERENCES orders(id) ON DELETE CASCADE,
  method TEXT NOT NULL, -- cash, qris, transfer, ewallet, ojol
  amount NUMERIC(12,2) NOT NULL DEFAULT 0,
  paid_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS stock_movements (
  id BIGSERIAL PRIMARY KEY,
  outlet_id BIGINT REFERENCES outlets(id),
  ingredient_id BIGINT REFERENCES ingredients(id),
  batch_id BIGINT REFERENCES ingredient_batches(id),
  movement_type TEXT NOT NULL, -- in, out_sale, waste, opname, adjustment
  qty_delta NUMERIC(12,3) NOT NULL,
  ref_note TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS daily_closings (
  id BIGSERIAL PRIMARY KEY,
  outlet_id BIGINT REFERENCES outlets(id),
  closing_date DATE NOT NULL,
  cash_expected NUMERIC(12,2) NOT NULL DEFAULT 0,
  cash_actual NUMERIC(12,2) NOT NULL DEFAULT 0,
  qris_total NUMERIC(12,2) NOT NULL DEFAULT 0,
  ojol_total NUMERIC(12,2) NOT NULL DEFAULT 0,
  variance NUMERIC(12,2) NOT NULL DEFAULT 0,
  is_balanced BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (outlet_id, closing_date)
);

CREATE TABLE IF NOT EXISTS audit_logs (
  id BIGSERIAL PRIMARY KEY,
  outlet_id BIGINT REFERENCES outlets(id),
  actor_id BIGINT REFERENCES staff_profiles(id),
  action TEXT NOT NULL, -- void, discount, drawer_open, sop_submit
  detail JSONB,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_orders_outlet_created ON orders(outlet_id, created_at);
CREATE INDEX IF NOT EXISTS idx_batches_expiry ON ingredient_batches(outlet_id, ingredient_id, expired_at);
CREATE INDEX IF NOT EXISTS idx_stock_movements_outlet ON stock_movements(outlet_id, created_at);
