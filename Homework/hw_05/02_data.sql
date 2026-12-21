BEGIN;
SET search_path = cinema, public;
SET TIME ZONE 'Europe/Moscow';
INSERT INTO movies (title, minutes, age_limit) VALUES
  ('Северный ветер', 105, 12), ('Робот на даче', 85, 6),
  ('После полуночи', 110, 16);
INSERT INTO genres (name) VALUES
  ('Драма'), ('Приключения'), ('Комедия'), ('Триллер');
INSERT INTO movie_genres VALUES
  (1,1), (1,2), (2,2), (2,3), (3,4);
INSERT INTO halls (name) VALUES ('Большой'), ('Малый');
INSERT INTO seats
SELECT h, r, s FROM generate_series(1,2) h
CROSS JOIN generate_series(1,2) r
CROSS JOIN generate_series(1,4) s
WHERE h = 1 OR s <= 3;

INSERT INTO screenings VALUES
  (1,1,1,'2027-01-15 15:00','2027-01-15 17:00',350),
  (1,2,3,'2027-01-15 17:00','2027-01-15 19:05',500),
  (2,1,2,'2027-01-15 15:00','2027-01-15 16:40',300),
  (2,2,1,'2027-01-16 12:00','2027-01-16 14:00',400);
INSERT INTO customers (name, phone) VALUES
  ('Анна','+70000000001'), ('Илья','+70000000002');
INSERT INTO employees (name, login) VALUES
  ('Олег Миронов','oleg'), ('Мария Соколова','maria');
INSERT INTO orders (customer_id, employee_id, sold_at) VALUES
  (1,1,'2027-01-15 10:00'), (NULL,2,'2027-01-15 11:00'),
  (2,1,'2027-01-15 12:00'), (1,2,'2027-01-15 13:00');
INSERT INTO tickets
  (order_id,hall_id,show_no,row_no,seat_no,paid) VALUES
  (1,1,1,1,1,350), (1,1,1,1,2,350), (2,2,1,2,3,300),
  (3,1,2,1,3,500), (3,1,2,1,4,500);
UPDATE tickets SET returned_at = '2027-01-15 12:30'
WHERE ticket_id = 2;
INSERT INTO tickets
  (order_id,hall_id,show_no,row_no,seat_no,paid)
VALUES (4,1,1,1,2,350);
COMMIT;
