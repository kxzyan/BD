BEGIN;
SET search_path=cinema, public;
SET TIME ZONE 'Europe/Moscow';
CREATE TEMP TABLE results(test text, code text, detail text);
DO $$ BEGIN
  BEGIN
    INSERT INTO movie_genres VALUES (1,1);
    RAISE EXCEPTION USING ERRCODE='Z0001', MESSAGE='Ошибка проверки: Повтор жанра';
  EXCEPTION WHEN SQLSTATE '23505' THEN
    INSERT INTO results VALUES ('Повтор жанра', SQLSTATE, SQLERRM);
  END;
  BEGIN
    INSERT INTO movie_genres VALUES (99,1);
    RAISE EXCEPTION USING ERRCODE='Z0001', MESSAGE='Ошибка проверки: Неизвестный фильм';
  EXCEPTION WHEN SQLSTATE '23503' THEN
    INSERT INTO results VALUES ('Неизвестный фильм', SQLSTATE, SQLERRM);
  END;
  BEGIN
    INSERT INTO screenings VALUES (1,3,1,'2027-01-15 16:00','2027-01-15 18:00',300);
    RAISE EXCEPTION USING ERRCODE='Z0001', MESSAGE='Ошибка проверки: Занятый зал';
  EXCEPTION WHEN SQLSTATE '23P01' THEN
    INSERT INTO results VALUES ('Занятый зал', SQLSTATE, SQLERRM);
  END;
  BEGIN
    INSERT INTO screenings VALUES (2,3,1,'2027-01-17','2027-01-17',300);
    RAISE EXCEPTION USING ERRCODE='Z0001', MESSAGE='Ошибка проверки: Нулевой интервал';
  EXCEPTION WHEN SQLSTATE '23514' THEN
    INSERT INTO results VALUES ('Нулевой интервал', SQLSTATE, SQLERRM);
  END;
  BEGIN
    UPDATE tickets SET paid=-1 WHERE ticket_id=1;
    RAISE EXCEPTION USING ERRCODE='Z0001', MESSAGE='Ошибка проверки: Цена ниже нуля';
  EXCEPTION WHEN SQLSTATE '23514' THEN
    INSERT INTO results VALUES ('Цена ниже нуля', SQLSTATE, SQLERRM);
  END;
  BEGIN
    UPDATE tickets SET seat_no=4 WHERE ticket_id=3;
    RAISE EXCEPTION USING ERRCODE='Z0001', MESSAGE='Ошибка проверки: Чужое место';
  EXCEPTION WHEN SQLSTATE '23503' THEN
    INSERT INTO results VALUES ('Чужое место', SQLSTATE, SQLERRM);
  END;
  BEGIN
    UPDATE tickets SET seat_no=2 WHERE ticket_id=1;
    RAISE EXCEPTION USING ERRCODE='Z0001', MESSAGE='Ошибка проверки: Двойная продажа';
  EXCEPTION WHEN SQLSTATE '23505' THEN
    INSERT INTO results VALUES ('Двойная продажа', SQLSTATE, SQLERRM);
  END;
  BEGIN
    UPDATE tickets SET returned_at='2027-01-15 15:00' WHERE ticket_id=1;
    RAISE EXCEPTION USING ERRCODE='Z0001', MESSAGE='Ошибка проверки: Поздний возврат';
  EXCEPTION WHEN SQLSTATE 'P0001' THEN
    INSERT INTO results VALUES ('Поздний возврат', SQLSTATE, SQLERRM);
  END;
  BEGIN
    WITH x AS (INSERT INTO orders(employee_id,sold_at) VALUES (1,'2027-01-15 15:05') RETURNING order_id) INSERT INTO tickets(order_id,hall_id,show_no,row_no,seat_no,paid) SELECT order_id,1,1,2,1,350 FROM x;
    RAISE EXCEPTION USING ERRCODE='Z0001', MESSAGE='Ошибка проверки: Продажа после начала';
  EXCEPTION WHEN SQLSTATE 'P0001' THEN
    INSERT INTO results VALUES ('Продажа после начала', SQLSTATE, SQLERRM);
  END;
  BEGIN
    UPDATE customers SET phone='+70000000001' WHERE customer_id=2;
    RAISE EXCEPTION USING ERRCODE='Z0001', MESSAGE='Ошибка проверки: Повтор телефона';
  EXCEPTION WHEN SQLSTATE '23505' THEN
    INSERT INTO results VALUES ('Повтор телефона', SQLSTATE, SQLERRM);
  END;
END $$;
SELECT * FROM results;
ROLLBACK;
