-- Totales por jugador, incluyendo perfiles sin partidas.
SELECT p.id, p.name, p.avatar, w.coins,
       COUNT(m.id) AS partidas_desde_integracion
FROM profiles AS p
LEFT JOIN wallets AS w ON w.profile_id = p.id
LEFT JOIN matches AS m ON m.profile_id = p.id
GROUP BY p.id, p.name, p.avatar, w.coins;

-- Recompensas de historia concedidas, sin duplicados por perfil y capítulo.
SELECT p.name, r.chapter_id
FROM chapter_rewards AS r
JOIN profiles AS p ON p.id = r.profile_id
WHERE r.claimed = 1
ORDER BY p.name, r.chapter_id;

-- Personajes y mapas desbloqueados.
SELECT p.name, u.category, u.resource_id
FROM unlocks AS u
JOIN profiles AS p ON p.id = u.profile_id
ORDER BY p.name, u.category;

-- Historial individual de nuevas partidas.
SELECT p.name, m.mode, m.fighter, m.winner, m.duration, m.played_at
FROM matches AS m
JOIN profiles AS p ON p.id = m.profile_id
ORDER BY m.played_at DESC;

-- Auditoría del saldo.
SELECT p.name, w.coins, COALESCE(SUM(c.delta), 0) AS saldo_segun_movimientos
FROM profiles AS p
JOIN wallets AS w ON w.profile_id = p.id
LEFT JOIN coin_movements AS c ON c.profile_id = p.id
GROUP BY p.id;

-- El saldo importado aparece como movimiento inicial.
-- La importación conserva el hash del archivo y la ruta de su respaldo.
SELECT p.name, i.source_hash, i.backup_path
FROM imports AS i JOIN profiles AS p ON p.id = i.profile_id;

PRAGMA integrity_check;
PRAGMA foreign_key_check;
