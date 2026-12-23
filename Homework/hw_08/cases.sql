-- Каждая модель временная. После просмотра результатов выполняется откат.
BEGIN;
CREATE TEMP TABLE users_list (id int PRIMARY KEY, full_name text NOT NULL, email text UNIQUE, phone text);
CREATE TEMP TABLE roles_list (code text PRIMARY KEY);
CREATE TEMP TABLE user_roles (
  person_id int REFERENCES users_list, role_code text REFERENCES roles_list,
  PRIMARY KEY(person_id,role_code)
);
CREATE TEMP TABLE authors (id int PRIMARY KEY, full_name text NOT NULL, birth_date date);
CREATE TEMP TABLE books (id int PRIMARY KEY, title text NOT NULL, year_published int, isbn text UNIQUE NOT NULL);
CREATE TEMP TABLE genres (id int PRIMARY KEY, name text UNIQUE NOT NULL);
CREATE TEMP TABLE book_authors (
  book_id int REFERENCES books, author_id int REFERENCES authors,
  PRIMARY KEY(book_id,author_id)
);
CREATE TEMP TABLE book_genres (
  book_id int REFERENCES books, genre_id int REFERENCES genres,
  PRIMARY KEY(book_id,genre_id)
);
CREATE TEMP TABLE copies (
  inventory_no text PRIMARY KEY, book_id int NOT NULL REFERENCES books,
  condition text NOT NULL, shelf text NOT NULL
);
CREATE TEMP TABLE loans (
  id int PRIMARY KEY, inventory_no text NOT NULL REFERENCES copies,
  reader_id int NOT NULL, staff_id int NOT NULL,
  reader_role text GENERATED ALWAYS AS ('reader'::text) STORED,
  staff_role text GENERATED ALWAYS AS ('staff'::text) STORED,
  issued date NOT NULL, due date NOT NULL, returned date,
  FOREIGN KEY(reader_id,reader_role) REFERENCES user_roles,
  FOREIGN KEY(staff_id,staff_role) REFERENCES user_roles,
  CHECK(due >= issued AND (returned IS NULL OR returned >= issued))
);
CREATE UNIQUE INDEX one_open_loan ON loans(inventory_no) WHERE returned IS NULL;

INSERT INTO users_list(id,full_name) VALUES (1,'Иван Белов'),(2,'Анна Романова');
INSERT INTO roles_list VALUES ('reader'),('staff');
INSERT INTO user_roles VALUES (1,'reader'),(2,'reader'),(2,'staff');
INSERT INTO authors(id,full_name) VALUES (1,'Ирина Орлова'),(2,'Павел Фомин');
INSERT INTO books VALUES (1,'Город на воде',2025,'9785000000018');
INSERT INTO genres VALUES (1,'Краеведение'),(2,'История');
INSERT INTO book_authors VALUES (1,1),(1,2);
INSERT INTO book_genres VALUES (1,1),(1,2);
INSERT INTO copies VALUES ('A-01',1,'Хорошее','Б-2'),('A-02',1,'Новое','Б-3');
INSERT INTO loans(id,inventory_no,reader_id,staff_id,issued,due,returned)
VALUES (1,'A-01',1,2,'2026-11-01','2026-11-15','2026-11-14'),
       (2,'A-01',1,2,'2026-12-01','2026-12-15',NULL);
SELECT title,inventory_no FROM copies c JOIN books b ON b.id=c.book_id
WHERE NOT EXISTS (SELECT 1 FROM loans l WHERE l.inventory_no=c.inventory_no AND returned IS NULL);
SELECT full_name, inventory_no, DATE '2026-12-23'-due AS days_late
FROM loans JOIN users_list ON reader_id=users_list.id
WHERE returned IS NULL AND due < DATE '2026-12-23';

CREATE TEMP TABLE branches (id int PRIMARY KEY, name text NOT NULL, district text NOT NULL);
CREATE TEMP TABLE agents (
  id int PRIMARY KEY, branch_id int NOT NULL REFERENCES branches,
  full_name text NOT NULL, phone text, rate numeric(5,2) CHECK(rate BETWEEN 0 AND 100)
);
CREATE TEMP TABLE clients (id int PRIMARY KEY, full_name text NOT NULL, phone text, passport text UNIQUE);
CREATE TEMP TABLE properties (
  id int PRIMARY KEY, branch_id int NOT NULL REFERENCES branches,
  address text NOT NULL, area numeric NOT NULL CHECK(area>0), kind text NOT NULL,
  floor_no int, floors int, land_area numeric, purpose text,
  CHECK (CASE kind
    WHEN 'flat' THEN floor_no IS NOT NULL AND floors IS NOT NULL AND floor_no BETWEEN 1 AND floors AND land_area IS NULL AND purpose IS NULL
    WHEN 'house' THEN land_area IS NOT NULL AND land_area>0 AND floor_no IS NULL AND floors IS NULL AND purpose IS NULL
    WHEN 'business' THEN nullif(trim(purpose),'') IS NOT NULL AND floor_no IS NULL AND floors IS NULL AND land_area IS NULL
    ELSE false END)
);
CREATE TEMP TABLE visits (
  id int PRIMARY KEY, property_id int NOT NULL REFERENCES properties,
  agent_id int NOT NULL REFERENCES agents, client_id int NOT NULL REFERENCES clients,
  visited_at timestamp NOT NULL, UNIQUE(property_id,agent_id,client_id,visited_at)
);
CREATE TEMP TABLE deals (
  id int PRIMARY KEY, property_id int NOT NULL REFERENCES properties,
  kind text NOT NULL CHECK(kind IN ('sale','rent')), made_on date NOT NULL,
  UNIQUE(id,kind)
);
CREATE TEMP TABLE deal_clients (
  deal_id int, kind text NOT NULL, client_id int REFERENCES clients, party text,
  PRIMARY KEY(deal_id,client_id,party), FOREIGN KEY(deal_id,kind) REFERENCES deals(id,kind),
  CHECK ((kind='sale' AND party IN ('seller','buyer')) OR
         (kind='rent' AND party IN ('landlord','tenant')))
);
CREATE TEMP TABLE deal_agents (
  deal_id int REFERENCES deals, agent_id int REFERENCES agents,
  share numeric(5,2) NOT NULL CHECK(share>0 AND share<=100),
  PRIMARY KEY(deal_id,agent_id)
);
CREATE TEMP TABLE contracts (
  deal_id int PRIMARY KEY, kind text NOT NULL, number text UNIQUE NOT NULL,
  starts date, ends date, monthly numeric, price numeric, transfer_date date,
  FOREIGN KEY(deal_id,kind) REFERENCES deals(id,kind),
  CHECK ((kind='rent' AND starts IS NOT NULL AND (ends IS NULL OR ends>=starts)
          AND monthly IS NOT NULL AND monthly>0 AND price IS NULL AND transfer_date IS NULL)
      OR (kind='sale' AND price IS NOT NULL AND price>0 AND transfer_date IS NOT NULL
          AND monthly IS NULL AND starts IS NULL AND ends IS NULL))
);
INSERT INTO branches VALUES (1,'Север','Приморский');
INSERT INTO agents(id,branch_id,full_name) VALUES (1,1,'Вера Миронова'),(2,1,'Антон Волков');
INSERT INTO clients(id,full_name) VALUES (1,'Игорь Белов'),(2,'Ольга Синицына');
INSERT INTO properties(id,branch_id,address,area,kind,floor_no,floors)
VALUES (1,1,'Учебный пр., 7',52,'flat',4,9);
INSERT INTO visits VALUES (1,1,1,2,'2026-12-01 10:00'),(2,1,2,2,'2026-12-03 14:00');
INSERT INTO deals VALUES (1,1,'sale','2026-12-10');
INSERT INTO deal_clients VALUES (1,'sale',1,'seller'),(1,'sale',2,'buyer');
INSERT INTO deal_agents VALUES (1,1,60),(1,2,40);
INSERT INTO contracts(deal_id,kind,number,price,transfer_date)
VALUES (1,'sale','S-01',7200000,'2026-12-20');
SELECT c.full_name, count(*) AS visits FROM visits v
JOIN clients c ON c.id=v.client_id GROUP BY c.id;
-- Контроль суммы долей перед закрытием сделки.
SELECT d.id, coalesce(sum(a.share),0) AS total_share,
       coalesce(sum(a.share),0)=100 AS ready
FROM deals d LEFT JOIN deal_agents a ON a.deal_id=d.id GROUP BY d.id;
ROLLBACK;
