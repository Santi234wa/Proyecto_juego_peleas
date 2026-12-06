-- Catálogo efectivo que consulta la tienda del juego.
SELECT id,name,kind,price,enabled,playable FROM shop_products;

-- Propietarios de productos.
SELECT p.name, s.name AS producto,
       CASE WHEN g.profile_id IS NULL THEN 'Compra u origen anterior'
            ELSE 'Concesion administrativa' END AS origen
FROM unlocks AS u
JOIN profiles AS p ON p.id=u.profile_id
JOIN shop_products AS s ON s.id=u.resource_id
LEFT JOIN admin_grants AS g ON g.profile_id=p.id AND g.product_id=s.id
WHERE u.category='shop/owned';

-- Auditoría incluso después de eliminar el perfil.
SELECT id,operation,target,item,previous,value,created_at,actor
FROM admin_audit ORDER BY id DESC;

-- Relaciones de integridad y estructura actual.
PRAGMA foreign_key_check;
PRAGMA integrity_check;
PRAGMA table_info(shop_products);
PRAGMA foreign_key_list(admin_grants);

-- Ejemplo de UPDATE parametrizado usado por el servicio.
-- UPDATE shop_products SET price=?,enabled=? WHERE id=?;
-- El servicio ejecuta además el INSERT de auditoría en la misma transacción.
-- Las acciones deben realizarse desde el panel para conservar respaldo y auditoría.
