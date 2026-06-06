CREATE DATABASE trainingdb;

USE trainingdb;

CREATE TABLE students (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(50),
  course VARCHAR(50)
);

INSERT INTO students (name, course)
VALUES
  ('devopsmate', 'AWS');

SELECT * FROM students;

