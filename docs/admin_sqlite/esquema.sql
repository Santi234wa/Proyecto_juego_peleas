PRAGMA foreign_keys=ON;

CREATE TABLE profiles (id TEXT PRIMARY KEY, name TEXT NOT NULL, avatar TEXT NOT NULL, revision INTEGER NOT NULL DEFAULT 0);

CREATE TABLE wallets (profile_id TEXT PRIMARY KEY REFERENCES profiles(id) ON DELETE CASCADE, coins INTEGER NOT NULL CHECK(coins>=0));

CREATE TABLE profile_values (profile_id TEXT REFERENCES profiles(id) ON DELETE CASCADE, section TEXT, key TEXT, value BLOB NOT NULL, PRIMARY KEY(profile_id,section,key));

CREATE TABLE statistics (profile_id TEXT REFERENCES profiles(id) ON DELETE CASCADE, metric TEXT, value REAL NOT NULL, PRIMARY KEY(profile_id,metric));

CREATE TABLE unlocks (profile_id TEXT REFERENCES profiles(id) ON DELETE CASCADE, category TEXT, resource_id TEXT, PRIMARY KEY(profile_id,category,resource_id));

CREATE TABLE chapter_rewards (profile_id TEXT REFERENCES profiles(id) ON DELETE CASCADE, chapter_id TEXT, claimed INTEGER NOT NULL CHECK(claimed IN (0,1)), PRIMARY KEY(profile_id,chapter_id));

CREATE TABLE coin_movements (id INTEGER PRIMARY KEY, profile_id TEXT NOT NULL REFERENCES profiles(id), delta INTEGER NOT NULL, balance INTEGER NOT NULL CHECK(balance>=0), created_at TEXT NOT NULL);

CREATE TABLE matches (id TEXT PRIMARY KEY, profile_id TEXT NOT NULL REFERENCES profiles(id), mode TEXT NOT NULL, fighter TEXT NOT NULL, winner TEXT NOT NULL, duration REAL, played_at TEXT NOT NULL);

CREATE TABLE imports (profile_id TEXT PRIMARY KEY REFERENCES profiles(id), source_hash TEXT NOT NULL, backup_path TEXT NOT NULL);

CREATE TABLE shop_products (id TEXT PRIMARY KEY, name TEXT NOT NULL, kind TEXT NOT NULL, price INTEGER NOT NULL CHECK(price>=0), enabled INTEGER NOT NULL CHECK(enabled IN (0,1)), playable INTEGER NOT NULL DEFAULT 0);

CREATE TABLE admin_audit (id INTEGER PRIMARY KEY, operation TEXT NOT NULL, target TEXT NOT NULL, item TEXT NOT NULL, previous TEXT, value TEXT, created_at TEXT NOT NULL, actor TEXT NOT NULL);

CREATE TABLE admin_grants (profile_id TEXT REFERENCES profiles(id) ON DELETE CASCADE, product_id TEXT REFERENCES shop_products(id), PRIMARY KEY(profile_id,product_id));

CREATE TABLE deleted_profiles (id TEXT PRIMARY KEY, deleted_at TEXT NOT NULL);
