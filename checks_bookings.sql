-- ===================================================================
-- Проверка базы данных: bookings.db
-- ===================================================================

-- 1. Все пользователи
SELECT * FROM "user";

-- 2. Все слоты
SELECT * FROM slots;

-- 3. Все бронирования
SELECT * FROM bookings;

-- 4. Бронирования с именами пользователей (JOIN)
SELECT
    b.id,
    u.name AS user_name,
    s.time AS slot_time,
    s.id_premium,
    b.coment
FROM bookings b
JOIN "user" u ON b.user_id = u.id
JOIN slots s ON b.slot_id = s.id;

-- 5. Количество бронирований на пользователя
SELECT u.name, COUNT(b.id) AS booking_count
FROM "user" u
LEFT JOIN bookings b ON u.id = b.user_id
GROUP BY u.id, u.name;

-- 6. Премиальные бронирования
SELECT
    b.id,
    u.name AS user_name,
    s.time AS slot_time
FROM bookings b
JOIN "user" u ON b.user_id = u.id
JOIN slots s ON b.slot_id = s.id
WHERE s.id_premium = 1;


-- ===================================================================
-- Проверка базы данных: habits.db
-- ===================================================================

-- 7. Все пользователи
SELECT * FROM "user";

-- 8. Все привычки
SELECT * FROM habit;

-- 9. Привычки с именами пользователей (JOIN)
SELECT
    h.id,
    u.user_fullname,
    u.age,
    h.name AS habit_name,
    h.is_good,
    h.dais,
    h.finish_day
FROM habit h
JOIN "user" u ON h.user_id = u.id;

-- 10. Количество привычек на пользователя
SELECT u.user_fullname, COUNT(h.id) AS habit_count
FROM "user" u
LEFT JOIN habit h ON u.id = h.user_id
GROUP BY u.id, u.user_fullname;


-- ===================================================================
-- ПРОВЕРКА ЦЕЛОСТНОСТИ И КАЧЕСТВА ДАННЫХ
-- Ожидаемый результат у корректной базы: пустой результат (0 строк)
-- ===================================================================

-- ---------- bookings.db ----------

-- 11. Целостность файла базы (должно быть "ok")
PRAGMA integrity_check;

-- 12. Нарушенные внешние ключи (пусто = всё в порядке)
PRAGMA foreign_key_check;

-- 13. Бронирования без пользователя (битый user_id)
SELECT b.*
FROM bookings b
LEFT JOIN "user" u ON b.user_id = u.id
WHERE b.user_id IS NOT NULL AND u.id IS NULL;

-- 14. Бронирования без слота (битый slot_id)
SELECT b.*
FROM bookings b
LEFT JOIN slots s ON b.slot_id = s.id
WHERE b.slot_id IS NOT NULL AND s.id IS NULL;

-- 15. Бронирования с NULL в обязательных полях
SELECT * FROM bookings
WHERE user_id IS NULL OR slot_id IS NULL;

-- 16. Лишние пробелы и пустые строки в текстовых полях
SELECT id, '[' || time || ']' AS time_raw, length(time) AS len
FROM slots
WHERE time <> trim(time) OR time = '';

SELECT id, '[' || name || ']' AS name_raw
FROM "user"
WHERE name <> trim(name) OR name = '';

-- 17. Дубли слотов по времени (с нормализацией пробелов)
SELECT trim(time) AS time_norm, COUNT(*) AS cnt, GROUP_CONCAT(id) AS ids
FROM slots
GROUP BY trim(time)
HAVING COUNT(*) > 1;

-- 18. Слоты, забронированные несколькими пользователями
SELECT slot_id, COUNT(*) AS booking_count, GROUP_CONCAT(user_id) AS users
FROM bookings
GROUP BY slot_id
HAVING COUNT(*) > 1;

-- 19. id_premium вне допустимых значений (не 0 и не 1)
SELECT * FROM slots
WHERE id_premium IS NULL OR id_premium NOT IN (0, 1);

-- 20. Пользователи без единого бронирования
SELECT u.id, u.name
FROM "user" u
LEFT JOIN bookings b ON u.id = b.user_id
WHERE b.id IS NULL;

-- ---------- habits.db ----------

-- 21. Целостность файла базы (должно быть "ok")
PRAGMA integrity_check;

-- 22. Нарушенные внешние ключи (пусто = всё в порядке)
PRAGMA foreign_key_check;

-- 23. Привычки без пользователя (битый user_id)
SELECT h.*
FROM habit h
LEFT JOIN "user" u ON h.user_id = u.id
WHERE h.user_id IS NOT NULL AND u.id IS NULL;

-- 24. Дубли привычек у одного пользователя
SELECT user_id, trim(name) AS name_norm, COUNT(*) AS cnt, GROUP_CONCAT(id) AS ids
FROM habit
GROUP BY user_id, trim(name)
HAVING COUNT(*) > 1;

-- 25. Некорректный возраст (NULL, отрицательный или правдоподобно невозможный)
SELECT * FROM "user"
WHERE age IS NULL OR age <= 0 OR age > 120;

-- 26. Лишние пробелы и пустые строки в текстовых полях
SELECT id, '[' || user_fullname || ']' AS fullname_raw, length(user_fullname) AS len
FROM "user"
WHERE user_fullname <> trim(user_fullname) OR user_fullname = '';

SELECT id, user_id, '[' || name || ']' AS name_raw
FROM habit
WHERE name IS NULL OR name <> trim(name) OR name = '';

-- 27. Привычки без отметки "хорошая/плохая" или с неочевидным значением
SELECT id, name, is_good, typeof(is_good) AS value_type
FROM habit
WHERE is_good IS NULL OR is_good NOT IN (0, 1, 'да', 'нет', 'true', 'false');

-- 28. Обнулённое поле dais (похоже на незаполненное поле days)
SELECT id, name, dais
FROM habit
WHERE dais IS NULL OR dais <= 0;

-- 29. finish_day как UNIX-timestamp: дата окончания и статус
SELECT
    id,
    name,
    finish_day,
    datetime(finish_day, 'unixepoch', 'localtime') AS finish_datetime,
    CASE
        WHEN finish_day IS NULL THEN 'не задано'
        WHEN finish_day < strftime('%s', 'now') THEN 'просрочено'
        ELSE 'активно'
    END AS status
FROM habit;

-- 30. Пользователи без единой привычки
SELECT u.id, u.user_fullname
FROM "user" u
LEFT JOIN habit h ON u.id = h.user_id
WHERE h.id IS NULL;
