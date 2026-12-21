-- Запуск один раз в новой базе PostgreSQL
BEGIN;
CREATE EXTENSION IF NOT EXISTS btree_gist;
CREATE SCHEMA cinema;
SET search_path = cinema, public;

CREATE TABLE movies (
  movie_id int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  title varchar(150) NOT NULL CHECK (btrim(title) <> ''),
  minutes smallint NOT NULL CHECK (minutes BETWEEN 1 AND 600),
  age_limit smallint NOT NULL CHECK (age_limit IN (0,6,12,16,18))
);
CREATE TABLE genres (
  genre_id int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name varchar(50) NOT NULL UNIQUE
);
CREATE TABLE movie_genres (
  movie_id int REFERENCES movies ON DELETE CASCADE,
  genre_id int REFERENCES genres ON DELETE RESTRICT,
  PRIMARY KEY (movie_id, genre_id)
);

CREATE TABLE halls (
  hall_id int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name varchar(50) NOT NULL UNIQUE
);
CREATE TABLE seats (
  hall_id int REFERENCES halls ON DELETE RESTRICT,
  row_no smallint CHECK (row_no > 0),
  seat_no smallint CHECK (seat_no > 0),
  PRIMARY KEY (hall_id, row_no, seat_no)
);
CREATE TABLE screenings (
  hall_id int REFERENCES halls ON DELETE RESTRICT,
  show_no int CHECK (show_no > 0),
  movie_id int NOT NULL REFERENCES movies ON DELETE RESTRICT,
  starts_at timestamptz NOT NULL,
  ends_at timestamptz NOT NULL,
  price numeric(8,2) NOT NULL CHECK (price BETWEEN 0 AND 999999.99),
  PRIMARY KEY (hall_id, show_no),
  CHECK (ends_at > starts_at),
  EXCLUDE USING gist (
    hall_id WITH =,
    tstzrange(starts_at, ends_at, '[)') WITH &&
  )
);

CREATE TABLE customers (
  customer_id int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name varchar(80) NOT NULL,
  phone varchar(16) NOT NULL UNIQUE
    CHECK (phone ~ '^[+][0-9]{10,15}$')
);
CREATE TABLE employees (
  employee_id int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name varchar(100) NOT NULL,
  login varchar(40) NOT NULL UNIQUE
);
CREATE TABLE orders (
  order_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  customer_id int REFERENCES customers ON DELETE SET NULL,
  employee_id int NOT NULL REFERENCES employees ON DELETE RESTRICT,
  sold_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE tickets (
  ticket_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  order_id bigint NOT NULL REFERENCES orders ON DELETE RESTRICT,
  hall_id int NOT NULL,
  show_no int NOT NULL,
  row_no smallint NOT NULL,
  seat_no smallint NOT NULL,
  paid numeric(8,2) NOT NULL CHECK (paid BETWEEN 0 AND 999999.99),
  returned_at timestamptz,
  FOREIGN KEY (hall_id, show_no)
    REFERENCES screenings ON DELETE RESTRICT,
  FOREIGN KEY (hall_id, row_no, seat_no)
    REFERENCES seats ON DELETE RESTRICT
);
CREATE UNIQUE INDEX one_active_seat
  ON tickets (hall_id, show_no, row_no, seat_no)
  WHERE returned_at IS NULL;
CREATE INDEX by_start ON screenings (starts_at);
CREATE INDEX by_movie ON screenings (movie_id, starts_at);
CREATE INDEX by_order ON tickets (order_id);
CREATE INDEX by_customer ON orders (customer_id, sold_at);

-- Время продажи и начала берём из связанных записей.
CREATE FUNCTION cinema.check_ticket() RETURNS trigger
LANGUAGE plpgsql SET search_path = cinema, pg_catalog AS $$
DECLARE
  sale timestamptz;
  opening timestamptz;
BEGIN
  SELECT sold_at INTO sale FROM orders
    WHERE order_id = NEW.order_id FOR SHARE;
  SELECT starts_at INTO opening FROM screenings
    WHERE hall_id = NEW.hall_id AND show_no = NEW.show_no
    FOR SHARE;
  IF sale >= opening THEN
    RAISE EXCEPTION 'Продажа закрыта';
  END IF;
  IF NEW.returned_at IS NOT NULL AND
     (NEW.returned_at < sale OR NEW.returned_at >= opening) THEN
    RAISE EXCEPTION 'Недопустимое время возврата';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER ticket_dates BEFORE INSERT OR UPDATE ON tickets
  FOR EACH ROW EXECUTE FUNCTION check_ticket();

-- Фиксируем время продажи и расписание после ввода.
CREATE FUNCTION cinema.fixed_time() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION 'Изменять время записи нельзя';
END $$;
CREATE TRIGGER fixed_sale BEFORE UPDATE OF sold_at ON orders
  FOR EACH ROW EXECUTE FUNCTION fixed_time();
CREATE TRIGGER fixed_show BEFORE UPDATE OF starts_at ON screenings
  FOR EACH ROW EXECUTE FUNCTION fixed_time();
COMMIT;
