CREATE DATABASE CarRentalManagement;
USE CarRentalManagement;

CREATE TABLE Vehicles(
	vehicle_id varchar(5) primary key,
	vehicle_name varchar(50),
	vehicle_type varchar(50),
	daily_rate decimal(18,2),
	status enum('Available','Rented','Maintenance') default 'Available'
);

CREATE TABLE Clients(
	client_id varchar(5) primary key,
	full_name varchar(50),
	citizen_id varchar(12) unique,
	phone_number varchar(10),
	register_date date
);

CREATE TABLE Rentals(
	rental_id varchar(5) primary key,
	client_id varchar(5),
	vehicle_id varchar(5),
	start_date date,
	expected_return_date date,
	total_amount decimal(18,2) check(total_amount > 0),
	status enum('Active','Completed','Cancelled') default 'Active',
    foreign key (client_id) references Clients(client_id),
    foreign key (vehicle_id) references Vehicles(vehicle_id)
);

CREATE TABLE Payments(
	payment_id varchar(5) primary key,
	rental_id varchar(5),
	payment_date date,
	amount decimal(18,2) check(amount > 0),
	method enum('Cash','Card','Transfer'),
    foreign key (rental_id) references Rentals(rental_id)
);

CREATE TABLE Maintenance_Logs(
	log_id int primary key,
	vehicle_id varchar(5),
	description varchar(255),
	maintenance_date date,
	cost decimal(18,2) check(cost >= 0) default 0,
    foreign key (vehicle_id) references Vehicles(vehicle_id)
);

INSERT INTO Vehicles (vehicle_id,vehicle_name,vehicle_type,daily_rate,status)
VALUE
('V001','Toyota Vios','Sedan',700000,'Available'),
('V002','Hyundai Tucson','SUV',1200000,'Rented'),
('V003','Ford Transit','Van',1800000,'Available'),
('V004','Mazda CX5','SUV',1300000,'Maintenance'),
('V005','Kia Morning','Hatchback',500000,'Available');

INSERT INTO Clients (client_id,full_name,citizen_id,phone_number,register_date)
VALUE
('C001','Nguyen Van An','001199900001','0901112223','2024-01-15'),
('C002','Tran Thi Bich','001198800002','0988877766','2024-06-20'),
('C003','Le Hoang Nam','001200000003','0903334445','2025-03-10'),
('C004','Nguyen Minh Duc','001199500004','0355556667','2023-12-05'),
('C005','Pham Thu Ha','001200100005','0779998881','2026-01-01');

INSERT INTO Rentals (rental_id,client_id,vehicle_id,start_date,expected_return_date,total_amount,status)
VALUE
('R001','C001','V002','2025-01-10','2025-01-15',6000000,'Active'),
('R002','C002','V001','2025-02-05','2025-02-08',2100000,'Completed'),
('R003','C003','V003','2025-03-12','2025-03-15',5400000,'Completed'),
('R004','C004','V005','2024-12-20','2024-12-22',1000000,'Completed'),
('R005','C005','V004','2026-01-05','2026-01-10',6500000,'Cancelled');

INSERT INTO Payments (payment_id,rental_id,payment_date,amount,method)
VALUE
('P001','R002','2025-02-08',2100000,'Cash'),
('P002','R003','2025-03-15',5400000,'Transfer'),
('P003','R004','2024-12-22',1000000,'Card'),
('P004','R001','2025-01-10',3000000,'Transfer'),
('P005','R005','2026-01-05',2000000,'Cash');

INSERT INTO Maintenance_Logs (log_id,vehicle_id,description,maintenance_date,cost)
VALUE
(1,'V004','Bao duong dong co','2025-12-01',1500000),
(2,'V001','Thay dau may','2023-11-15',300000),
(3,'V003','Kiem tra phanh','2024-05-20',700000),
(4,'V005','Ve sinh noi that','2023-10-10',200000),
(5,'V002','Sua dieu hoa','2025-01-05',900000);

UPDATE Vehicles
SET daily_rate = daily_rate * 1.1
WHERE vehicle_type = 'SUV';

DELETE FROM Maintenance_Logs
WHERE cost < 500000 AND maintenance_date < '2024-01-01';

SELECT rental_id,client_id,vehicle_id,start_date,expected_return_date,total_amount,status
FROM Rentals
WHERE start_date BETWEEN '2025-01-01' AND '2025-03-31';

SELECT full_name,phone_number
FROM Clients
WHERE full_name LIKE 'Nguyen%' AND year(register_date) < 2025;

SELECT  payment_id,rental_id,payment_date,amount,method
FROM Payments
ORDER BY amount desc
LIMIT 4 OFFSET 2;

SELECT v.vehicle_name,v.vehicle_type, r.start_date, r.total_amount
FROM Vehicles v
LEFT JOIN Rentals r
ON v.vehicle_id = r.vehicle_id;

SELECT c.full_name,sum(p.amount) as total_paid
FROM Payments p
INNER JOIN Rentals r
ON r.rental_id = p.rental_id
INNER JOIN Clients c
ON r.client_id = c.client_id
GROUP BY c.full_name
HAVING sum(p.amount) > 20000000;

SELECT v.vehicle_type,count(v.vehicle_id) AS total_rent
FROM Vehicles v
INNER JOIN Rentals r
ON r.vehicle_id = v.vehicle_id
GROUP BY v.vehicle_type
ORDER BY count(v.vehicle_id) DESC
LIMIT 1;

CREATE Index idx_rental_dates
ON Rentals (start_date,expected_return_date);

CREATE OR REPLACE VIEW vw_vehicle_status_summary AS
SELECT v.vehicle_name,v.vehicle_type,count(r.rental_id) AS total_rent, sum(r.total_amount) AS total_cost
FROM Vehicles v
LEFT JOIN Rentals r
ON v.vehicle_id = r.vehicle_id 
GROUP BY  v.vehicle_name,v.vehicle_type;

DELIMITER $$
CREATE trigger after_payment_insert
AFTER INSERT
ON Payments
FOR EACH ROW
begin
	UPDATE Rentals
    SET status = 'Completed'
    WHERE rental_id = new.rental_id;
    
    UPDATE Vehicles
    SET status = 'Available'
    WHERE vehicle_id = (SELECT vehicle_id
							FROM Rentals
								WHERE rental_id = new.rental_id);
end $$
DELIMITER ;

DELIMITER $$
CREATE trigger trg_prevent_delete_active_client
BEFORE DELETE
ON Clients
FOR EACH ROW
begin
	IF old.status = 'Active' then
    signal sqlstate '45000'
	set message_text = 'no';
	end if;
end $$
DELIMITER ;