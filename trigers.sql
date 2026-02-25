CREATE SCHEMA IF NOT EXISTS applied_db_triggers; 
SET search_path TO applied_db_triggers; 

CREATE TABLE IF NOT EXISTS students_mu (     student_id   SERIAL PRIMARY KEY,     reg_no       VARCHAR(20) UNIQUE NOT NULL,     full_name    VARCHAR(100) NOT NULL,     course_code  VARCHAR(20) NOT NULL,     marks        INTEGER,     grade        VARCHAR(2),     created_at   TIMESTAMP DEFAULT CURRENT_TIMESTAMP,     updated_at   TIMESTAMP 
);

CREATE TABLE IF NOT EXISTS student_audit (     audit_id      BIGSERIAL PRIMARY KEY,     action_type   VARCHAR(10) NOT NULL,     student_id    INTEGER,     reg_no        VARCHAR(20),     old_marks     INTEGER,     new_marks     INTEGER,     old_grade     VARCHAR(2),     new_grade     VARCHAR(2), 
    changed_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP,     changed_by    TEXT DEFAULT CURRENT_USER ); 

INSERT INTO students_mu (reg_no, full_name, course_code, marks) VALUES 
('2026001', 'Alice Banda', 'ADB201', 78), 
('2026002', 'Brian Phiri', 'ADB201', 62), 
('2026003', 'Chipo Tembo', 'ADB201', 49);

SELECT * FROM students_mu; 

CREATE OR REPLACE FUNCTION fn_students_validate_and_grade() 
RETURNS TRIGGER 
LANGUAGE plpgsql 
AS $$ 
BEGIN 
    IF NEW.marks IS NOT NULL AND (NEW.marks < 0 OR NEW.marks > 100) THEN 
        RAISE EXCEPTION 'Marks must be between 0 and 100. You entered: %', NEW.marks;     END IF; 
 
    IF NEW.marks IS NOT NULL THEN 
        NEW.grade := 
            CASE 
                WHEN NEW.marks >= 80 THEN 'A' 
                WHEN NEW.marks >= 70 THEN 'B' 
                WHEN NEW.marks >= 60 THEN 'C' 
                WHEN NEW.marks >= 50 THEN 'D' 
                ELSE 'F' 
            END; 
    END IF; 
 
    IF TG_OP = 'INSERT' THEN 
        NEW.created_at := COALESCE(NEW.created_at, CURRENT_TIMESTAMP);     ELSIF TG_OP = 'UPDATE' THEN 
        NEW.updated_at := CURRENT_TIMESTAMP;     END IF; 
 
    RETURN NEW; 
END; 
$$; 

CREATE TRIGGER trg_students_validate_grade 
BEFORE INSERT OR UPDATE OF marks 
ON students_mu 
FOR EACH ROW 
EXECUTE FUNCTION fn_students_validate_and_grade(); 

INSERT INTO students_mu (reg_no, full_name, course_code, marks) 
VALUES ('2026004', 'Diana Zulu', 'ADB201', 85); 

SELECT student_id, reg_no, full_name, marks, grade, created_at, updated_at 
FROM students_mu 
ORDER BY student_id; 

INSERT INTO students_mu (reg_no, full_name, course_code, marks) 
VALUES ('2026005', 'Evans Mwila', 'ADB201', 120); 

CREATE OR REPLACE FUNCTION fn_students_audit() RETURNS TRIGGER 
LANGUAGE plpgsql 
AS $$ 
BEGIN 
    IF TG_OP = 'INSERT' THEN         INSERT INTO student_audit (             action_type, student_id, reg_no, 
            old_marks, new_marks, old_grade, new_grade 
        ) 
        VALUES ( 
            'INSERT', NEW.student_id, NEW.reg_no, 
            NULL, NEW.marks, NULL, NEW.grade         ); 
        RETURN NEW; 
 
    ELSIF TG_OP = 'UPDATE' THEN         INSERT INTO student_audit (             action_type, student_id, reg_no,             old_marks, new_marks, old_grade, new_grade 
        ) 
        VALUES ( 
            'UPDATE', NEW.student_id, NEW.reg_no, 
            OLD.marks, NEW.marks, OLD.grade, NEW.grade 
        ); 
        RETURN NEW; 
 
    ELSIF TG_OP = 'DELETE' THEN         INSERT INTO student_audit (             action_type, student_id, reg_no, 
            old_marks, new_marks, old_grade, new_grade 
        ) 
        VALUES ( 
            'DELETE', OLD.student_id, OLD.reg_no, 
            OLD.marks, NULL, OLD.grade, NULL 
        ); 
        RETURN OLD; 
    END IF; 
 
    RETURN NULL; 
END; 
$$; 


CREATE TRIGGER trg_students_audit 
AFTER INSERT OR UPDATE OR DELETE 
ON students_mu 
FOR EACH ROW 
EXECUTE FUNCTION fn_students_audit(); 

INSERT INTO students_mu (reg_no, full_name, course_code, marks) 
VALUES ('2026006', 'Faith Sinyangwe', 'ADB201', 67); 



