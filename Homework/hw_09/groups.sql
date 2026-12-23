BEGIN;
CREATE TEMP TABLE study_groups (
  id integer PRIMARY KEY,
  name text UNIQUE NOT NULL,
  course smallint NOT NULL CHECK (course BETWEEN 1 AND 4)
);
CREATE TEMP TABLE students (
  id integer PRIMARY KEY,
  first_name text NOT NULL,
  last_name text NOT NULL,
  group_id integer NOT NULL REFERENCES study_groups(id) ON DELETE RESTRICT
);
INSERT INTO study_groups VALUES
  (1,'РПО-11/1',1),(2,'ИС-21',2),(3,'ИБ-31',3),(4,'ЭК-41',4);
INSERT INTO students VALUES
  (1,'Ян','Соколов',1),(2,'Анна','Тихонова',1),
  (3,'Борис','Ларин',2),(4,'Вера','Котова',2),
  (5,'Алёна','Миронова',3),(6,'Ян','Соколов',3);

SELECT s.id, s.first_name, s.last_name, g.name, g.course
FROM students s JOIN study_groups g ON g.id=s.group_id ORDER BY s.id;

SELECT g.name, count(s.id) AS students_count
FROM study_groups g LEFT JOIN students s ON s.group_id=g.id
GROUP BY g.id ORDER BY g.id;

DO $$
BEGIN
  BEGIN
    INSERT INTO students VALUES (7,'Тест','Проверка',99);
    RAISE EXCEPTION 'Не отработало ограничение FK';
  EXCEPTION WHEN foreign_key_violation THEN
    RAISE NOTICE 'Группа 99 отклонена';
  END;
  BEGIN
    INSERT INTO students VALUES (1,'Тест','Проверка',1);
    RAISE EXCEPTION 'Не отработало ограничение PK';
  EXCEPTION WHEN unique_violation THEN
    RAISE NOTICE 'Повтор ID 1 отклонён';
  END;
END $$;
ROLLBACK;
