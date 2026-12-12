-- Ингредиенты, остатки которых в кофейне ниже минимального порога.

SELECT ingredients.name,
       cafes.name,
       inventory.quantity
FROM coffeechain.inventory
JOIN coffeechain.ingredients
    ON inventory.ingredient_id = ingredients.id
JOIN coffeechain.cafes
    ON inventory.cafe_id = cafes.id
WHERE inventory.quantity < inventory.min_quantity;
