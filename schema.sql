-- ===================================================================
-- Схема базы данных sportclub.db
-- ===================================================================
-- Порядок выполнения важен: сначала таблицы, потом индексы и триггеры.

-- -------------------------------------------------------------------
-- Таблицы
-- -------------------------------------------------------------------

-- 1. Участники клуба
CREATE TABLE "members" (
	id INTEGER NOT NULL,
	full_name TEXT NOT NULL,
	email TEXT NOT NULL CHECK (email LIKE '%_@_%_%'),
	phone TEXT NOT NULL,
	CONSTRAINT members_pk PRIMARY KEY (id)
);

-- 2. Тренеры
CREATE TABLE "trainers" (
	id INTEGER NOT NULL,
	ful_name TEXT NOT NULL,
	email TEXT NOT NULL CHECK (email LIKE '%_@_%_%'),
	phone TEXT NOT NULL,
	CONSTRAINT trainers_pk PRIMARY KEY (id)
);

-- 3. Занятия (планы тренировки)
CREATE TABLE "classes" (
	id INTEGER NOT NULL,
	name_classes TEXT NOT NULL,
	CONSTRAINT classes_pk PRIMARY KEY (id)
);

-- 4. Платежи
CREATE TABLE payments (
	id INTEGER NOT NULL,
	"data" TEXT NOT NULL,
	summa NUMERIC NOT NULL,
	trainers_id INTEGER NOT NULL,
	classes_id INTEGER NOT NULL,
	members_id INTEGER NOT NULL,
	CONSTRAINT payments_pk PRIMARY KEY (id),
	CONSTRAINT payments_classes_FK FOREIGN KEY (classes_id) REFERENCES classes(id) ON DELETE RESTRICT ON UPDATE CASCADE,
	CONSTRAINT payments_trainers_FK FOREIGN KEY (trainers_id) REFERENCES trainers(id) ON DELETE RESTRICT ON UPDATE CASCADE,
	CONSTRAINT payments_members_FK FOREIGN KEY (members_id) REFERENCES members(id) ON DELETE RESTRICT ON UPDATE CASCADE
);

-- 5. Посещения
CREATE TABLE "visit" (
	id INTEGER NOT NULL,
	"data" TEXT NOT NULL,
	time_start TEXT NOT NULL,
	time_finish TEXT NOT NULL CHECK (time_finish > time_start),
	members_id INTEGER NOT NULL,
	trainer_id INTEGER NOT NULL,
	classes_id INTEGER NOT NULL,
	payments_id INTEGER NOT NULL,
	CONSTRAINT visit_pk PRIMARY KEY (id),
	CONSTRAINT visit_members_FK FOREIGN KEY (members_id) REFERENCES members(id) ON DELETE RESTRICT ON UPDATE CASCADE,
	CONSTRAINT visit_trainers_FK FOREIGN KEY (trainer_id) REFERENCES trainers(id) ON DELETE RESTRICT ON UPDATE CASCADE,
	CONSTRAINT visit_classes_FK FOREIGN KEY (classes_id) REFERENCES classes(id) ON DELETE RESTRICT ON UPDATE CASCADE,
	CONSTRAINT visit_payments_FK FOREIGN KEY (payments_id) REFERENCES payments(id) ON DELETE RESTRICT ON UPDATE CASCADE
);

-- -------------------------------------------------------------------
-- Индексы
-- -------------------------------------------------------------------

CREATE UNIQUE INDEX classes_name_IDX ON classes (name_classes);

CREATE UNIQUE INDEX members_email_IDX ON members (email);

CREATE INDEX members_full_name_IDX ON members (full_name,phone);

CREATE UNIQUE INDEX members_phone_IDX ON members (phone);

CREATE UNIQUE INDEX trainers_email_IDX ON trainers (email);

CREATE INDEX trainers_ful_name_IDX ON trainers (ful_name);

CREATE UNIQUE INDEX trainers_phone_IDX ON trainers (phone);

-- -------------------------------------------------------------------
-- Триггеры
-- -------------------------------------------------------------------

CREATE TRIGGER payments_visit_match_upd
BEFORE UPDATE OF members_id, trainers_id, classes_id, "data" ON payments
WHEN EXISTS (
	SELECT 1 FROM visit v
	WHERE v.payments_id = OLD.id
	  AND (v.members_id <> NEW.members_id
	    OR v.trainer_id <> NEW.trainers_id
	    OR v.classes_id <> NEW.classes_id
	    OR v."data" < NEW."data"))
BEGIN
	SELECT RAISE(ABORT, 'Платёж нельзя изменить: по нему есть посещения с другими участником, тренером, планом или с более ранней датой');
END;

CREATE TRIGGER visit_payment_match_ins
BEFORE INSERT ON visit
WHEN EXISTS (
	SELECT 1 FROM payments p
	WHERE p.id = NEW.payments_id
	  AND (p.members_id <> NEW.members_id
	    OR p.trainers_id <> NEW.trainer_id
	    OR p.classes_id <> NEW.classes_id
	    OR p."data" > NEW."data"))
BEGIN
	SELECT RAISE(ABORT, 'Посещение не совпадает с платежом: участник, тренер и план должны быть как в платеже, а дата посещения — не раньше даты платежа');
END;

CREATE TRIGGER visit_payment_match_upd
BEFORE UPDATE ON visit
WHEN EXISTS (
	SELECT 1 FROM payments p
	WHERE p.id = NEW.payments_id
	  AND (p.members_id <> NEW.members_id
	    OR p.trainers_id <> NEW.trainer_id
	    OR p.classes_id <> NEW.classes_id
	    OR p."data" > NEW."data"))
BEGIN
	SELECT RAISE(ABORT, 'Посещение не совпадает с платежом: участник, тренер и план должны быть как в платеже, а дата посещения — не раньше даты платежа');
END;

CREATE TRIGGER visit_trainer_overlap_ins
BEFORE INSERT ON visit
WHEN EXISTS (
	SELECT 1 FROM visit v
	WHERE v.trainer_id = NEW.trainer_id
	  AND v."data" = NEW."data"
	  AND v.time_start < NEW.time_finish
	  AND NEW.time_start < v.time_finish)
BEGIN
	SELECT RAISE(ABORT, 'У тренера уже есть занятие в это время');
END;

CREATE TRIGGER visit_trainer_overlap_upd
BEFORE UPDATE ON visit
WHEN EXISTS (
	SELECT 1 FROM visit v
	WHERE v.id <> NEW.id
	  AND v.trainer_id = NEW.trainer_id
	  AND v."data" = NEW."data"
	  AND v.time_start < NEW.time_finish
	  AND NEW.time_start < v.time_finish)
BEGIN
	SELECT RAISE(ABORT, 'У тренера уже есть занятие в это время');
END;
