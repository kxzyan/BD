SET search_path = cinema, public;
SET TIME ZONE 'Europe/Moscow';

-- 1. Афиша на 15 января
SELECT to_char(starts_at,'HH24:MI') AS начало, h.name AS зал,
       m.title AS фильм, m.age_limit AS возраст, price AS цена
FROM screenings s JOIN movies m USING (movie_id)
JOIN halls h USING (hall_id)
WHERE starts_at >= '2027-01-15' AND starts_at < '2027-01-16'
ORDER BY starts_at, hall_id;

-- 2. Свободные места первого сеанса в Большом зале
SELECT a.row_no AS ряд, a.seat_no AS место
FROM screenings s JOIN seats a USING (hall_id)
WHERE s.hall_id = 1 AND s.show_no = 1 AND NOT EXISTS (
  SELECT 1 FROM tickets t
  WHERE (t.hall_id,t.show_no,t.row_no,t.seat_no) =
        (s.hall_id,s.show_no,a.row_no,a.seat_no)
    AND t.returned_at IS NULL
) ORDER BY 1,2;

-- 3. Продажи и заполняемость по сеансам
WITH capacity AS (
  SELECT hall_id, count(*) AS n FROM seats GROUP BY hall_id
)
SELECT s.hall_id AS зал, s.show_no AS сеанс, c.n AS мест,
       count(t.ticket_id) AS продано,
       round(100.0*count(t.ticket_id)/c.n,1) AS "доля, %",
       coalesce(sum(t.paid),0) AS выручка
FROM screenings s JOIN capacity c USING (hall_id)
LEFT JOIN tickets t ON t.hall_id=s.hall_id
  AND t.show_no=s.show_no AND t.returned_at IS NULL
GROUP BY s.hall_id,s.show_no,c.n ORDER BY 1,2;

-- 4. История билетов клиента
SELECT o.order_id AS заказ, t.ticket_id AS билет, m.title AS фильм,
       CASE WHEN returned_at IS NULL THEN 'Действует'
            ELSE 'Возврат' END AS статус
FROM orders o JOIN tickets t USING (order_id)
JOIN screenings s USING (hall_id,show_no)
JOIN movies m USING (movie_id)
WHERE o.customer_id=1 ORDER BY t.ticket_id;

-- 5. Итоги работы кассиров
SELECT e.name AS кассир, count(*) AS оформлено,
       count(returned_at) AS возвраты,
       sum(paid) AS начислено,
       coalesce(sum(paid) FILTER (WHERE returned_at IS NULL),0)
         AS итог
FROM employees e JOIN orders o USING (employee_id)
JOIN tickets t USING (order_id)
GROUP BY e.employee_id ORDER BY e.employee_id;
