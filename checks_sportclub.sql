-- ===================================================================
-- CHECK-запросы: база данных sportclub.db
-- ===================================================================
-- Каждый запрос самостоятельный, порядок выполнения любой.
-- Даты в базе хранятся текстом в формате ГГГГ-ММ-ДД, поэтому работают
-- функции date() и julianday().

-- 1. Кто сейчас имеет активный абонемент
-- Абонемент — это оплата занятия (payments). Срока действия абонемента
-- в базе нет, поэтому активным считается абонемент, оплаченный за последние 30 дней.
SELECT
    m.id,
    m.full_name,
    c.name_classes AS abonement,
    p."data" AS paid_on,
    p.summa
FROM payments p
JOIN members m ON m.id = p.members_id
JOIN classes c ON c.id = p.classes_id
WHERE p."data" >= date('now', '-30 days')
ORDER BY m.full_name, p."data" DESC;

-- 2. Сколько людей записано на занятия по датам
-- Запись на занятие в базе — это строка в visit.
SELECT
    v."data" AS visit_date,
    COUNT(DISTINCT v.members_id) AS people,
    COUNT(*) AS visits
FROM visit v
GROUP BY v."data"
ORDER BY v."data";

-- 2.1. То же с разбивкой по занятиям
SELECT
    v."data" AS visit_date,
    c.name_classes AS class_name,
    COUNT(DISTINCT v.members_id) AS people
FROM visit v
JOIN classes c ON c.id = v.classes_id
GROUP BY v."data", c.id, c.name_classes
ORDER BY v."data", people DESC, c.name_classes;

-- 3. Список тренеров и какие у них классы
-- Отдельной связи «тренер — класс» в базе нет, классы берутся
-- из платежей и посещений.
SELECT
    t.id,
    t.ful_name AS trainer,
    COUNT(x.classes_id) AS class_count,
    GROUP_CONCAT(x.name_classes, ', ') AS classes
FROM trainers t
LEFT JOIN (
    SELECT
        tc.trainer_id,
        tc.classes_id,
        c.name_classes
    FROM (
        SELECT trainers_id AS trainer_id, classes_id FROM payments
        UNION
        SELECT trainer_id, classes_id FROM visit
    ) tc
    JOIN classes c ON c.id = tc.classes_id
) x ON x.trainer_id = t.id
GROUP BY t.id, t.ful_name
ORDER BY t.ful_name;

-- 4. Участники, которые давно не посещали клуб
-- «Давно» — 30 дней без посещений и больше.
-- last_visit пустой: участник не пришёл ни разу.
SELECT
    m.id,
    m.full_name,
    MAX(v."data") AS last_visit,
    CAST(julianday(date('now')) - julianday(MAX(v."data")) AS INTEGER) AS days_ago
FROM members m
LEFT JOIN visit v ON v.members_id = m.id
GROUP BY m.id, m.full_name
HAVING MAX(v."data") IS NULL
    OR MAX(v."data") <= date('now', '-30 days')
ORDER BY last_visit;

-- 5. Топ-3 самых популярных занятий
-- Популярность — число посещений. При равенстве посещений место делится,
-- поэтому строк может быть больше трёх.
WITH popularity AS (
    SELECT
        c.id,
        c.name_classes,
        COUNT(v.id) AS visits,
        COUNT(DISTINCT v.members_id) AS members
    FROM classes c
    LEFT JOIN visit v ON v.classes_id = c.id
    GROUP BY c.id, c.name_classes
),
rated AS (
    SELECT
        name_classes,
        visits,
        members,
        RANK() OVER (ORDER BY visits DESC) AS place
    FROM popularity
)
SELECT
    place,
    name_classes,
    visits,
    members
FROM rated
WHERE place <= 3
ORDER BY place, name_classes;

-- 6. Сколько клуб заработал по видам абонементов
-- Вид абонемента — занятие из classes.
SELECT
    c.name_classes AS abonement,
    COUNT(p.id) AS payments,
    COUNT(DISTINCT p.members_id) AS members,
    SUM(p.summa) AS earned
FROM classes c
LEFT JOIN payments p ON p.classes_id = c.id
GROUP BY c.id, c.name_classes
ORDER BY earned DESC;

-- 7. Конфликты в расписании: у одного человека пересекаются занятия
-- Проверяются и участники, и тренеры.
-- Ожидаемый результат у корректной базы: пустой результат (0 строк).
SELECT
    'участник' AS role,
    m.full_name AS person,
    a."data" AS visit_date,
    a.id || ' (' || a.time_start || '-' || a.time_finish || ', ' || c1.name_classes || ')' AS visit_1,
    b.id || ' (' || b.time_start || '-' || b.time_finish || ', ' || c2.name_classes || ')' AS visit_2
FROM visit a
JOIN visit b
    ON b.members_id = a.members_id
   AND b."data" = a."data"
   AND a.id < b.id
   AND a.time_start < b.time_finish
   AND b.time_start < a.time_finish
JOIN members m ON m.id = a.members_id
JOIN classes c1 ON c1.id = a.classes_id
JOIN classes c2 ON c2.id = b.classes_id

UNION ALL

SELECT
    'тренер' AS role,
    t.ful_name AS person,
    a."data" AS visit_date,
    a.id || ' (' || a.time_start || '-' || a.time_finish || ', ' || c1.name_classes || ')' AS visit_1,
    b.id || ' (' || b.time_start || '-' || b.time_finish || ', ' || c2.name_classes || ')' AS visit_2
FROM visit a
JOIN visit b
    ON b.trainer_id = a.trainer_id
   AND b."data" = a."data"
   AND a.id < b.id
   AND a.time_start < b.time_finish
   AND b.time_start < a.time_finish
JOIN trainers t ON t.id = a.trainer_id
JOIN classes c1 ON c1.id = a.classes_id
JOIN classes c2 ON c2.id = b.classes_id
ORDER BY person, visit_date, visit_1;
