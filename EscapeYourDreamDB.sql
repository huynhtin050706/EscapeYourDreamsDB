DROP DATABASE IF EXISTS EscapeYourDreamsDB;
CREATE DATABASE EscapeYourDreamsDB;
USE EscapeYourDreamsDB;

/* 1. CORE CATALOG: DREAM ROOMS & PUZZLES */
DROP TABLE IF EXISTS Dream_Rooms;
CREATE TABLE Dream_Rooms (
    room_id INT AUTO_INCREMENT PRIMARY KEY,
    room_name VARCHAR(100) NOT NULL UNIQUE,
    dream_theme VARCHAR(100) NOT NULL,
    difficulty_level VARCHAR(20) NOT NULL,
    time_limit_minutes INT NOT NULL DEFAULT 60,
    max_team_size INT NOT NULL DEFAULT 8,
    base_price DECIMAL(8, 2) NOT NULL,
    punishment_description TEXT NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

DROP TABLE IF EXISTS Puzzles;
CREATE TABLE Puzzles (
    puzzle_id INT AUTO_INCREMENT PRIMARY KEY,
    room_id INT NOT NULL,
    puzzle_title VARCHAR(100) NOT NULL,
    puzzle_type VARCHAR(50) NOT NULL,
    sequence_order INT NOT NULL,
    avg_solve_seconds INT NOT NULL DEFAULT 300,
    hint_available BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT fk_puzzles_room
        FOREIGN KEY (room_id) REFERENCES Dream_Rooms(room_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT uq_room_puzzle_order UNIQUE (room_id, sequence_order)
);

/* 2. USERS & TEAMS */
DROP TABLE IF EXISTS Customers;
CREATE TABLE Customers (
    customer_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(120) NOT NULL UNIQUE,
    phone VARCHAR(25),
    city VARCHAR(60) DEFAULT 'Minneapolis',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

DROP TABLE IF EXISTS Teams;
CREATE TABLE Teams (
    team_id INT AUTO_INCREMENT PRIMARY KEY,
    captain_customer_id INT NOT NULL,
    team_name VARCHAR(100) NOT NULL,
    team_size INT NOT NULL DEFAULT 1,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_teams_captain
        FOREIGN KEY (captain_customer_id) REFERENCES Customers(customer_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

DROP TABLE IF EXISTS Team_Members;
CREATE TABLE Team_Members (
    team_member_id INT AUTO_INCREMENT PRIMARY KEY,
    team_id INT NOT NULL,
    customer_id INT NOT NULL,
    role_in_team VARCHAR(40) DEFAULT 'Player',
    joined_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_tm_team
        FOREIGN KEY (team_id) REFERENCES Teams(team_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_tm_customer
        FOREIGN KEY (customer_id) REFERENCES Customers(customer_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT uq_team_customer UNIQUE (team_id, customer_id)
);

/* 3. OPERATIONS & STAFF */
DROP TABLE IF EXISTS Employees;
CREATE TABLE Employees (
    employee_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    role VARCHAR(50) NOT NULL,
    hire_date DATE NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

/* 4. TRANSACTIONS & SCHEDULING */
DROP TABLE IF EXISTS Bookings;
CREATE TABLE Bookings (
    booking_id INT AUTO_INCREMENT PRIMARY KEY,
    room_id INT NOT NULL,
    team_id INT NOT NULL,
    booked_by_employee_id INT NOT NULL,
    session_start DATETIME NOT NULL,
    session_end DATETIME NOT NULL,
    booking_status VARCHAR(20) NOT NULL DEFAULT 'Confirmed',
    total_amount DECIMAL(8, 2) NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_bookings_room
        FOREIGN KEY (room_id) REFERENCES Dream_Rooms(room_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_bookings_team
        FOREIGN KEY (team_id) REFERENCES Teams(team_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_bookings_employee
        FOREIGN KEY (booked_by_employee_id) REFERENCES Employees(employee_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

DROP TABLE IF EXISTS Payments;
CREATE TABLE Payments (
    payment_id INT AUTO_INCREMENT PRIMARY KEY,
    booking_id INT NOT NULL,
    payment_method VARCHAR(30) NOT NULL,
    amount_paid DECIMAL(8, 2) NOT NULL,
    payment_status VARCHAR(20) NOT NULL DEFAULT 'Completed',
    paid_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_payments_booking
        FOREIGN KEY (booking_id) REFERENCES Bookings(booking_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

/* 5. GAMEPLAY, OUTCOMES & REVIEWS */
DROP TABLE IF EXISTS Game_Sessions;
CREATE TABLE Game_Sessions (
    session_id INT AUTO_INCREMENT PRIMARY KEY,
    booking_id INT NOT NULL UNIQUE,
    game_master_id INT NOT NULL,
    actual_start DATETIME NOT NULL,
    actual_end DATETIME,
    completion_seconds INT,
    hints_used INT NOT NULL DEFAULT 0,
    is_escaped BOOLEAN NOT NULL DEFAULT FALSE,
    punishment_triggered BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT fk_sessions_booking
        FOREIGN KEY (booking_id) REFERENCES Bookings(booking_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_sessions_gm
        FOREIGN KEY (game_master_id) REFERENCES Employees(employee_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

DROP TABLE IF EXISTS Puzzle_Attempts;
CREATE TABLE Puzzle_Attempts (
    attempt_id INT AUTO_INCREMENT PRIMARY KEY,
    session_id INT NOT NULL,
    puzzle_id INT NOT NULL,
    solved BOOLEAN NOT NULL DEFAULT FALSE,
    solve_duration_seconds INT,
    hints_used_on_puzzle INT NOT NULL DEFAULT 0,
    CONSTRAINT fk_attempts_session
        FOREIGN KEY (session_id) REFERENCES Game_Sessions(session_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_attempts_puzzle
        FOREIGN KEY (puzzle_id) REFERENCES Puzzles(puzzle_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT uq_session_puzzle UNIQUE (session_id, puzzle_id)
);

DROP TABLE IF EXISTS Reviews;
CREATE TABLE Reviews (
    review_id INT AUTO_INCREMENT PRIMARY KEY,
    session_id INT NOT NULL,
    customer_id INT NOT NULL,
    rating TINYINT NOT NULL,
    comment TEXT,
    submitted_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_review_rating CHECK (rating BETWEEN 1 AND 5),
    CONSTRAINT fk_reviews_session
        FOREIGN KEY (session_id) REFERENCES Game_Sessions(session_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_reviews_customer
        FOREIGN KEY (customer_id) REFERENCES Customers(customer_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

/* 6. ANALYTICS & AUTOMATED <10% WIN-RATE ALERTS */
DROP TABLE IF EXISTS Room_WinRate_Alerts;
CREATE TABLE Room_WinRate_Alerts (
    alert_id INT AUTO_INCREMENT PRIMARY KEY,
    room_id INT NOT NULL,
    calculated_win_rate DECIMAL(5, 2) NOT NULL,
    total_games_evaluated INT NOT NULL,
    alert_type VARCHAR(40) NOT NULL DEFAULT 'LOW_WIN_RATE_PROMO',
    recommended_action VARCHAR(150) NOT NULL,
    triggered_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    resolved BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT fk_alerts_room
        FOREIGN KEY (room_id) REFERENCES Dream_Rooms(room_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

/* Helpful reporting & scheduling indexes */
CREATE INDEX idx_bookings_session_start ON Bookings(session_start);
CREATE INDEX idx_bookings_room_status ON Bookings(room_id, booking_status);
CREATE INDEX idx_sessions_escaped ON Game_Sessions(is_escaped);
CREATE INDEX idx_reviews_rating ON Reviews(rating);

/* 7. TRIGGER: FLAG ROOMS WITH WIN RATE UNDER 10% */
DELIMITER //

CREATE TRIGGER trg_check_room_win_rate_insert
AFTER INSERT ON Game_Sessions
FOR EACH ROW
BEGIN
    DECLARE v_room_id INT;
    DECLARE v_total_games INT DEFAULT 0;
    DECLARE v_wins INT DEFAULT 0;
    DECLARE v_win_rate DECIMAL(5, 2) DEFAULT 0.00;

    SELECT b.room_id
      INTO v_room_id
      FROM Bookings b
     WHERE b.booking_id = NEW.booking_id;

    SELECT COUNT(*),
           COALESCE(SUM(CASE WHEN gs.is_escaped = TRUE THEN 1 ELSE 0 END), 0)
      INTO v_total_games, v_wins
      FROM Game_Sessions gs
      JOIN Bookings b ON gs.booking_id = b.booking_id
     WHERE b.room_id = v_room_id;

    IF v_total_games > 0 THEN
        SET v_win_rate = ROUND((v_wins / v_total_games) * 100, 2);

        IF v_win_rate < 10.00 THEN
            INSERT INTO Room_WinRate_Alerts (
                room_id,
                calculated_win_rate,
                total_games_evaluated,
                alert_type,
                recommended_action,
                resolved
            )
            VALUES (
                v_room_id,
                v_win_rate,
                v_total_games,
                'LOW_WIN_RATE_PROMO',
                'Review puzzle difficulty or market as a high-challenge dream promo',
                FALSE
            );
        END IF;
    END IF;
END//

DELIMITER ;


DROP DATABASE IF EXISTS EscapeYourDreamsDB;
CREATE DATABASE EscapeYourDreamsDB;
USE EscapeYourDreamsDB;

/* 1. CORE CATALOG: DREAM ROOMS & PUZZLES */
DROP TABLE IF EXISTS Dream_Rooms;
CREATE TABLE Dream_Rooms (
    room_id INT AUTO_INCREMENT PRIMARY KEY,
    room_name VARCHAR(100) NOT NULL UNIQUE,
    dream_theme VARCHAR(100) NOT NULL,
    difficulty_level VARCHAR(20) NOT NULL,
    time_limit_minutes INT NOT NULL DEFAULT 60,
    max_team_size INT NOT NULL DEFAULT 8,
    base_price DECIMAL(8, 2) NOT NULL,
    punishment_description TEXT NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

INSERT INTO dream_rooms
(room_id, room_name, dream_theme, difficulty_level, time_limit_minutes, max_team_size, base_price, punishment_description, is_active)
VALUES
(1, "Falling Dreams", "Falling", "Medium", 60, 8, 32.00, "Team wakes up and retells the dream.", TRUE),
(2, "Lost Hallway", "Getting Lost", "Hard", 60, 6, 36.00, "All doors lock and the team is led out.", TRUE),
(3, "Surprise Exam", "School Anxiety", "Easy", 45, 8, 28.00, "Time is up and the team hands in their papers.", TRUE),
(4, "Sky Carnival", "Flying", "Medium", 60, 8, 34.00, "The lights go out and the team lands.", TRUE),
(5, "Mirror Room", "Nightmares", "Expert", 75, 6, 40.00, "The mirrors fog over and the team exits.", TRUE),
(6, "Deep Sea", "Water", "Medium", 60, 8, 33.00, "The water rises and the team surfaces.", TRUE),
(7, "Old House", "Nostalgia", "Easy", 45, 6, 27.00, "The lights fade and it is bedtime.", TRUE),
(8, "Time Loop", "Deja Vu", "Hard", 60, 6, 38.00, "The clock resets to the start.", TRUE),
(9, "Shadow Chase", "Being Chased", "Expert", 60, 5, 42.00, "The shadow catches the team.", TRUE),
(10, "Dream Garden", "Lucid Dreaming", "Medium", 60, 8, 31.00, "The garden fades and the team wakes up.", TRUE);

SELECT * FROM Dream_Rooms;

DROP TABLE IF EXISTS Puzzles;
CREATE TABLE Puzzles (
    puzzle_id INT AUTO_INCREMENT PRIMARY KEY,
    room_id INT NOT NULL,
    puzzle_title VARCHAR(100) NOT NULL,
    puzzle_type VARCHAR(50) NOT NULL,
    sequence_order INT NOT NULL,
    avg_solve_seconds INT NOT NULL DEFAULT 300,
    hint_available BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT fk_puzzles_room
        FOREIGN KEY (room_id) REFERENCES Dream_Rooms(room_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT uq_room_puzzle_order UNIQUE (room_id, sequence_order)
);

INSERT INTO Puzzles (room_id, puzzle_title, puzzle_type, sequence_order, avg_solve_seconds, hint_available)
VALUES
(1, 'Parachute Code', 'Cipher', 1, 420, TRUE),
(1, 'Cloud Count', 'Pattern', 2, 360, TRUE),
(2, 'Door Riddle', 'Logic', 1, 480, TRUE),
(2, 'Whispers', 'Audio', 2, 540, TRUE),
(3, 'Quiz Lock', 'Logic', 1, 300, TRUE),
(3, 'Seating Chart', 'Pattern', 2, 330, TRUE),
(4, 'Balloon Pop', 'Pattern', 1, 360, TRUE),
(4, 'Gear Wheel', 'Mechanical', 2, 480, TRUE),
(5, 'Mirror Flip', 'Visual', 1, 600, TRUE),
(5, 'Broken Glass', 'Physical', 2, 660, TRUE),
(6, 'Treasure Map', 'Visual', 1, 420, TRUE),
(6, 'Bubble Code', 'Cipher', 2, 390, TRUE),
(7, 'Toy Box', 'Memory', 1, 300, TRUE),
(7, 'Story Clues', 'Logic', 2, 330, TRUE),
(8, 'Clock Code', 'Cipher', 1, 480, TRUE),
(8, 'Melody', 'Audio', 2, 540, TRUE),
(9, 'Light Path', 'Physical', 1, 600, TRUE),
(9, 'Shadow Match', 'Visual', 2, 660, TRUE),
(10, 'Flower Order', 'Pattern', 1, 360, TRUE),
(10, 'Wind Chimes', 'Audio', 2, 420, TRUE);

SELECT * FROM puzzles;

/* 2. USERS & TEAMS */
DROP TABLE IF EXISTS Customers;
CREATE TABLE Customers (
    customer_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(120) NOT NULL UNIQUE,
    phone VARCHAR(25),
    city VARCHAR(60) DEFAULT 'Minneapolis',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO Customers (customer_id, first_name, last_name, email, phone, city)
VALUES
(501, 'Shea', 'Whitehead', 'shea.whitehead@example.com', '651-555-0101', 'Minneapolis'),
(502, 'Yousuf', 'Mccoy', 'yousuf.mccoy@example.com', '651-555-0102', 'St. Paul'),
(503, 'Jovan', 'Wheeler', 'jovan.wheeler@example.com', '651-555-0103', 'Minneapolis'),
(504, 'Marie', 'Richmond', 'marie.richmond@example.com', '651-555-0104', 'Bloomington'),
(505, 'Elouise', 'Mccormick', 'elouise.mccormick@example.com', '651-555-0105', 'Eagan'),
(506, 'Cohen', 'Jackson', 'cohen.jackson@example.com', '651-555-0106', 'Minneapolis'),
(507, 'Izaak', 'Saunders', 'izaak.saunders@example.com', '651-555-0107', 'Edina'),
(508, 'Alexandria', 'Maynard', 'alexandria.maynard@example.com', '651-555-0108', 'St. Paul'),
(509, 'Eliot', 'Wilkerson', 'eliot.wilkerson@example.com', '651-555-0109', 'Minneapolis'),
(510, 'Faris', 'Stafford', 'faris.stafford@example.com', '651-555-0110', 'Burnsville'),
(511, 'Allen', 'Ward', 'allen.ward@example.com', '651-555-0111', 'Minneapolis'),
(512, 'Jan', 'Lawrence', 'jan.lawrence@example.com', '651-555-0112', 'Eagan');

SELECT * FROM customers;


DROP TABLE IF EXISTS Teams;
CREATE TABLE Teams (
    team_id INT AUTO_INCREMENT PRIMARY KEY,
    captain_customer_id INT NOT NULL,
    team_name VARCHAR(100) NOT NULL,
    team_size INT NOT NULL DEFAULT 1,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_teams_captain
        FOREIGN KEY (captain_customer_id) REFERENCES Customers(customer_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

INSERT INTO Teams (team_id, captain_customer_id, team_name, team_size)
VALUES
(101, 501, 'Dream Chasers', 3),
(102, 504, 'Night Owls', 3),
(103, 507, 'Sleepwalkers', 2),
(104, 509, 'Lucid Squad', 3),
(105, 512, 'Wake Up Crew', 2),
(106, 502, 'Cloud Nine', 2),
(107, 503, 'Midnight Minds', 3),
(108, 508, 'REM Runners', 2),
(109, 511, 'Snooze Squad', 2),
(110, 506, 'Dream Team', 3);

SELECT * FROM teams;



DROP TABLE IF EXISTS Team_Members;
CREATE TABLE Team_Members (
    team_member_id INT AUTO_INCREMENT PRIMARY KEY,
    team_id INT NOT NULL,
    customer_id INT NOT NULL,
    role_in_team VARCHAR(40) DEFAULT 'Player',
    joined_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_tm_team
        FOREIGN KEY (team_id) REFERENCES Teams(team_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_tm_customer
        FOREIGN KEY (customer_id) REFERENCES Customers(customer_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT uq_team_customer UNIQUE (team_id, customer_id)
);

INSERT INTO Team_Members (team_member_id, team_id, customer_id, role_in_team)
VALUES
(1011, 101, 501, 'Captain'),
(1012, 101, 502, 'Player'),
(1013, 101, 503, 'Player'),
(1021, 102, 504, 'Captain'),
(1022, 102, 505, 'Player'),
(1023, 102, 506, 'Player'),
(1031, 103, 507, 'Captain'),
(1032, 103, 508, 'Player'),
(1041, 104, 509, 'Captain'),
(1042, 104, 510, 'Player'),
(1043, 104, 511, 'Player'),
(1051, 105, 512, 'Captain'),
(1052, 105, 501, 'Player'),
(1061, 106, 502, 'Captain'),
(1062, 106, 505, 'Player'),
(1071, 107, 503, 'Captain'),
(1072, 107, 506, 'Player'),
(1073, 107, 509, 'Player'),
(1081, 108, 508, 'Captain'),
(1082, 108, 510, 'Player'),
(1091, 109, 511, 'Captain'),
(1092, 109, 504, 'Player'),
(1101, 110, 506, 'Captain'),
(1102, 110, 507, 'Player'),
(1103, 110, 512, 'Player');


SELECT * FROM team_members;


/* 3. OPERATIONS & STAFF */
DROP TABLE IF EXISTS Employees;
CREATE TABLE Employees (
    employee_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    role VARCHAR(50) NOT NULL,
    hire_date DATE NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

INSERT INTO Employees (employee_id, first_name, last_name, role, hire_date, is_active)
VALUES
(301, 'Katherine', 'Dale', 'Manager', '2023-01-15', TRUE),
(302, 'Ezra', 'Bradford', 'Front Desk', '2023-03-20', TRUE),
(303, 'Aaliyah', 'Barnett', 'Front Desk', '2023-06-10', TRUE),
(304, 'Lula', 'Walsh', 'Game Master', '2023-02-01', TRUE),
(305, 'Dawson', 'Phelps', 'Game Master', '2023-04-12', TRUE),
(306, 'Princess', 'Yates', 'Game Master', '2023-08-05', TRUE),
(307, 'Alexia', 'Foster', 'Game Master', '2024-01-22', TRUE),
(308, 'Jayson', 'Benitez', 'Game Master', '2024-03-18', TRUE),
(309, 'Allen', 'Cassidy', 'Front Desk', '2024-06-03', TRUE),
(310, 'Steve', 'Scott', 'Game Master', '2024-09-09', TRUE);

SELECT * FROM employees;


/* 4. TRANSACTIONS & SCHEDULING */
DROP TABLE IF EXISTS Booking;
CREATE TABLE Bookings (
    booking_id INT AUTO_INCREMENT PRIMARY KEY,
    room_id INT NOT NULL,
    team_id INT NOT NULL,
    booked_by_employee_id INT NOT NULL,
    session_start DATETIME NOT NULL,
    session_end DATETIME NOT NULL,
    booking_status VARCHAR(20) NOT NULL DEFAULT 'Confirmed',
    total_amount DECIMAL(8, 2) NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_bookings_room
        FOREIGN KEY (room_id) REFERENCES Dream_Rooms(room_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_bookings_team
        FOREIGN KEY (team_id) REFERENCES Teams(team_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_bookings_employee
        FOREIGN KEY (booked_by_employee_id) REFERENCES Employees(employee_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

INSERT INTO Bookings (booking_id, room_id, team_id, booked_by_employee_id, session_start, session_end, booking_status, total_amount)
VALUES
(401, 1, 101, 302, '2026-11-01 14:00:00', '2026-11-01 15:00:00', 'Completed', 96.00),
(402, 2, 102, 303, '2026-11-04 15:00:00', '2026-11-04 16:00:00', 'Completed', 108.00),
(403, 3, 103, 302, '2026-11-07 13:00:00', '2026-11-07 13:45:00', 'Completed', 56.00),
(404, 9, 104, 303, '2026-11-08 18:00:00', '2026-11-08 19:00:00', 'Completed', 126.00),
(405, 5, 105, 309, '2026-11-11 19:00:00', '2026-11-11 20:15:00', 'Completed', 80.00),
(406, 9, 106, 302, '2026-11-14 17:00:00', '2026-11-14 18:00:00', 'Completed', 84.00),
(407, 4, 107, 303, '2026-11-15 16:00:00', '2026-11-15 17:00:00', 'Completed', 102.00),
(408, 8, 108, 309, '2026-11-18 14:00:00', '2026-11-18 15:00:00', 'Completed', 76.00),
(409, 6, 109, 302, '2026-11-21 12:00:00', '2026-11-21 13:00:00', 'Completed', 66.00),
(410, 7, 110, 303, '2026-11-27 11:00:00', '2026-11-27 11:45:00', 'Completed', 81.00),
(411, 10, 101, 309, '2026-12-06 15:00:00', '2026-12-06 16:00:00', 'Cancelled', 93.00),
(412, 9, 102, 302, '2026-12-12 18:00:00', '2026-12-12 19:00:00', 'Confirmed', 126.00);

SELECT * FROM bookings;


DROP TABLE IF EXISTS Payments;
CREATE TABLE Payments (
    payment_id INT AUTO_INCREMENT PRIMARY KEY,
    booking_id INT NOT NULL,
    payment_method VARCHAR(30) NOT NULL,
    amount_paid DECIMAL(8, 2) NOT NULL,
    payment_status VARCHAR(20) NOT NULL DEFAULT 'Completed',
    paid_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_payments_booking
        FOREIGN KEY (booking_id) REFERENCES Bookings(booking_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

INSERT INTO Payments (payment_id, booking_id, payment_method, amount_paid, payment_status)
VALUES
(601, 401, 'Credit', 96.00, 'Completed'),
(602, 402, 'Debit', 108.00, 'Completed'),
(603, 403, 'Cash', 56.00, 'Completed'),
(604, 404, 'Credit', 126.00, 'Completed'),
(605, 405, 'Apple Pay', 80.00, 'Completed'),
(606, 406, 'Debit', 84.00, 'Completed'),
(607, 407, 'Credit', 102.00, 'Completed'),
(608, 408, 'Apple Pay', 76.00, 'Completed'),
(609, 409, 'Cash', 66.00, 'Completed'),
(610, 410, 'Credit', 81.00, 'Completed'),
(611, 411, 'Credit', 93.00, 'Refunded'),
(612, 412, 'Debit', 40.00, 'Deposit');

SELECT * FROM payments;


/* 5. GAMEPLAY, OUTCOMES & REVIEWS */
DROP TABLE IF EXISTS Game_Sessions;
CREATE TABLE Game_Sessions (
    session_id INT AUTO_INCREMENT PRIMARY KEY,
    booking_id INT NOT NULL UNIQUE,
    game_master_id INT NOT NULL,
    actual_start DATETIME NOT NULL,
    actual_end DATETIME,
    completion_seconds INT,
    hints_used INT NOT NULL DEFAULT 0,
    is_escaped BOOLEAN NOT NULL DEFAULT FALSE,
    punishment_triggered BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT fk_sessions_booking
        FOREIGN KEY (booking_id) REFERENCES Bookings(booking_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_sessions_gm
        FOREIGN KEY (game_master_id) REFERENCES Employees(employee_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

INSERT INTO Game_Sessions (session_id, booking_id, game_master_id, actual_start, actual_end, completion_seconds, hints_used, is_escaped, punishment_triggered)
VALUES
(701, 401, 304, '2026-11-01 14:02:00', '2026-11-01 14:51:30', 2970, 2, TRUE, FALSE),
(702, 402, 305, '2026-11-04 15:01:00', '2026-11-04 16:01:00', 3600, 3, FALSE, TRUE),
(703, 403, 306, '2026-11-07 13:00:00', '2026-11-07 13:38:20', 2300, 1, TRUE, FALSE),
(704, 404, 307, '2026-11-08 18:03:00', '2026-11-08 19:03:00', 3600, 4, FALSE, TRUE),
(705, 405, 308, '2026-11-11 19:00:00', '2026-11-11 20:15:00', 4500, 5, FALSE, TRUE),
(706, 406, 310, '2026-11-14 17:02:00', '2026-11-14 18:02:00', 3600, 4, FALSE, TRUE),
(707, 407, 304, '2026-11-15 16:00:00', '2026-11-15 16:52:10', 3130, 2, TRUE, FALSE),
(708, 408, 305, '2026-11-18 14:01:00', '2026-11-18 15:01:00', 3600, 3, FALSE, TRUE),
(709, 409, 306, '2026-11-21 12:00:00', '2026-11-21 12:47:40', 2860, 1, TRUE, FALSE),
(710, 410, 307, '2026-11-27 11:00:00', '2026-11-27 11:33:05', 1985, 0, TRUE, FALSE);


SELECT * FROM game_sessions;


DROP TABLE IF EXISTS Puzzle_Attempts;
CREATE TABLE Puzzle_Attempts (
    attempt_id INT AUTO_INCREMENT PRIMARY KEY,
    session_id INT NOT NULL,
    puzzle_id INT NOT NULL,
    solved BOOLEAN NOT NULL DEFAULT FALSE,
    solve_duration_seconds INT,
    hints_used_on_puzzle INT NOT NULL DEFAULT 0,
    CONSTRAINT fk_attempts_session
        FOREIGN KEY (session_id) REFERENCES Game_Sessions(session_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_attempts_puzzle
        FOREIGN KEY (puzzle_id) REFERENCES Puzzles(puzzle_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT uq_session_puzzle UNIQUE (session_id, puzzle_id)
);

INSERT INTO Puzzle_Attempts (attempt_id, session_id, puzzle_id, solved, solve_duration_seconds, hints_used_on_puzzle)
VALUES
(901, 701, 1, TRUE, 1500, 1),
(902, 701, 2, TRUE, 1470, 1),
(903, 702, 3, TRUE, 1800, 2),
(904, 702, 4, FALSE, NULL, 1),
(905, 703, 5, TRUE, 1100, 0),
(906, 703, 6, TRUE, 1200, 1),
(907, 704, 17, TRUE, 2200, 2),
(908, 704, 18, FALSE, NULL, 2),
(909, 705, 9, TRUE, 2400, 2),
(910, 705, 10, FALSE, NULL, 3),
(911, 706, 17, FALSE, NULL, 2),
(912, 706, 18, FALSE, NULL, 2),
(913, 707, 7, TRUE, 1600, 1),
(914, 707, 8, TRUE, 1530, 1),
(915, 708, 15, TRUE, 2500, 2),
(916, 708, 16, FALSE, NULL, 1),
(917, 709, 11, TRUE, 1400, 1),
(918, 709, 12, TRUE, 1460, 0),
(919, 710, 13, TRUE, 900, 0),
(920, 710, 14, TRUE, 1085, 0);

SELECT * FROM puzzle_attempts;



DROP TABLE IF EXISTS Reviews;
CREATE TABLE Reviews (
    review_id INT AUTO_INCREMENT PRIMARY KEY,
    session_id INT NOT NULL,
    customer_id INT NOT NULL,
    rating TINYINT NOT NULL,
    comment TEXT,
    submitted_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_review_rating CHECK (rating BETWEEN 1 AND 5),
    CONSTRAINT fk_reviews_session
        FOREIGN KEY (session_id) REFERENCES Game_Sessions(session_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_reviews_customer
        FOREIGN KEY (customer_id) REFERENCES Customers(customer_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

INSERT INTO Reviews (review_id, session_id, customer_id, rating, comment, submitted_at)
VALUES
(1001, 701, 501, 5, 'Loved the falling effects!', '2026-11-01 16:10:00'),
(1002, 701, 502, 4, 'Great puzzles, a little loud.', '2026-11-01 17:30:00'),
(1003, 702, 504, 3, 'Hard but fun.', '2026-11-04 18:00:00'),
(1004, 703, 507, 5, 'Easy and a great first room.', '2026-11-07 15:20:00'),
(1005, 704, 509, 2, 'Too hard for us.', '2026-11-08 21:00:00'),
(1006, 705, 512, 3, 'Cool mirrors, ran out of time.', '2026-11-11 22:15:00'),
(1007, 706, 502, 2, 'We got stuck early.', '2026-11-14 20:00:00'),
(1008, 707, 503, 5, 'Best room so far!', '2026-11-15 18:45:00'),
(1009, 708, 508, 3, 'Confusing at the end.', '2026-11-18 17:00:00'),
(1010, 709, 511, 4, 'Nice underwater theme.', '2026-11-21 14:30:00'),
(1011, 710, 506, 5, 'Cozy and fun.', '2026-11-27 13:15:00'),
(1012, 710, 512, 4, 'Nice for beginners.', '2026-11-27 14:00:00');

SELECT * FROM reviews;


/* 6. ANALYTICS & AUTOMATED <10% WIN-RATE ALERTS */
DROP TABLE IF EXISTS Room_Winrate_Alerts;
CREATE TABLE Room_WinRate_Alerts (
    alert_id INT AUTO_INCREMENT PRIMARY KEY,
    room_id INT NOT NULL,
    calculated_win_rate DECIMAL(5, 2) NOT NULL,
    total_games_evaluated INT NOT NULL,
    alert_type VARCHAR(40) NOT NULL DEFAULT 'LOW_WIN_RATE_PROMO',
    recommended_action VARCHAR(150) NOT NULL,
    triggered_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    resolved BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT fk_alerts_room
        FOREIGN KEY (room_id) REFERENCES Dream_Rooms(room_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

INSERT INTO Room_WinRate_Alerts (alert_id, room_id, calculated_win_rate, total_games_evaluated, alert_type, recommended_action, triggered_at, resolved)
VALUES
(801, 2, 0.00, 1, 'LOW_WIN_RATE_PROMO', 'Review puzzle difficulty or market as a high-challenge dream promo', '2026-11-04 16:01:00', FALSE),
(802, 9, 0.00, 1, 'LOW_WIN_RATE_PROMO', 'Review puzzle difficulty or market as a high-challenge dream promo', '2026-11-08 19:03:00', FALSE),
(803, 5, 0.00, 1, 'LOW_WIN_RATE_PROMO', 'Review puzzle difficulty or market as a high-challenge dream promo', '2026-11-11 20:15:00', FALSE),
(804, 9, 0.00, 2, 'LOW_WIN_RATE_PROMO', 'Review puzzle difficulty or market as a high-challenge dream promo', '2026-11-14 18:02:00', FALSE),
(805, 8, 0.00, 1, 'LOW_WIN_RATE_PROMO', 'Review puzzle difficulty or market as a high-challenge dream promo', '2026-11-18 15:01:00', FALSE),
(806, 2, 0.00, 1, 'LOW_WIN_RATE_PROMO', 'Add extra hints cards to the room', '2026-11-22 09:00:00', TRUE),
(807, 5, 0.00, 1, 'LOW_WIN_RATE_PROMO', 'Add extra hints cards to the room', '2026-11-22 09:05:00', TRUE),
(808, 8, 0.00, 1, 'LOW_WIN_RATE_PROMO', 'Add extra hints cards to the room', '2026-11-22 09:10:00', TRUE),
(809, 9, 0.00, 2, 'LOW_WIN_RATE_PROMO', 'Market as a high-challenge dream promo', '2026-11-23 09:00:00', TRUE),
(810, 9, 0.00, 2, 'LOW_WIN_RATE_PROMO', 'Lowered difficulty on the final puzzler', '2026-11-24 09:00:00', FALSE);

SELECT * FROM room_winrate_alerts;


/* Helpful reporting & scheduling indexes */
CREATE INDEX idx_bookings_session_start ON Bookings(session_start);
CREATE INDEX idx_bookings_room_status ON Bookings(room_id, booking_status);
CREATE INDEX idx_sessions_escaped ON Game_Sessions(is_escaped);
CREATE INDEX idx_reviews_rating ON Reviews(rating);

/* 7. TRIGGER: FLAG ROOMS WITH WIN RATE UNDER 10% */
DELIMITER //

CREATE TRIGGER trg_check_room_win_rate_insert
AFTER INSERT ON Game_Sessions
FOR EACH ROW
BEGIN
    DECLARE v_room_id INT;
    DECLARE v_total_games INT DEFAULT 0;
    DECLARE v_wins INT DEFAULT 0;
    DECLARE v_win_rate DECIMAL(5, 2) DEFAULT 0.00;

    SELECT b.room_id
      INTO v_room_id
      FROM Bookings b
     WHERE b.booking_id = NEW.booking_id;

    SELECT COUNT(*),
           COALESCE(SUM(CASE WHEN gs.is_escaped = TRUE THEN 1 ELSE 0 END), 0)
      INTO v_total_games, v_wins
      FROM Game_Sessions gs
      JOIN Bookings b ON gs.booking_id = b.booking_id
     WHERE b.room_id = v_room_id;

    IF v_total_games > 0 THEN
        SET v_win_rate = ROUND((v_wins / v_total_games) * 100, 2);

        IF v_win_rate < 10.00 THEN
            INSERT INTO Room_WinRate_Alerts (
                room_id,
                calculated_win_rate,
                total_games_evaluated,
                alert_type,
                recommended_action,
                resolved
            )
            VALUES (
                v_room_id,
                v_win_rate,
                v_total_games,
                'LOW_WIN_RATE_PROMO',
                'Review puzzle difficulty or market as a high-challenge dream promo',
                FALSE
            );
        END IF;
    END IF;
END


DELIMITER ;


/* 1. SCENARIO: THE OWNER WANTS TO SEE THE MOST EXPENSIVE ROOMS. */
SELECT room_name, difficulty_level, base_price
FROM Dream_Rooms
ORDER BY base_price DESC
LIMIT 5;

/* 2. SCENARIO: A BEGINNER TEAM WANTS AN EASY ROOM. */
SELECT room_name, dream_theme, time_limit_minutes
FROM Dream_Rooms
WHERE difficulty_level = 'Easy';

/* 3. SCENARIO: THE MANAGER NEEDS A LIST OF GAME MASTERS. */
SELECT first_name, last_name, hire_date
FROM Employees
WHERE role = 'Game Master'
ORDER BY hire_date;

/* 4. SCENARIO: WHICH GAMES DID THE TEAMS LOSE AS WELL AS IN WHICH ROOMS? */
SELECT r.room_name, t.team_name, gs.hints_used, gs.punishment_triggered
FROM Game_Sessions gs
JOIN Bookings b ON gs.booking_id = b.booking_id
JOIN Dream_Rooms r ON b.room_id = r.room_id
JOIN Teams t ON b.team_id = t.team_id
WHERE gs.is_escaped = FALSE
ORDER BY gs.hints_used DESC;

/* 5. SCENARIO: WHAT BOOKINGS ARE COMING UP? */
SELECT b.booking_id, r.room_name, t.team_name, b.session_start, b.total_amount
FROM Bookings b
JOIN Dream_Rooms r ON b.room_id = r.room_id
JOIN Teams t ON b.team_id = t.team_id
WHERE b.booking_status = 'Confirmed'
ORDER BY b.session_start;

/* 6. SCENARIO: WHO LEFT THE BEST CUSTOMER REVIEWS? */
SELECT c.first_name, c.last_name, rv.rating, rv.comment
FROM Reviews rv
JOIN Customers c ON rv.customer_id = c.customer_id
WHERE rv.rating = 5
ORDER BY rv.submitted_at DESC;


/* STORED PROCEDURES */

DROP PROCEDURE IF EXISTS GetRoomBookings;

CREATE PROCEDURE GetRoomBookings(IN p_room_id INT)
SELECT b.booking_id, r.room_name, t.team_name, b.session_start, b.booking_status, b.total_amount
FROM Bookings b
JOIN Dream_Rooms r ON b.room_id = r.room_id
JOIN Teams t ON b.team_id = t.team_id
WHERE b.room_id = p_room_id
ORDER BY b.session_start;

/* STORED PROCEDURES */
CALL GetRoomBookings(9);


-- WARNING: Original setup below drops and recreates EscapeYourDreamsDB. Use only in a disposable test schema/server.
DROP DATABASE IF EXISTS EscapeYourDreamsDB;
CREATE DATABASE EscapeYourDreamsDB;
USE EscapeYourDreamsDB;

/* 1. CORE CATALOG: DREAM ROOMS & Puzzles */
DROP TABLE IF EXISTS Dream_Rooms;
CREATE TABLE Dream_Rooms (
    room_id INT AUTO_INCREMENT PRIMARY KEY,
    room_name VARCHAR(100) NOT NULL UNIQUE,
    dream_theme VARCHAR(100) NOT NULL,
    difficulty_level VARCHAR(20) NOT NULL,
    time_limit_minutes INT NOT NULL DEFAULT 60,
    max_team_size INT NOT NULL DEFAULT 8,
    base_price DECIMAL(8, 2) NOT NULL,
    punishment_description TEXT NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

INSERT INTO Dream_Rooms
(room_id, room_name, dream_theme, difficulty_level, time_limit_minutes, max_team_size, base_price, punishment_description, is_active)
VALUES
(1, "Falling Dreams", "Falling", "Medium", 60, 8, 32.00, "Team wakes up and retells the dream.", TRUE),
(2, "Lost Hallway", "Getting Lost", "Hard", 60, 6, 36.00, "All doors lock and the team is led out.", TRUE),
(3, "Surprise Exam", "School Anxiety", "Easy", 45, 8, 28.00, "Time is up and the team hands in their papers.", TRUE),
(4, "Sky Carnival", "Flying", "Medium", 60, 8, 34.00, "The lights go out and the team lands.", TRUE),
(5, "Mirror Room", "Nightmares", "Expert", 75, 6, 40.00, "The mirrors fog over and the team exits.", TRUE),
(6, "Deep Sea", "Water", "Medium", 60, 8, 33.00, "The water rises and the team surfaces.", TRUE),
(7, "Old House", "Nostalgia", "Easy", 45, 6, 27.00, "The lights fade and it is bedtime.", TRUE),
(8, "Time Loop", "Deja Vu", "Hard", 60, 6, 38.00, "The clock resets to the start.", TRUE),
(9, "Shadow Chase", "Being Chased", "Expert", 60, 5, 42.00, "The shadow catches the team.", TRUE),
(10, "Dream Garden", "Lucid Dreaming", "Medium", 60, 8, 31.00, "The garden fades and the team wakes up.", TRUE);

SELECT * FROM Dream_Rooms;

DROP TABLE IF EXISTS Puzzles;
CREATE TABLE Puzzles (
    puzzle_id INT AUTO_INCREMENT PRIMARY KEY,
    room_id INT NOT NULL,
    puzzle_title VARCHAR(100) NOT NULL,
    puzzle_type VARCHAR(50) NOT NULL,
    sequence_order INT NOT NULL,
    avg_solve_seconds INT NOT NULL DEFAULT 300,
    hint_available BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT fk_puzzles_room
        FOREIGN KEY (room_id) REFERENCES Dream_Rooms(room_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT uq_room_puzzle_order UNIQUE (room_id, sequence_order)
);

INSERT INTO Puzzles (room_id, puzzle_title, puzzle_type, sequence_order, avg_solve_seconds, hint_available)
VALUES
(1, 'Parachute Code', 'Cipher', 1, 420, TRUE),
(1, 'Cloud Count', 'Pattern', 2, 360, TRUE),
(2, 'Door Riddle', 'Logic', 1, 480, TRUE),
(2, 'Whispers', 'Audio', 2, 540, TRUE),
(3, 'Quiz Lock', 'Logic', 1, 300, TRUE),
(3, 'Seating Chart', 'Pattern', 2, 330, TRUE),
(4, 'Balloon Pop', 'Pattern', 1, 360, TRUE),
(4, 'Gear Wheel', 'Mechanical', 2, 480, TRUE),
(5, 'Mirror Flip', 'Visual', 1, 600, TRUE),
(5, 'Broken Glass', 'Physical', 2, 660, TRUE),
(6, 'Treasure Map', 'Visual', 1, 420, TRUE),
(6, 'Bubble Code', 'Cipher', 2, 390, TRUE),
(7, 'Toy Box', 'Memory', 1, 300, TRUE),
(7, 'Story Clues', 'Logic', 2, 330, TRUE),
(8, 'Clock Code', 'Cipher', 1, 480, TRUE),
(8, 'Melody', 'Audio', 2, 540, TRUE),
(9, 'Light Path', 'Physical', 1, 600, TRUE),
(9, 'Shadow Match', 'Visual', 2, 660, TRUE),
(10, 'Flower Order', 'Pattern', 1, 360, TRUE),
(10, 'Wind Chimes', 'Audio', 2, 420, TRUE);

SELECT * FROM Puzzles;

/* 2. USERS & Teams */
DROP TABLE IF EXISTS Customers;
CREATE TABLE Customers (
    customer_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(120) NOT NULL UNIQUE,
    phone VARCHAR(25),
    city VARCHAR(60) DEFAULT 'Minneapolis',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO Customers (customer_id, first_name, last_name, email, phone, city)
VALUES
(501, 'Shea', 'Whitehead', 'shea.whitehead@example.com', '651-555-0101', 'Minneapolis'),
(502, 'Yousuf', 'Mccoy', 'yousuf.mccoy@example.com', '651-555-0102', 'St. Paul'),
(503, 'Jovan', 'Wheeler', 'jovan.wheeler@example.com', '651-555-0103', 'Minneapolis'),
(504, 'Marie', 'Richmond', 'marie.richmond@example.com', '651-555-0104', 'Bloomington'),
(505, 'Elouise', 'Mccormick', 'elouise.mccormick@example.com', '651-555-0105', 'Eagan'),
(506, 'Cohen', 'Jackson', 'cohen.jackson@example.com', '651-555-0106', 'Minneapolis'),
(507, 'Izaak', 'Saunders', 'izaak.saunders@example.com', '651-555-0107', 'Edina'),
(508, 'Alexandria', 'Maynard', 'alexandria.maynard@example.com', '651-555-0108', 'St. Paul'),
(509, 'Eliot', 'Wilkerson', 'eliot.wilkerson@example.com', '651-555-0109', 'Minneapolis'),
(510, 'Faris', 'Stafford', 'faris.stafford@example.com', '651-555-0110', 'Burnsville'),
(511, 'Allen', 'Ward', 'allen.ward@example.com', '651-555-0111', 'Minneapolis'),
(512, 'Jan', 'Lawrence', 'jan.lawrence@example.com', '651-555-0112', 'Eagan');

SELECT * FROM Customers;


DROP TABLE IF EXISTS Teams;
CREATE TABLE Teams (
    team_id INT AUTO_INCREMENT PRIMARY KEY,
    captain_customer_id INT NOT NULL,
    team_name VARCHAR(100) NOT NULL,
    team_size INT NOT NULL DEFAULT 1,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_teams_captain
        FOREIGN KEY (captain_customer_id) REFERENCES Customers(customer_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

INSERT INTO Teams (team_id, captain_customer_id, team_name, team_size)
VALUES
(101, 501, 'Dream Chasers', 3),
(102, 504, 'Night Owls', 3),
(103, 507, 'Sleepwalkers', 2),
(104, 509, 'Lucid Squad', 3),
(105, 512, 'Wake Up Crew', 2),
(106, 502, 'Cloud Nine', 2),
(107, 503, 'Midnight Minds', 3),
(108, 508, 'REM Runners', 2),
(109, 511, 'Snooze Squad', 2),
(110, 506, 'Dream Team', 3);

SELECT * FROM Teams;



DROP TABLE IF EXISTS Team_Members;
CREATE TABLE Team_Members (
    team_member_id INT AUTO_INCREMENT PRIMARY KEY,
    team_id INT NOT NULL,
    customer_id INT NOT NULL,
    role_in_team VARCHAR(40) DEFAULT 'Player',
    joined_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_tm_team
        FOREIGN KEY (team_id) REFERENCES Teams(team_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_tm_customer
        FOREIGN KEY (customer_id) REFERENCES Customers(customer_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT uq_team_customer UNIQUE (team_id, customer_id)
);

INSERT INTO Team_Members (team_member_id, team_id, customer_id, role_in_team)
VALUES
(1011, 101, 501, 'Captain'),
(1012, 101, 502, 'Player'),
(1013, 101, 503, 'Player'),
(1021, 102, 504, 'Captain'),
(1022, 102, 505, 'Player'),
(1023, 102, 506, 'Player'),
(1031, 103, 507, 'Captain'),
(1032, 103, 508, 'Player'),
(1041, 104, 509, 'Captain'),
(1042, 104, 510, 'Player'),
(1043, 104, 511, 'Player'),
(1051, 105, 512, 'Captain'),
(1052, 105, 501, 'Player'),
(1061, 106, 502, 'Captain'),
(1062, 106, 505, 'Player'),
(1071, 107, 503, 'Captain'),
(1072, 107, 506, 'Player'),
(1073, 107, 509, 'Player'),
(1081, 108, 508, 'Captain'),
(1082, 108, 510, 'Player'),
(1091, 109, 511, 'Captain'),
(1092, 109, 504, 'Player'),
(1101, 110, 506, 'Captain'),
(1102, 110, 507, 'Player'),
(1103, 110, 512, 'Player');


SELECT * FROM Team_Members;


/* 3. OPERATIONS & STAFF */
DROP TABLE IF EXISTS Employees;
CREATE TABLE Employees (
    employee_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    role VARCHAR(50) NOT NULL,
    hire_date DATE NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

INSERT INTO Employees (employee_id, first_name, last_name, role, hire_date, is_active)
VALUES
(301, 'Katherine', 'Dale', 'Manager', '2023-01-15', TRUE),
(302, 'Ezra', 'Bradford', 'Front Desk', '2023-03-20', TRUE),
(303, 'Aaliyah', 'Barnett', 'Front Desk', '2023-06-10', TRUE),
(304, 'Lula', 'Walsh', 'Game Master', '2023-02-01', TRUE),
(305, 'Dawson', 'Phelps', 'Game Master', '2023-04-12', TRUE),
(306, 'Princess', 'Yates', 'Game Master', '2023-08-05', TRUE),
(307, 'Alexia', 'Foster', 'Game Master', '2024-01-22', TRUE),
(308, 'Jayson', 'Benitez', 'Game Master', '2024-03-18', TRUE),
(309, 'Allen', 'Cassidy', 'Front Desk', '2024-06-03', TRUE),
(310, 'Steve', 'Scott', 'Game Master', '2024-09-09', TRUE);

SELECT * FROM Employees;


/* 4. TRANSACTIONS & SCHEDULING */
DROP TABLE IF EXISTS Bookings;
CREATE TABLE Bookings (
    booking_id INT AUTO_INCREMENT PRIMARY KEY,
    room_id INT NOT NULL,
    team_id INT NOT NULL,
    booked_by_employee_id INT NOT NULL,
    session_start DATETIME NOT NULL,
    session_end DATETIME NOT NULL,
    booking_status VARCHAR(20) NOT NULL DEFAULT 'Confirmed',
    total_amount DECIMAL(8, 2) NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_bookings_room
        FOREIGN KEY (room_id) REFERENCES Dream_Rooms(room_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_bookings_team
        FOREIGN KEY (team_id) REFERENCES Teams(team_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_bookings_employee
        FOREIGN KEY (booked_by_employee_id) REFERENCES Employees(employee_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

INSERT INTO Bookings (booking_id, room_id, team_id, booked_by_employee_id, session_start, session_end, booking_status, total_amount)
VALUES
(401, 1, 101, 302, '2026-11-01 14:00:00', '2026-11-01 15:00:00', 'Completed', 96.00),
(402, 2, 102, 303, '2026-11-04 15:00:00', '2026-11-04 16:00:00', 'Completed', 108.00),
(403, 3, 103, 302, '2026-11-07 13:00:00', '2026-11-07 13:45:00', 'Completed', 56.00),
(404, 9, 104, 303, '2026-11-08 18:00:00', '2026-11-08 19:00:00', 'Completed', 126.00),
(405, 5, 105, 309, '2026-11-11 19:00:00', '2026-11-11 20:15:00', 'Completed', 80.00),
(406, 9, 106, 302, '2026-11-14 17:00:00', '2026-11-14 18:00:00', 'Completed', 84.00),
(407, 4, 107, 303, '2026-11-15 16:00:00', '2026-11-15 17:00:00', 'Completed', 102.00),
(408, 8, 108, 309, '2026-11-18 14:00:00', '2026-11-18 15:00:00', 'Completed', 76.00),
(409, 6, 109, 302, '2026-11-21 12:00:00', '2026-11-21 13:00:00', 'Completed', 66.00),
(410, 7, 110, 303, '2026-11-27 11:00:00', '2026-11-27 11:45:00', 'Completed', 81.00),
(411, 10, 101, 309, '2026-12-06 15:00:00', '2026-12-06 16:00:00', 'Cancelled', 93.00),
(412, 9, 102, 302, '2026-12-12 18:00:00', '2026-12-12 19:00:00', 'Confirmed', 126.00);

SELECT * FROM Bookings;


DROP TABLE IF EXISTS Payments;
CREATE TABLE Payments (
    payment_id INT AUTO_INCREMENT PRIMARY KEY,
    booking_id INT NOT NULL,
    payment_method VARCHAR(30) NOT NULL,
    amount_paid DECIMAL(8, 2) NOT NULL,
    payment_status VARCHAR(20) NOT NULL DEFAULT 'Completed',
    paid_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_payments_booking
        FOREIGN KEY (booking_id) REFERENCES Bookings(booking_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

INSERT INTO Payments (payment_id, booking_id, payment_method, amount_paid, payment_status)
VALUES
(601, 401, 'Credit', 96.00, 'Completed'),
(602, 402, 'Debit', 108.00, 'Completed'),
(603, 403, 'Cash', 56.00, 'Completed'),
(604, 404, 'Credit', 126.00, 'Completed'),
(605, 405, 'Apple Pay', 80.00, 'Completed'),
(606, 406, 'Debit', 84.00, 'Completed'),
(607, 407, 'Credit', 102.00, 'Completed'),
(608, 408, 'Apple Pay', 76.00, 'Completed'),
(609, 409, 'Cash', 66.00, 'Completed'),
(610, 410, 'Credit', 81.00, 'Completed'),
(611, 411, 'Credit', 93.00, 'Refunded'),
(612, 412, 'Debit', 40.00, 'Deposit');

SELECT * FROM Payments;


/* 5. GAMEPLAY, OUTCOMES & Reviews */
DROP TABLE IF EXISTS Game_Sessions;
CREATE TABLE Game_Sessions (
    session_id INT AUTO_INCREMENT PRIMARY KEY,
    booking_id INT NOT NULL UNIQUE,
    game_master_id INT NOT NULL,
    actual_start DATETIME NOT NULL,
    actual_end DATETIME,
    completion_seconds INT,
    hints_used INT NOT NULL DEFAULT 0,
    is_escaped BOOLEAN NOT NULL DEFAULT FALSE,
    punishment_triggered BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT fk_sessions_booking
        FOREIGN KEY (booking_id) REFERENCES Bookings(booking_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_sessions_gm
        FOREIGN KEY (game_master_id) REFERENCES Employees(employee_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

INSERT INTO Game_Sessions (session_id, booking_id, game_master_id, actual_start, actual_end, completion_seconds, hints_used, is_escaped, punishment_triggered)
VALUES
(701, 401, 304, '2026-11-01 14:02:00', '2026-11-01 14:51:30', 2970, 2, TRUE, FALSE),
(702, 402, 305, '2026-11-04 15:01:00', '2026-11-04 16:01:00', 3600, 3, FALSE, TRUE),
(703, 403, 306, '2026-11-07 13:00:00', '2026-11-07 13:38:20', 2300, 1, TRUE, FALSE),
(704, 404, 307, '2026-11-08 18:03:00', '2026-11-08 19:03:00', 3600, 4, FALSE, TRUE),
(705, 405, 308, '2026-11-11 19:00:00', '2026-11-11 20:15:00', 4500, 5, FALSE, TRUE),
(706, 406, 310, '2026-11-14 17:02:00', '2026-11-14 18:02:00', 3600, 4, FALSE, TRUE),
(707, 407, 304, '2026-11-15 16:00:00', '2026-11-15 16:52:10', 3130, 2, TRUE, FALSE),
(708, 408, 305, '2026-11-18 14:01:00', '2026-11-18 15:01:00', 3600, 3, FALSE, TRUE),
(709, 409, 306, '2026-11-21 12:00:00', '2026-11-21 12:47:40', 2860, 1, TRUE, FALSE),
(710, 410, 307, '2026-11-27 11:00:00', '2026-11-27 11:33:05', 1985, 0, TRUE, FALSE);


SELECT * FROM Game_Sessions;


DROP TABLE IF EXISTS Puzzle_Attempts;
CREATE TABLE Puzzle_Attempts (
    attempt_id INT AUTO_INCREMENT PRIMARY KEY,
    session_id INT NOT NULL,
    puzzle_id INT NOT NULL,
    solved BOOLEAN NOT NULL DEFAULT FALSE,
    solve_duration_seconds INT,
    hints_used_on_puzzle INT NOT NULL DEFAULT 0,
    CONSTRAINT fk_attempts_session
        FOREIGN KEY (session_id) REFERENCES Game_Sessions(session_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_attempts_puzzle
        FOREIGN KEY (puzzle_id) REFERENCES Puzzles(puzzle_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT uq_session_puzzle UNIQUE (session_id, puzzle_id)
);

INSERT INTO Puzzle_Attempts (attempt_id, session_id, puzzle_id, solved, solve_duration_seconds, hints_used_on_puzzle)
VALUES
(901, 701, 1, TRUE, 1500, 1),
(902, 701, 2, TRUE, 1470, 1),
(903, 702, 3, TRUE, 1800, 2),
(904, 702, 4, FALSE, NULL, 1),
(905, 703, 5, TRUE, 1100, 0),
(906, 703, 6, TRUE, 1200, 1),
(907, 704, 17, TRUE, 2200, 2),
(908, 704, 18, FALSE, NULL, 2),
(909, 705, 9, TRUE, 2400, 2),
(910, 705, 10, FALSE, NULL, 3),
(911, 706, 17, FALSE, NULL, 2),
(912, 706, 18, FALSE, NULL, 2),
(913, 707, 7, TRUE, 1600, 1),
(914, 707, 8, TRUE, 1530, 1),
(915, 708, 15, TRUE, 2500, 2),
(916, 708, 16, FALSE, NULL, 1),
(917, 709, 11, TRUE, 1400, 1),
(918, 709, 12, TRUE, 1460, 0),
(919, 710, 13, TRUE, 900, 0),
(920, 710, 14, TRUE, 1085, 0);

SELECT * FROM Puzzle_Attempts;



DROP TABLE IF EXISTS Reviews;
CREATE TABLE Reviews (
    review_id INT AUTO_INCREMENT PRIMARY KEY,
    session_id INT NOT NULL,
    customer_id INT NOT NULL,
    rating TINYINT NOT NULL,
    comment TEXT,
    submitted_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_review_rating CHECK (rating BETWEEN 1 AND 5),
    CONSTRAINT fk_reviews_session
        FOREIGN KEY (session_id) REFERENCES Game_Sessions(session_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_reviews_customer
        FOREIGN KEY (customer_id) REFERENCES Customers(customer_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

INSERT INTO Reviews (review_id, session_id, customer_id, rating, comment, submitted_at)
VALUES
(1001, 701, 501, 5, 'Loved the falling effects!', '2026-11-01 16:10:00'),
(1002, 701, 502, 4, 'Great Puzzles, a little loud.', '2026-11-01 17:30:00'),
(1003, 702, 504, 3, 'Hard but fun.', '2026-11-04 18:00:00'),
(1004, 703, 507, 5, 'Easy and a great first room.', '2026-11-07 15:20:00'),
(1005, 704, 509, 2, 'Too hard for us.', '2026-11-08 21:00:00'),
(1006, 705, 512, 3, 'Cool mirrors, ran out of time.', '2026-11-11 22:15:00'),
(1007, 706, 502, 2, 'We got stuck early.', '2026-11-14 20:00:00'),
(1008, 707, 503, 5, 'Best room so far!', '2026-11-15 18:45:00'),
(1009, 708, 508, 3, 'Confusing at the end.', '2026-11-18 17:00:00'),
(1010, 709, 511, 4, 'Nice underwater theme.', '2026-11-21 14:30:00'),
(1011, 710, 506, 5, 'Cozy and fun.', '2026-11-27 13:15:00'),
(1012, 710, 512, 4, 'Nice for beginners.', '2026-11-27 14:00:00');

SELECT * FROM Reviews;


/* 6. ANALYTICS & AUTOMATED <10% WIN-RATE ALERTS */
DROP TABLE IF EXISTS Room_WinRate_Alerts;
CREATE TABLE Room_WinRate_Alerts (
    alert_id INT AUTO_INCREMENT PRIMARY KEY,
    room_id INT NOT NULL,
    calculated_win_rate DECIMAL(5, 2) NOT NULL,
    total_games_evaluated INT NOT NULL,
    alert_type VARCHAR(40) NOT NULL DEFAULT 'LOW_WIN_RATE_PROMO',
    recommended_action VARCHAR(150) NOT NULL,
    triggered_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    resolved BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT fk_alerts_room
        FOREIGN KEY (room_id) REFERENCES Dream_Rooms(room_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

INSERT INTO Room_WinRate_Alerts (alert_id, room_id, calculated_win_rate, total_games_evaluated, alert_type, recommended_action, triggered_at, resolved)
VALUES
(801, 2, 0.00, 1, 'LOW_WIN_RATE_PROMO', 'Review puzzle difficulty or market as a high-challenge dream promo', '2026-11-04 16:01:00', FALSE),
(802, 9, 0.00, 1, 'LOW_WIN_RATE_PROMO', 'Review puzzle difficulty or market as a high-challenge dream promo', '2026-11-08 19:03:00', FALSE),
(803, 5, 0.00, 1, 'LOW_WIN_RATE_PROMO', 'Review puzzle difficulty or market as a high-challenge dream promo', '2026-11-11 20:15:00', FALSE),
(804, 9, 0.00, 2, 'LOW_WIN_RATE_PROMO', 'Review puzzle difficulty or market as a high-challenge dream promo', '2026-11-14 18:02:00', FALSE),
(805, 8, 0.00, 1, 'LOW_WIN_RATE_PROMO', 'Review puzzle difficulty or market as a high-challenge dream promo', '2026-11-18 15:01:00', FALSE),
(806, 2, 0.00, 1, 'LOW_WIN_RATE_PROMO', 'Add extra hints cards to the room', '2026-11-22 09:00:00', TRUE),
(807, 5, 0.00, 1, 'LOW_WIN_RATE_PROMO', 'Add extra hints cards to the room', '2026-11-22 09:05:00', TRUE),
(808, 8, 0.00, 1, 'LOW_WIN_RATE_PROMO', 'Add extra hints cards to the room', '2026-11-22 09:10:00', TRUE),
(809, 9, 0.00, 2, 'LOW_WIN_RATE_PROMO', 'Market as a high-challenge dream promo', '2026-11-23 09:00:00', TRUE),
(810, 9, 0.00, 2, 'LOW_WIN_RATE_PROMO', 'Lowered difficulty on the final puzzler', '2026-11-24 09:00:00', FALSE);

SELECT * FROM Room_WinRate_Alerts;


/* Helpful reporting & scheduling indexes */
CREATE INDEX idx_bookings_session_start ON Bookings(session_start);
CREATE INDEX idx_bookings_room_status ON Bookings(room_id, booking_status);
CREATE INDEX idx_sessions_escaped ON Game_Sessions(is_escaped);
CREATE INDEX idx_reviews_rating ON Reviews(rating);

/* 1. SCENARIO: THE OWNER WANTS TO SEE THE MOST EXPENSIVE ROOMS. */
SELECT room_name, difficulty_level, base_price
FROM Dream_Rooms
ORDER BY base_price DESC
LIMIT 5;

/* 2. SCENARIO: A BEGINNER TEAM WANTS AN EASY ROOM. */
SELECT room_name, dream_theme, time_limit_minutes
FROM Dream_Rooms
WHERE difficulty_level = 'Easy';

/* 3. SCENARIO: THE MANAGER NEEDS A LIST OF GAME MASTERS. */
SELECT first_name, last_name, hire_date
FROM Employees
WHERE role = 'Game Master'
ORDER BY hire_date;

/* 4. SCENARIO: WHICH GAMES DID THE Teams LOSE AS WELL AS IN WHICH ROOMS? */
SELECT r.room_name, t.team_name, gs.hints_used, gs.punishment_triggered
FROM Game_Sessions gs
JOIN Bookings b ON gs.booking_id = b.booking_id
JOIN Dream_Rooms r ON b.room_id = r.room_id
JOIN Teams t ON b.team_id = t.team_id
WHERE gs.is_escaped = FALSE
ORDER BY gs.hints_used DESC;

/* 5. SCENARIO: WHAT Bookings ARE COMING UP? */
SELECT b.booking_id, r.room_name, t.team_name, b.session_start, b.total_amount
FROM Bookings b
JOIN Dream_Rooms r ON b.room_id = r.room_id
JOIN Teams t ON b.team_id = t.team_id
WHERE b.booking_status = 'Confirmed'
ORDER BY b.session_start;

/* 6. SCENARIO: WHO LEFT THE BEST CUSTOMER Reviews? */
SELECT c.first_name, c.last_name, rv.rating, rv.comment
FROM Reviews rv
JOIN Customers c ON rv.customer_id = c.customer_id
WHERE rv.rating = 5
ORDER BY rv.submitted_at DESC;


/* STORED PROCEDURES */

DROP PROCEDURE IF EXISTS GetRoomBookings;

CREATE PROCEDURE GetRoomBookings(IN p_room_id INT)
SELECT b.booking_id, r.room_name, t.team_name, b.session_start, b.booking_status, b.total_amount
FROM Bookings b
JOIN Dream_Rooms r ON b.room_id = r.room_id
JOIN Teams t ON b.team_id = t.team_id
WHERE b.room_id = p_room_id
ORDER BY b.session_start;

/* STORED PROCEDURES */
CALL GetRoomBookings(9);



/* PART 3: Business Intelligence and Automation
   Run after Part 2 tables and sample data exist.
   Select the existing project schema before running this script.
*/

/* KPI 1: Net recorded cash collected by room (completed payments and deposits;
   refunded payment records excluded). This is not profit. */
CREATE OR REPLACE VIEW vw_room_revenue AS
SELECT r.room_id, r.room_name,
       COALESCE(SUM(CASE WHEN p.payment_status IN ('Completed','Deposit')
                    AND b.booking_status <> 'Cancelled' THEN p.amount_paid ELSE 0 END),0) AS cash_collected
FROM Dream_Rooms r
LEFT JOIN Bookings b ON b.room_id = r.room_id
LEFT JOIN Payments p ON p.booking_id = b.booking_id
GROUP BY r.room_id, r.room_name;

/* KPI 2: Escape success rate among finished sessions. */
CREATE OR REPLACE VIEW vw_room_win_rate AS
SELECT r.room_id, r.room_name, COUNT(g.session_id) AS completed_games,
       SUM(CASE WHEN g.is_escaped = TRUE THEN 1 ELSE 0 END) AS wins,
       ROUND(100.0 * SUM(CASE WHEN g.is_escaped = TRUE THEN 1 ELSE 0 END)
             / NULLIF(COUNT(g.session_id),0),2) AS win_rate_pct
FROM Dream_Rooms r
LEFT JOIN Bookings b ON b.room_id = r.room_id
LEFT JOIN Game_Sessions g ON g.booking_id = b.booking_id AND g.actual_end IS NOT NULL
GROUP BY r.room_id, r.room_name;

/* KPI 3: Customer satisfaction by room. */
CREATE OR REPLACE VIEW vw_room_satisfaction AS
SELECT r.room_id, r.room_name, COUNT(v.review_id) AS review_count,
       ROUND(AVG(v.rating),2) AS average_rating
FROM Dream_Rooms r
LEFT JOIN Bookings b ON b.room_id = r.room_id
LEFT JOIN Game_Sessions g ON g.booking_id = b.booking_id
LEFT JOIN Reviews v ON v.session_id = g.session_id
GROUP BY r.room_id, r.room_name;

/* KPI 4: Booking demand and completion by room. */
CREATE OR REPLACE VIEW vw_room_booking_performance AS
SELECT r.room_id, r.room_name, COUNT(b.booking_id) AS total_bookings,
       SUM(CASE WHEN b.booking_status = 'Completed' THEN 1 ELSE 0 END) AS completed_bookings,
       SUM(CASE WHEN b.booking_status = 'Confirmed' THEN 1 ELSE 0 END) AS confirmed_bookings,
       SUM(CASE WHEN b.booking_status = 'Cancelled' THEN 1 ELSE 0 END) AS cancelled_bookings
FROM Dream_Rooms r LEFT JOIN Bookings b ON b.room_id = r.room_id
GROUP BY r.room_id, r.room_name;

DROP TRIGGER IF EXISTS trg_check_room_win_rate_insert;
DROP TRIGGER IF EXISTS trg_validate_team_capacity;
DROP TRIGGER IF EXISTS trg_prevent_booking_overlap;
DROP TRIGGER IF EXISTS trg_validate_game_session;
DELIMITER //

/* Trigger 1: Corrected original low win-rate alert. */
CREATE TRIGGER trg_check_room_win_rate_insert
AFTER INSERT ON Game_Sessions FOR EACH ROW
BEGIN
    DECLARE v_room_id INT;
    DECLARE v_total INT;
    DECLARE v_rate DECIMAL(5,2);
    IF NEW.actual_end IS NOT NULL THEN
        SELECT room_id INTO v_room_id FROM Bookings WHERE booking_id = NEW.booking_id;
        SELECT completed_games, win_rate_pct INTO v_total, v_rate
        FROM vw_room_win_rate WHERE room_id = v_room_id;
        IF v_total > 0 AND v_rate < 10.00 THEN
            INSERT INTO Room_WinRate_Alerts
                (room_id, calculated_win_rate, total_games_evaluated, recommended_action)
            VALUES (v_room_id, v_rate, v_total,
                'Review puzzle difficulty or market as a high-challenge dream promo');
        END IF;
    END IF;
END//

/* Trigger 2: Prevent oversized teams from booking a room. */
CREATE TRIGGER trg_validate_team_capacity
BEFORE INSERT ON Bookings FOR EACH ROW
BEGIN
    DECLARE v_size INT;
    DECLARE v_capacity INT;
    SELECT team_size INTO v_size FROM Teams WHERE team_id = NEW.team_id;
    SELECT max_team_size INTO v_capacity FROM Dream_Rooms WHERE room_id = NEW.room_id;
    IF NEW.booking_status <> 'Cancelled' AND (v_size < 1 OR v_size > v_capacity) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Team size exceeds room capacity or is invalid';
    END IF;
END//

/* Trigger 3: Prevent invalid time ranges and overlapping room bookings. */
CREATE TRIGGER trg_prevent_booking_overlap
BEFORE INSERT ON Bookings FOR EACH ROW
BEGIN
    IF NEW.session_end <= NEW.session_start THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Booking end must be after start';
    END IF;
    IF NEW.booking_status <> 'Cancelled' AND EXISTS (
        SELECT 1 FROM Bookings b WHERE b.room_id = NEW.room_id
          AND b.booking_status <> 'Cancelled'
          AND NEW.session_start < b.session_end AND NEW.session_end > b.session_start
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Room already booked for this time';
    END IF;
END//

/* Trigger 4: Prevent contradictory gameplay results. */
CREATE TRIGGER trg_validate_game_session
BEFORE INSERT ON Game_Sessions FOR EACH ROW
BEGIN
    IF NEW.is_escaped = TRUE AND NEW.punishment_triggered = TRUE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Successful escape cannot trigger failure punishment';
    END IF;
    IF NEW.actual_end IS NOT NULL AND NEW.actual_end < NEW.actual_start THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Game end cannot precede start';
    END IF;
END//
DELIMITER ;

/* Demo and verification: run individually for screenshots. */
SELECT * FROM vw_room_revenue ORDER BY cash_collected DESC;
SELECT * FROM vw_room_win_rate ORDER BY win_rate_pct;
SELECT * FROM vw_room_satisfaction ORDER BY average_rating DESC;
SELECT * FROM vw_room_booking_performance ORDER BY total_bookings DESC;
SHOW TRIGGERS;
