DROP TABLE IF EXISTS payments;
DROP TABLE IF EXISTS enrollments;
DROP TABLE IF EXISTS courses;
DROP TABLE IF EXISTS students;

CREATE TABLE students (
student_id SERIAL PRIMARY KEY,
student_name VARCHAR(50),
age INT,
city VARCHAR(30)
);

CREATE TABLE courses (
course_id SERIAL PRIMARY KEY,
course_name VARCHAR(50),
fees DECIMAL(10,2),
duration_months INT
);

CREATE TABLE enrollments (
enrollment_id SERIAL PRIMARY KEY,
student_id INT REFERENCES students(student_id),
course_id INT REFERENCES courses(course_id),
enrollment_date DATE
);

CREATE TABLE payments (
payment_id SERIAL PRIMARY KEY,
enrollment_id INT REFERENCES enrollments(enrollment_id),
amount_paid DECIMAL(10,2),
payment_date DATE,
payment_status VARCHAR(20)
);

INSERT INTO students VALUES
(1, 'Arjun',  20, 'Chennai'),
(2, 'Priya',  22, 'Kochi'),
(3, 'Vikram', 21, 'Bangalore'),
(4, 'Nisha',  23, 'Chennai'),
(5, 'Karan',  20, 'Mumbai');

INSERT INTO courses VALUES
(1, 'Python',     15000.00, 3),
(2, 'SQL',        10000.00, 2),
(3, 'Web Design', 20000.00, 4),
(4, 'Data Science',25000.00, 6);

INSERT INTO enrollments VALUES
(1, 1, 1, '2025-01-10'),
(2, 1, 2, '2025-01-15'),
(3, 2, 3, '2025-02-01'),
(4, 3, 4, '2025-02-10'),
(5, 4, 1, '2025-03-01'),
(6, 5, 2, '2025-03-05');

INSERT INTO payments VALUES
(1, 1, 15000.00, '2025-01-10', 'Paid'),
(2, 2, 10000.00, '2025-01-15', 'Paid'),
(3, 3, 10000.00, '2025-02-01', 'Partial'),
(4, 4, 25000.00, '2025-02-10', 'Paid'),
(5, 5,  5000.00, '2025-03-01', 'Partial'),
(6, 6,     0.00, '2025-03-05', 'Pending');

------------------------------------------------
CREATE OR REPLACE PROCEDURE student_data(
	p_student_id INT
)
LANGUAGE plpgsql
AS $$
DECLARE student_name VARCHAR(50);
		total_amount DECIMAL(10 , 2);
		total_courses INT;
		pending_amount DECIMAL(10 ,2);
BEGIN
	SELECT
	s.student_name ,
	SUM(p.amount_paid) ,
	COUNT(c.course_name) ,
	SUM(c.fees - p.amount_paid)
	INTO
	student_name , total_amount , total_courses , pending_amount
	
	FROM students s
	JOIN enrollments e ON e.student_id = s.student_id
	JOIN payments p ON p.enrollment_id = e.enrollment_id
	JOIN courses c ON e.course_id = c.course_id
	WHERE s.student_id = p_student_id
	GROUP BY s.student_name;

	RAISE NOTICE 'Student Name : %',student_name;
	RAISE NOTICE 'Total Courses enrolled : %',total_courses;
	RAISE NOTICE 'Total Amount Paid : %',total_amount;
	RAISE NOTICE 'Total Amount Pending : %',pending_amount;
END;
$$;

CALL student_data(4);

-----------------------------------------------
CREATE OR REPLACE FUNCTION calculate_payment(payment_status VARCHAR)
RETURNS VARCHAR AS $$
BEGIN
	IF payment_status = 'Pending' THEN 
		return 'High Priority';
	ELSIF payment_status = 'Partial' THEN
		return 'Medium Priority';
	ELSE
		return 'No Action Needed';
	END IF;
END;
$$ LANGUAGE plpgsql;

SELECT payment_id , amount_paid , payment_status , calculate_payment(payment_status) as priority_level
FROM payments;

CREATE INDEX payment_idx ON payments(payment_id);

EXPLAIN ANALYZE SELECT payment_status FROM payments WHERE payment_id = 2;
DROP INDEX payment_idx;

------------------transaction---------------------------
BEGIN;
INSERT INTO enrollments(student_id , course_id , enrollment_date)
VALUES(6 , 3 , '2025-03-11');

UPDATE payments
SET amount_paid = amount_paid - 2000
WHERE enrollment_id = 3;

ROLLBACK;
SELECT * FROM payments;