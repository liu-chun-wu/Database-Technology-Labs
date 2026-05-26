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

-- ------------------------------------------------------------
-- Question 8a:
-- How can the credit card information in the database be
-- protected from hackers?
-- ------------------------------------------------------------
--
-- Credit card information should not be stored in plain text.
-- In a real system, the database should store as little credit
-- card information as possible, for example only the last four
-- digits of the card number when full information is not needed.
--
-- If the full credit card number must be stored, it should be
-- encrypted using a secure encryption method, and the encryption
-- key should be stored separately from the database. Access to
-- the Payment table should also be restricted so that only trusted
-- database users or stored procedures can read or modify payment
-- information.
--
-- Communication between the frontend and backend should use secure
-- encrypted connections, such as HTTPS or SSL/TLS, so that card
-- information cannot be intercepted during transmission.
--
-- In addition, logs should not contain full credit card numbers,
-- and database permissions should follow the principle of least
-- privilege. This means that users and applications should only
-- have access to the data and operations that they actually need.


-- ------------------------------------------------------------
-- Question 8b:
-- Give three advantages of using stored procedures in the database
-- instead of writing the same functions in the frontend.
-- ------------------------------------------------------------
--
-- 1. Centralized business logic:
--    Stored procedures keep the booking logic inside the database.
--    This makes the system easier to maintain because all clients
--    use the same implementation for actions such as adding
--    reservations, adding passengers, and making payments.
--
-- 2. Better security:
--    The frontend does not need to directly modify the tables.
--    Instead, it can call predefined procedures. This reduces the
--    risk of incorrect table updates and makes it easier to restrict
--    database permissions.
--
-- 3. Reduced communication cost:
--    Stored procedures execute on the database server. Complex
--    operations that require several SQL statements can be performed
--    with a single procedure call from the frontend, reducing the
--    amount of data sent between the frontend and the database server.
--
-- Additional advantage:
--    Stored procedures can enforce complex constraints that are
--    difficult to express using only primary keys and foreign keys,
--    such as checking whether a contact passenger is already part
--    of a reservation.


-- ------------------------------------------------------------
-- Question 9:
-- Transaction observation
-- ------------------------------------------------------------
--
-- In MariaDB, each SQL statement is normally committed automatically
-- unless an explicit transaction is started with START TRANSACTION.
-- When two SQL sessions are used at the same time, each session has
-- its own transaction context.
--
-- If one transaction inserts or updates rows but has not committed
-- yet, another transaction may not immediately see the same database
-- state, depending on the isolation level. MariaDB commonly uses
-- REPEATABLE READ as the default isolation level. This means that
-- a transaction may continue to see the same snapshot of data during
-- its execution.
--
-- Write operations can also create locks. For example, SELECT ...
-- FOR UPDATE locks the selected rows until the transaction commits
-- or rolls back. Other transactions that try to update or lock the
-- same rows must wait. This behavior is important for preventing
-- inconsistent updates when several users access the database at
-- the same time.


-- ------------------------------------------------------------
-- Question 10:
-- Concurrency and overbooking
-- ------------------------------------------------------------
--
-- The purpose of Question 10 is to test whether two users can
-- concurrently pay for reservations on the same flight and cause
-- an overbooking.
--
-- The test was executed in two independent SQL sessions. Both
-- sessions attempted to make a booking for 21 passengers on the
-- same flight. Since the airplane has only 40 seats, both bookings
-- cannot be accepted at the same time.
--
-- Expected behavior:
--    One payment should succeed.
--    The other payment should be rejected.
--    The final number of free seats should be 19.
--
-- Observed behavior:
--    One session successfully completed the payment.
--    The other session received the message:
--
--    'There are not enough seats available on the flight anymore, deleting reservation'
--
--    The final number of free seats was 19.
--
-- This means that no overbooking occurred. If both 21-passenger
-- bookings had been accepted, the number of free seats would have
-- become -2, which would indicate overbooking.
--
-- The addPayment procedure prevents this problem by using a
-- transaction and SELECT ... FOR UPDATE. The procedure first locks
-- the reservation row and then locks the corresponding flight row.
-- This makes concurrent payments for the same flight execute in a
-- serialized way.
--
-- As a result, the second transaction must wait until the first
-- transaction commits. After that, it recalculates the number of
-- free seats. Since only 19 seats remain after the first successful
-- 21-passenger booking, the second booking is rejected and its
-- reservation is deleted.
--
-- Therefore, the payment step is protected against concurrent
-- overbooking.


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