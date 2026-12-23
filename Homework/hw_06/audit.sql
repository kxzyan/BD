-- PostgreSQL 16. Номер строки хранится отдельно от проверяемого ID.
BEGIN;
CREATE TEMP TABLE source_marks (
    line int PRIMARY KEY, id int, surname text, first_name text, grp text,
    birth text, grade text, missed int, card text
);
INSERT INTO source_marks VALUES
(1,'1','Иванов','Иван','ИСП-21','15.03.2007','4,5','12','21001'),
(2,'2','Петрова','Анна','ИСП-21','21.07.2007','4,8','8','21002'),
(3,'3','Сидоров','Максим','ИСП21','04.11.2008','3,9','15','21003'),
(4,'4','Смирнова','Ольга','ИСП-22','18.01.2007','6,2','10','21004'),
(5,'5','Кузнецов','Дмитрий','ИСП-21','30.09.2008','3,7','-3','21005'),
(6,'6','Васильева','Мария','ИСП-22','12.05.2029','4,9','5','21006'),
(7,'7','Попов','Александр','исп-21','25.12.2008','пять','7','21007'),
(8,'8','Морозова','Екатерина','ИСП-22','08.02.2008','4,6','9','21008'),
(9,'9','Фёдоров','Артём','ИСП-21','14.08.2007','3,5','42','21009'),
(10,'10','Николаева','София','ИСП-22','27.06.2008','4,7','11','21010'),
(11,'10','Орлов','Денис','ИСП-23','12.10.2007','4,1','6','21011'),
(12,'12','Сергеева','Алиса','ИСП-23','31.02.2008','4,4','8','21012'),
(13,'13','Андреев','Павел','ИСП 23','11.11.2008','2,8','25',NULL),
(14,'14','Волкова','Елена','ИСП-23','05.05.2007','4,3','14','21014'),
(15,'15',NULL,'Михаил','ИСП-21','17.09.2008','4,0','10','21015');

CREATE TEMP VIEW checked_marks AS
SELECT *, translate(regexp_replace(grp,'^([А-Яа-я]+)[ -]?([0-9]{2})$', '\1-\2'),'исп','ИСП') AS group_fixed,
       CASE WHEN grade='пять' THEN 5.0
            WHEN grade ~ '^[0-9]+([,.][0-9]+)?$' THEN replace(grade,',','.')::numeric END AS mark,
       CASE WHEN pg_input_is_valid(iso, 'date') THEN iso::date END AS dob,
       row_number() OVER (PARTITION BY id ORDER BY line) AS occurrence
FROM (SELECT *, substr(birth,7,4)||'-'||substr(birth,4,2)||'-'||left(birth,2) AS iso
      FROM source_marks) AS t;

CREATE TEMP VIEW issues AS
SELECT line,id,reason FROM checked_marks
CROSS JOIN LATERAL (VALUES
 ('Формат группы',grp<>group_fixed),
 ('Тип балла',grade !~ '^[0-9]+([,.][0-9]+)?$'),
 ('Диапазон балла',mark NOT BETWEEN 2 AND 5),
 ('Пропуски',missed NOT BETWEEN 0 AND 40),
 ('Невозможная дата',dob IS NULL),
 ('Дата в будущем',dob>DATE '2026-12-23'),
 ('Повтор ID',occurrence>1),
 ('Нет номера',nullif(trim(card),'') IS NULL),
 ('Нет фамилии',nullif(trim(surname),'') IS NULL)
) AS test(reason,failed)
WHERE failed;

SELECT * FROM issues ORDER BY line,reason;
SELECT count(*) AS issues, count(DISTINCT line) AS affected_rows FROM issues;
SELECT count(*) FILTER (WHERE grp='ИСП-21') AS exact_count,
       count(*) FILTER (WHERE group_fixed='ИСП-21') AS after_cleanup
FROM checked_marks;
-- NULL означает, что исходное значение требует сверки.
SELECT line, CASE WHEN id=10 THEN NULL ELSE id END AS id,
       surname,first_name,group_fixed,
       CASE WHEN dob<=DATE '2026-12-23' THEN dob END AS birth,
       CASE WHEN mark BETWEEN 2 AND 5 THEN mark END AS grade,
       CASE WHEN missed BETWEEN 0 AND 40 THEN missed END AS missed,card
FROM checked_marks ORDER BY line;
ROLLBACK;
