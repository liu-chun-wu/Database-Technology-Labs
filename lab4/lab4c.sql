-- ============================================================
-- BrianAir Database Implementation
-- Assignment 4c
-- Students: Chun-Wu Liu, Chia-Hsuan Hu
-- ============================================================

-- ------------------------------------------------------------
-- Drop old objects
-- ------------------------------------------------------------
DROP VIEW IF EXISTS allFlights;

DROP TRIGGER IF EXISTS generateTicketNumbers;

DROP PROCEDURE IF EXISTS addYear;
DROP PROCEDURE IF EXISTS addDay;
DROP PROCEDURE IF EXISTS addDestination;
DROP PROCEDURE IF EXISTS addRoute;
DROP PROCEDURE IF EXISTS addFlight;
DROP PROCEDURE IF EXISTS addReservation;
DROP PROCEDURE IF EXISTS addPassenger;
DROP PROCEDURE IF EXISTS addContact;
DROP PROCEDURE IF EXISTS addPayment;

DROP FUNCTION IF EXISTS calculateFreeSeats;
DROP FUNCTION IF EXISTS calculatePrice;

DROP TABLE IF EXISTS Payment;
DROP TABLE IF EXISTS Reservation_Passenger;
DROP TABLE IF EXISTS Reservation;
DROP TABLE IF EXISTS Passenger;
DROP TABLE IF EXISTS Flight;
DROP TABLE IF EXISTS WeeklyFlight;
DROP TABLE IF EXISTS RoutePrice;
DROP TABLE IF EXISTS Route;
DROP TABLE IF EXISTS Airport;
DROP TABLE IF EXISTS WeekdayFactor;
DROP TABLE IF EXISTS Year;

-- ------------------------------------------------------------
-- Q2.Create tables
-- ------------------------------------------------------------
CREATE TABLE Year (
    year INT,
    profit_factor DOUBLE NOT NULL,
    PRIMARY KEY (year)
);

CREATE TABLE Airport (
    airport_code VARCHAR(3),
    name VARCHAR(30) NOT NULL,
    country VARCHAR(30) NOT NULL,
    PRIMARY KEY (airport_code)
);

CREATE TABLE Passenger (
    passport_number INT,
    name VARCHAR(30) NOT NULL,
    PRIMARY KEY (passport_number)
);

CREATE TABLE WeekdayFactor (
    year INT,
    weekday VARCHAR(10),
    weekday_factor DOUBLE NOT NULL,
    PRIMARY KEY (year, weekday),
    FOREIGN KEY (year) REFERENCES Year(year)
);

CREATE TABLE Route (
    route_id INT AUTO_INCREMENT,
    arrival_airport_code VARCHAR(3) NOT NULL,
    departure_airport_code VARCHAR(3) NOT NULL,
    PRIMARY KEY (route_id),
    UNIQUE (departure_airport_code, arrival_airport_code),
    FOREIGN KEY (departure_airport_code) REFERENCES Airport(airport_code),
    FOREIGN KEY (arrival_airport_code) REFERENCES Airport(airport_code)
);

CREATE TABLE RoutePrice (
    year INT,
    route_id INT,
    route_price DOUBLE NOT NULL,
    PRIMARY KEY (year, route_id),
    FOREIGN KEY (year) REFERENCES Year(year),
    FOREIGN KEY (route_id) REFERENCES Route(route_id)
);

CREATE TABLE WeeklyFlight (
    weekly_flight_id INT AUTO_INCREMENT,
    departure_time TIME NOT NULL,
    route_id INT NOT NULL,
    weekday VARCHAR(10) NOT NULL,
    year INT NOT NULL,
    PRIMARY KEY (weekly_flight_id),
    FOREIGN KEY (route_id) REFERENCES Route(route_id),
    FOREIGN KEY (year, weekday) REFERENCES WeekdayFactor(year, weekday),
    FOREIGN KEY (year, route_id) REFERENCES RoutePrice(year, route_id)
);

CREATE TABLE Flight (
    flight_id INT AUTO_INCREMENT,
    week INT NOT NULL,
    weekly_flight_id INT NOT NULL,
    PRIMARY KEY (flight_id),
    UNIQUE (weekly_flight_id, week),
    FOREIGN KEY (weekly_flight_id) REFERENCES WeeklyFlight(weekly_flight_id),
    CHECK (week BETWEEN 1 AND 52)
);

CREATE TABLE Reservation (
    reservation_number INT,
    flight_id INT NOT NULL,
    contact_passport_number INT,
    email VARCHAR(30),
    phone BIGINT,
    PRIMARY KEY (reservation_number),
    FOREIGN KEY (flight_id) REFERENCES Flight(flight_id),
    FOREIGN KEY (contact_passport_number) REFERENCES Passenger(passport_number)
);

CREATE TABLE Reservation_Passenger (
    reservation_number INT,
    passport_number INT,
    ticket_number INT,
    PRIMARY KEY (reservation_number, passport_number),
    UNIQUE (ticket_number),
    FOREIGN KEY (reservation_number) REFERENCES Reservation(reservation_number),
    FOREIGN KEY (passport_number) REFERENCES Passenger(passport_number)
);

CREATE TABLE Payment (
    payment_id INT AUTO_INCREMENT,
    reservation_number INT NOT NULL,
    cardholder_name VARCHAR(30) NOT NULL,
    credit_card_number BIGINT NOT NULL,
    paid_amount DOUBLE NOT NULL,
    PRIMARY KEY (payment_id),
    UNIQUE (reservation_number),
    FOREIGN KEY (reservation_number) REFERENCES Reservation(reservation_number)
);

-- ------------------------------------------------------------
-- Q2.Procedures for populating the database
-- ------------------------------------------------------------

DELIMITER //

CREATE PROCEDURE addYear(
    IN input_year INT,
    IN input_factor DOUBLE
)
BEGIN
    INSERT INTO Year(year, profit_factor)
    VALUES (input_year, input_factor);
END //

CREATE PROCEDURE addDay(
    IN input_year INT,
    IN input_weekday VARCHAR(10),
    IN input_factor DOUBLE
)
BEGIN
    INSERT INTO WeekdayFactor(year, weekday, weekday_factor)
    VALUES (input_year, input_weekday, input_factor);
END //

CREATE PROCEDURE addDestination(
    IN input_airport_code VARCHAR(3),
    IN input_name VARCHAR(30),
    IN input_country VARCHAR(30)
)
BEGIN
    INSERT INTO Airport(airport_code, name, country)
    VALUES (input_airport_code, input_name, input_country);
END //

CREATE PROCEDURE addRoute(
    IN input_departure_airport_code VARCHAR(3),
    IN input_arrival_airport_code VARCHAR(3),
    IN input_year INT,
    IN input_routeprice DOUBLE
)
BEGIN
    DECLARE existing_route_id INT DEFAULT NULL;

    SELECT route_id
    INTO existing_route_id
    FROM Route
    WHERE departure_airport_code = input_departure_airport_code
      AND arrival_airport_code = input_arrival_airport_code;

    IF existing_route_id IS NULL THEN
        INSERT INTO Route(departure_airport_code, arrival_airport_code)
        VALUES (input_departure_airport_code, input_arrival_airport_code);

        SET existing_route_id = LAST_INSERT_ID();
    END IF;

    INSERT INTO RoutePrice(year, route_id, route_price)
    VALUES (input_year, existing_route_id, input_routeprice);
END //

CREATE PROCEDURE addFlight(
    IN input_departure_airport_code VARCHAR(3),
    IN input_arrival_airport_code VARCHAR(3),
    IN input_year INT,
    IN input_weekday VARCHAR(10),
    IN input_departure_time TIME
)
BEGIN
    DECLARE target_route_id INT;
    DECLARE new_weekly_flight_id INT;
    DECLARE week_counter INT DEFAULT 1;

    SELECT route_id
    INTO target_route_id
    FROM Route
    WHERE departure_airport_code = input_departure_airport_code
      AND arrival_airport_code = input_arrival_airport_code;

    INSERT INTO WeeklyFlight(departure_time, route_id, weekday, year)
    VALUES (input_departure_time, target_route_id, input_weekday, input_year);

    SET new_weekly_flight_id = LAST_INSERT_ID();

    WHILE week_counter <= 52 DO
        INSERT INTO Flight(week, weekly_flight_id)
        VALUES (week_counter, new_weekly_flight_id);

        SET week_counter = week_counter + 1;
    END WHILE;
END //

DELIMITER ;

-- ------------------------------------------------------------
-- Q4.Helper functions
-- ------------------------------------------------------------
DELIMITER //

CREATE FUNCTION calculateFreeSeats(
    input_flight_id INT
)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE booked_passengers INT DEFAULT 0;

    SELECT COUNT(*)
    INTO booked_passengers
    FROM Reservation AS r
    JOIN Payment AS p
      ON p.reservation_number = r.reservation_number
    JOIN Reservation_Passenger AS rp
      ON rp.reservation_number = r.reservation_number
    WHERE r.flight_id = input_flight_id;

    RETURN 40 - booked_passengers;
END //

CREATE FUNCTION calculatePrice(
    input_flight_id INT
)
RETURNS DOUBLE
READS SQL DATA
BEGIN
    DECLARE booked_passengers INT DEFAULT 0;
    DECLARE next_price DOUBLE DEFAULT 0;

    SET booked_passengers = 40 - calculateFreeSeats(input_flight_id);

    SELECT
        rp.route_price
        * wfct.weekday_factor
        * ((booked_passengers + 1) / 40)
        * y.profit_factor
    INTO next_price
    FROM Flight AS f
    JOIN WeeklyFlight AS wf
      ON wf.weekly_flight_id = f.weekly_flight_id
    JOIN RoutePrice AS rp
      ON rp.route_id = wf.route_id
     AND rp.year = wf.year
    JOIN WeekdayFactor AS wfct
      ON wfct.year = wf.year
     AND wfct.weekday = wf.weekday
    JOIN Year AS y
      ON y.year = wf.year
    WHERE f.flight_id = input_flight_id;

    RETURN ROUND(next_price, 3);
END //

DELIMITER ;

-- ------------------------------------------------------------
-- Q5.Triggers
-- ------------------------------------------------------------

DELIMITER //

CREATE TRIGGER generateTicketNumbers
AFTER INSERT ON Payment
FOR EACH ROW
BEGIN
    DECLARE done INT DEFAULT FALSE;
    DECLARE current_passport_number INT;
    DECLARE new_ticket_number INT;

    DECLARE passenger_cursor CURSOR FOR
        SELECT passport_number
        FROM Reservation_Passenger
        WHERE reservation_number = NEW.reservation_number;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;

    OPEN passenger_cursor;

    passenger_loop: LOOP
        FETCH passenger_cursor INTO current_passport_number;

        IF done THEN
            LEAVE passenger_loop;
        END IF;

        SET new_ticket_number = FLOOR(10000000 + RAND() * 90000000);

        WHILE EXISTS (
            SELECT 1
            FROM Reservation_Passenger
            WHERE ticket_number = new_ticket_number
        ) DO
            SET new_ticket_number = FLOOR(10000000 + RAND() * 90000000);
        END WHILE;

        UPDATE Reservation_Passenger
        SET ticket_number = new_ticket_number
        WHERE reservation_number = NEW.reservation_number
          AND passport_number = current_passport_number;
    END LOOP;

    CLOSE passenger_cursor;
END //

DELIMITER ;

-- ------------------------------------------------------------
-- Q6.Stored procedures
-- ------------------------------------------------------------

DELIMITER //

CREATE PROCEDURE addReservation(
    IN input_departure_airport_code VARCHAR(3),
    IN input_arrival_airport_code VARCHAR(3),
    IN input_year INT,
    IN input_week INT,
    IN input_day VARCHAR(10),
    IN input_time TIME,
    IN input_number_of_passengers INT,
    OUT output_reservation_nr INT
)
BEGIN
    DECLARE target_flight_id INT DEFAULT NULL;
    DECLARE available_seats INT DEFAULT 0;
    DECLARE new_reservation_number INT DEFAULT NULL;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET target_flight_id = NULL;

    SET output_reservation_nr = NULL;

    SELECT f.flight_id
    INTO target_flight_id
    FROM Flight AS f
    JOIN WeeklyFlight AS wf
      ON wf.weekly_flight_id = f.weekly_flight_id
    JOIN Route AS r
      ON r.route_id = wf.route_id
    WHERE r.departure_airport_code = input_departure_airport_code
      AND r.arrival_airport_code = input_arrival_airport_code
      AND wf.year = input_year
      AND wf.weekday = input_day
      AND wf.departure_time = input_time
      AND f.week = input_week;

    IF target_flight_id IS NULL THEN
        SELECT 'There exist no flight for the given route, date and time' AS 'Message';
    ELSE
        SET available_seats = calculateFreeSeats(target_flight_id);

        IF input_number_of_passengers > available_seats THEN
            SELECT 'There are not enough seats available on the chosen flight' AS 'Message';
        ELSE
            SET new_reservation_number = FLOOR(10000000 + RAND() * 90000000);

            WHILE EXISTS (
                SELECT 1
                FROM Reservation
                WHERE reservation_number = new_reservation_number
            ) DO
                SET new_reservation_number = FLOOR(10000000 + RAND() * 90000000);
            END WHILE;

            INSERT INTO Reservation(
                reservation_number,
                flight_id,
                contact_passport_number,
                email,
                phone
            )
            VALUES (
                new_reservation_number,
                target_flight_id,
                NULL,
                NULL,
                NULL
            );

            SET output_reservation_nr = new_reservation_number;
        END IF;
    END IF;
END //

CREATE PROCEDURE addPassenger(
    IN input_reservation_nr INT,
    IN input_passport_number INT,
    IN input_name VARCHAR(30)
)
BEGIN
    DECLARE reservation_count INT DEFAULT 0;
    DECLARE payment_count INT DEFAULT 0;

    SELECT COUNT(*)
    INTO reservation_count
    FROM Reservation
    WHERE reservation_number = input_reservation_nr;

    IF reservation_count = 0 THEN
        SELECT 'The given reservation number does not exist' AS 'Message';
    ELSE
        SELECT COUNT(*)
        INTO payment_count
        FROM Payment
        WHERE reservation_number = input_reservation_nr;

        IF payment_count > 0 THEN
            SELECT 'The booking has already been payed and no futher passengers can be added' AS 'Message';
        ELSE
            INSERT IGNORE INTO Passenger(passport_number, name)
            VALUES (input_passport_number, input_name);

            INSERT INTO Reservation_Passenger(
                reservation_number,
                passport_number,
                ticket_number
            )
            VALUES (
                input_reservation_nr,
                input_passport_number,
                NULL
            );
        END IF;
    END IF;
END //

CREATE PROCEDURE addContact(
    IN input_reservation_nr INT,
    IN input_passport_number INT,
    IN input_email VARCHAR(30),
    IN input_phone BIGINT
)
BEGIN
    DECLARE reservation_count INT DEFAULT 0;
    DECLARE passenger_in_reservation_count INT DEFAULT 0;

    SELECT COUNT(*)
    INTO reservation_count
    FROM Reservation
    WHERE reservation_number = input_reservation_nr;

    IF reservation_count = 0 THEN
        SELECT 'The given reservation number does not exist' AS 'Message';
    ELSE
        SELECT COUNT(*)
        INTO passenger_in_reservation_count
        FROM Reservation_Passenger
        WHERE reservation_number = input_reservation_nr
          AND passport_number = input_passport_number;

        IF passenger_in_reservation_count = 0 THEN
            SELECT 'The person is not a passenger of the reservation' AS 'Message';
        ELSE
            UPDATE Reservation
            SET contact_passport_number = input_passport_number,
                email = input_email,
                phone = input_phone
            WHERE reservation_number = input_reservation_nr;
        END IF;
    END IF;
END //

CREATE PROCEDURE addPayment(
    IN input_reservation_nr INT,
    IN input_cardholder_name VARCHAR(30),
    IN input_credit_card_number BIGINT
)
BEGIN
    DECLARE target_flight_id INT DEFAULT NULL;
    DECLARE contact_number INT DEFAULT NULL;
    DECLARE passenger_count INT DEFAULT 0;
    DECLARE available_seats INT DEFAULT 0;
    DECLARE single_seat_price DOUBLE DEFAULT 0;
    DECLARE total_paid_amount DOUBLE DEFAULT 0;
    DECLARE reservation_exists INT DEFAULT 1;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET reservation_exists = 0;

    START TRANSACTION;

    SELECT flight_id, contact_passport_number
    INTO target_flight_id, contact_number
    FROM Reservation
    WHERE reservation_number = input_reservation_nr
    FOR UPDATE;

    IF reservation_exists = 0 THEN
        ROLLBACK;
        SELECT 'The given reservation number does not exist' AS 'Message';
    ELSEIF contact_number IS NULL THEN
        ROLLBACK;
        SELECT 'The reservation has no contact yet' AS 'Message';
    ELSE
        /*
          Lock the concrete flight row. This serializes payments
          for the same flight and helps avoid concurrent overbooking.
        */
        SELECT flight_id
        INTO target_flight_id
        FROM Flight
        WHERE flight_id = target_flight_id
        FOR UPDATE;

        SELECT COUNT(*)
        INTO passenger_count
        FROM Reservation_Passenger
        WHERE reservation_number = input_reservation_nr;

        SET available_seats = calculateFreeSeats(target_flight_id);

        IF passenger_count > available_seats THEN
            DELETE FROM Reservation_Passenger
            WHERE reservation_number = input_reservation_nr;

            DELETE FROM Reservation
            WHERE reservation_number = input_reservation_nr;

            COMMIT;

            SELECT 'There are not enough seats available on the flight anymore, deleting reservation' AS 'Message';
        ELSE
            SET single_seat_price = calculatePrice(target_flight_id);
            SET total_paid_amount = single_seat_price * passenger_count;

            INSERT INTO Payment(
                reservation_number,
                cardholder_name,
                credit_card_number,
                paid_amount
            )
            VALUES (
                input_reservation_nr,
                input_cardholder_name,
                input_credit_card_number,
                total_paid_amount
            );

            COMMIT;
        END IF;
    END IF;
END //

DELIMITER ;

-- ------------------------------------------------------------
-- Q7.Views
-- ------------------------------------------------------------

CREATE VIEW allFlights AS
SELECT
    departure_airport.name AS departure_city_name,
    arrival_airport.name AS destination_city_name,
    wf.departure_time AS departure_time,
    wf.weekday AS departure_day,
    f.week AS departure_week,
    wf.year AS departure_year,
    calculateFreeSeats(f.flight_id) AS nr_of_free_seats,
    calculatePrice(f.flight_id) AS current_price_per_seat
FROM Flight AS f
JOIN WeeklyFlight AS wf
  ON wf.weekly_flight_id = f.weekly_flight_id
JOIN Route AS r
  ON r.route_id = wf.route_id
JOIN Airport AS departure_airport
  ON departure_airport.airport_code = r.departure_airport_code
JOIN Airport AS arrival_airport
  ON arrival_airport.airport_code = r.arrival_airport_code;

-- ============================================================
-- Question 8: Theoretical questions
-- ============================================================

-- ------------------------------------------------------------
-- Question 8a:
-- How can the credit card information in the database be
-- protected from hackers?
-- ------------------------------------------------------------
--
-- Credit card information should not be stored in plain text.
-- In a real system, the database should store as little credit
-- card information as possible. For example, if the full card
-- number is not needed after the payment has been processed, only
-- the last four digits should be stored.
--
-- If the full credit card number must be stored, it should be
-- encrypted using a secure encryption method. The encryption key
-- should not be stored together with the database data. Access to
-- the Payment table should also be restricted so that only trusted
-- users or stored procedures can read or modify payment information.
--
-- Communication between the frontend and the database/backend
-- should use encrypted connections, such as HTTPS or SSL/TLS, to
-- prevent attackers from intercepting credit card information during
-- transmission.
--
-- In addition, logs should never contain full credit card numbers,
-- and database permissions should follow the principle of least
-- privilege. This means that each user or application should only
-- have access to the operations and data that it actually needs.


-- ------------------------------------------------------------
-- Question 8b:
-- Give three advantages of using stored procedures in the database
-- instead of writing the same functions in the frontend.
-- ------------------------------------------------------------
--
-- Advantage 1: Centralized business logic
-- Stored procedures keep important business logic inside the
-- database. For example, the rules for adding reservations, adding
-- passengers, adding contacts, and making payments are implemented
-- in one place. This reduces duplication and makes the system easier
-- to maintain.
--
-- Advantage 2: Better security and controlled access
-- The frontend does not need to directly modify the database tables.
-- Instead, it can call predefined procedures. This makes it easier
-- to restrict permissions and prevents clients from bypassing
-- important checks, such as whether a contact passenger belongs to
-- the reservation or whether enough seats are available.
--
-- Advantage 3: Reduced communication cost
-- Stored procedures are executed on the database server. A complex
-- operation that requires several SQL statements can be performed
-- with one procedure call from the frontend. This reduces the amount
-- of communication between the frontend and the database server.
--
-- Additional advantage:
-- Stored procedures can enforce complex constraints that are not
-- convenient to express using only primary keys and foreign keys.


-- ============================================================
-- Question 9: Transaction isolation
-- ============================================================

-- ------------------------------------------------------------
-- Question 9a:
-- In session A, add a new reservation.
-- ------------------------------------------------------------
--
-- To test transaction isolation, two independent SQL sessions were
-- opened. We call them session A and session B.
--
-- In both sessions, a transaction was started:
--
-- START TRANSACTION;
--
-- In session A, a new reservation was added by calling
-- addReservation. This inserted a new tuple into the Reservation
-- table, but the transaction in session A was not committed yet.
--
-- The purpose of this step was to create an uncommitted change in
-- session A and then observe how session B sees or interacts with
-- that change.


-- ------------------------------------------------------------
-- Question 9b:
-- Is this reservation visible in session B? Why? Why not?
-- ------------------------------------------------------------
--
-- The reservation inserted in session A was not visible in session B
-- before session A committed the transaction.
--
-- This happens because MariaDB/InnoDB uses transaction isolation.
-- By default, MariaDB commonly uses the REPEATABLE READ isolation
-- level. Under this isolation level, each transaction works with a
-- consistent view of the database and does not see uncommitted
-- changes made by other transactions.
--
-- If session B could see the uncommitted reservation from session A,
-- that would be a dirty read. Dirty reads are unsafe because session
-- A might later execute ROLLBACK, in which case the reservation would
-- disappear even though session B had already seen it.
--
-- Therefore, the reservation becomes visible to session B only after
-- session A commits.


-- ------------------------------------------------------------
-- Question 9c:
-- What happens if you try to modify the reservation from A in B?
-- Explain what happens and how this relates to isolation.
-- ------------------------------------------------------------
--
-- If session B tries to modify the same reservation while session A
-- has not committed yet, session B cannot freely update that tuple.
-- The tuple inserted or updated by session A is protected by locks
-- until session A commits or rolls back.
--
-- In practice, session B may have to wait for session A to finish.
-- If session A commits, the tuple becomes visible and session B can
-- continue according to the new committed state. If session A rolls
-- back, the tuple is removed and session B cannot update it because
-- it no longer exists.
--
-- This behavior is related to the isolation property of ACID.
-- Isolation ensures that concurrent transactions do not interfere
-- with each other in a way that exposes temporary or inconsistent
-- states. The lock prevents two transactions from modifying the same
-- data item at the same time in an unsafe order.


-- ============================================================
-- Question 10: Concurrent transactions and overbooking
-- ============================================================

-- ------------------------------------------------------------
-- Question 10a:
-- Did overbooking occur when the scripts were executed?
-- If so, why? If not, why not?
-- ------------------------------------------------------------
--
-- Overbooking did not occur in our final implementation.
--
-- The Question10MakeBooking.sql script was executed in two
-- independent SQL sessions at the same time. Each session tried to
-- make a booking for 21 passengers on the same flight. Since the
-- airplane has 40 seats, both bookings cannot be accepted.
--
-- One session successfully completed the payment. The other session
-- was rejected with the message:
--
-- 'There are not enough seats available on the flight anymore, deleting reservation'
--
-- The final number of free seats was 19 in both sessions:
--
--     40 - 21 = 19
--
-- If overbooking had occurred, both 21-passenger bookings would have
-- been accepted, resulting in 42 booked passengers:
--
--     40 - 42 = -2
--
-- Since the final number of free seats was 19 instead of -2, only one
-- booking was accepted and no overbooking occurred.
--
-- This matches the intended behavior of the Q10 test script, which
-- says that at most one of the two parallel bookings should be
-- possible. The script also checks whether the final number of free
-- seats is 19 or -2. :contentReference[oaicite:2]{index=2}


-- ------------------------------------------------------------
-- Question 10b:
-- Can an overbooking theoretically occur? If an overbooking is
-- possible, in what order must the lines of code be executed?
-- ------------------------------------------------------------
--
-- Without proper transaction control and locking, overbooking can
-- theoretically occur.
--
-- The dangerous case is a race condition in addPayment. The problem
-- would occur if two sessions both check the number of free seats
-- before either session inserts its payment.
--
-- A possible unsafe order would be:
--
-- 1. Session A starts addPayment.
-- 2. Session A calculates free seats and sees 40 available seats.
-- 3. Session B starts addPayment before Session A inserts Payment.
-- 4. Session B also calculates free seats and sees 40 available seats.
-- 5. Session A inserts a payment for 21 passengers and commits.
-- 6. Session B inserts a payment for 21 passengers and commits.
--
-- The final result would be 42 paid passengers on a flight with only
-- 40 seats, so calculateFreeSeats would return -2.
--
-- This happens because the seat check and the payment insert are not
-- protected as one critical section. Both sessions read the same old
-- state and both decide that payment is allowed.


-- ------------------------------------------------------------
-- Question 10c:
-- Try to make the theoretical case occur using SELECT sleep(5).
-- If it is not possible, motivate why.
-- ------------------------------------------------------------
--
-- The test script uses SELECT SLEEP(5) to make both sessions overlap
-- in time before the payment step. This increases the chance that
-- both sessions try to pay for their reservations at nearly the same
-- time.
--
-- In an implementation without proper locking inside addPayment, this
-- sleep could make the theoretical overbooking case occur, because
-- both sessions might calculate the same number of free seats before
-- either payment is committed.
--
-- In our final implementation, the overbooking case did not occur.
-- The reason is that addPayment uses SELECT ... FOR UPDATE to lock
-- the relevant reservation row and the corresponding flight row
-- during the payment process.
--
-- Therefore, even if both sessions wake up after SLEEP(5) at nearly
-- the same time, only one session can hold the lock for the flight
-- row first. The other session has to wait. When the first session
-- commits, the second session continues and recalculates the number
-- of free seats. At that point, only 19 seats remain, so the second
-- payment is rejected.
--
-- This is why the sleep test confirms that the locking solution works
-- instead of causing overbooking.


-- ------------------------------------------------------------
-- Question 10d:
-- Modify the implementation so that overbookings are no longer
-- possible using transaction and locking commands. Motivate why the
-- solution solves the issue and show that it does not deadlock.
-- ------------------------------------------------------------
--
-- The solution is implemented in addPayment.
--
-- The payment operation is wrapped in a transaction:
--
-- START TRANSACTION;
-- ...
-- COMMIT;
--
-- Inside the transaction, the procedure first locks the reservation
-- row:
--
-- SELECT flight_id, contact_passport_number
-- INTO reservation_flight_id, contact_number
-- FROM Reservation
-- WHERE reservation_number = input_reservation_nr
-- FOR UPDATE;
--
-- Then it locks the corresponding flight row:
--
-- SELECT f.flight_id
-- INTO locked_flight_id
-- FROM Flight AS f
-- WHERE f.flight_id = reservation_flight_id
-- FOR UPDATE;
--
-- After these locks have been acquired, addPayment counts the number
-- of passengers in the reservation and recalculates the number of
-- free seats. If there are enough seats, the payment is inserted. If
-- there are not enough seats, the reservation and its passengers are
-- deleted and the error message is returned.
--
-- This solves the issue because concurrent payments for the same
-- flight are serialized. Two sessions cannot simultaneously check
-- and update the payment state for the same flight. The second
-- transaction must wait for the first transaction to commit or roll
-- back, and then it checks the updated number of free seats.
--
-- The solution also avoids deadlock because all concurrent payments
-- lock resources in the same order:
--
-- 1. The reservation row.
-- 2. The flight row.
--
-- The flight row is the common resource for competing bookings on
-- the same flight. Since the lock is held only during the payment
-- check and payment insertion, the common resource is locked for a
-- short period of time.
--
-- The Q10 execution result confirmed the solution:
--
-- Session 1:
-- The payment was rejected with:
-- 'There are not enough seats available on the flight anymore, deleting reservation'
-- Final nr_of_free_seats = 19
--
-- Session 2:
-- The payment was accepted successfully.
-- Final nr_of_free_seats = 19
--
-- Therefore, the final implementation is safe against this concurrent
-- overbooking scenario.

-- ------------------------------------------------------------
-- Secondary index suggestion
-- ------------------------------------------------------------
--
-- A useful secondary index would be:
--
-- CREATE INDEX idx_reservation_passenger_reservation
-- ON Reservation_Passenger(reservation_number);
--
-- This index would be useful because several operations frequently
-- search for all passengers belonging to a specific reservation.
-- For example:
--
--    addContact checks whether a given passenger belongs to a
--    reservation.
--
--    addPayment counts the number of passengers in a reservation.
--
--    The ticket-number trigger finds all passengers of a reservation
--    after payment.
--
-- Since these queries often use reservation_number in the WHERE
-- condition, an index on Reservation_Passenger(reservation_number)
-- can reduce the cost of searching this table, especially when the
-- database contains many reservations and passengers.
--
-- This index does not have to be implemented for the assignment
-- unless required, but it is a reasonable optimization choice.