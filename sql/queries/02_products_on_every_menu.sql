-- Пара кофейни и продукта уникальна в меню.
-- Сравниваем число кофеен с этим продуктом с числом всех кофеен.

SELECT p.name AS product, ct.name AS category
FROM coffeechain.products p
JOIN coffeechain.categories ct ON ct.id = p.category_id
JOIN coffeechain.menu m ON m.product_id = p.id
GROUP BY p.id, p.name, ct.name
HAVING COUNT(*) = (SELECT COUNT(*) FROM coffeechain.cafes);
