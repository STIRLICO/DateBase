USE [MSSQL_LABS]
GO

CREATE ROLE Role_Manager
GO

CREATE ROLE Role_Employee
GO

GRANT SELECT, INSERT, UPDATE, DELETE ON Clients TO Role_Manager WITH GRANT OPTION
GRANT SELECT, INSERT, UPDATE, DELETE ON Deals TO Role_Manager WITH GRANT OPTION
GRANT SELECT, INSERT, UPDATE, DELETE ON Payments TO Role_Manager WITH GRANT OPTION
GRANT SELECT, INSERT, UPDATE, DELETE ON Sales TO Role_Manager WITH GRANT OPTION
GRANT SELECT, INSERT, UPDATE, DELETE ON Items TO Role_Manager WITH GRANT OPTION
GRANT SELECT, INSERT, UPDATE, DELETE ON Materials TO Role_Manager WITH GRANT OPTION
GRANT SELECT, INSERT, UPDATE, DELETE ON MaterialLists TO Role_Manager WITH GRANT OPTION
GRANT EXECUTE ON SCHEMA::dbo TO Role_Manager WITH GRANT OPTION
GRANT UNMASK TO Role_Manager
GO

GRANT SELECT ON Sales TO Role_Employee
GRANT SELECT ON Payments TO Role_Employee
GRANT SELECT ON Items TO Role_Employee
GRANT SELECT ON Materials TO Role_Employee
GRANT SELECT ON MaterialLists TO Role_Employee
GRANT INSERT, UPDATE, DELETE ON Items TO Role_Employee
GRANT EXECUTE ON usp_TopClientItems TO Role_Employee
GO

--маск представление
CREATE OR ALTER VIEW v_Clients_Masked
AS
SELECT
    ID,
    FullName,
    CASE
        WHEN IS_MEMBER('Role_Manager') = 1 THEN Passport
        ELSE CONCAT(LEFT(Passport, 2), 'xxxx')  
    END AS Passport,
    Adress,
    CASE
        WHEN IS_MEMBER('Role_Manager') = 1 THEN PhoneNumber
        ELSE 0 
    END AS PhoneNumber,
    Comment
FROM dbo.Clients
GO

--маск функц
ALTER TABLE Clients
ALTER COLUMN Passport NVARCHAR(100) MASKED WITH (FUNCTION = 'partial(2,"xxxx",0)')
GO

ALTER TABLE Clients
ALTER COLUMN PhoneNumber BIGINT MASKED WITH (FUNCTION = 'default()')
GO

GRANT SELECT ON v_Clients_Masked TO Role_Employee
GO

CREATE LOGIN User_STIRLICO  WITH PASSWORD = '1234567'
CREATE LOGIN User1_STIRLICO WITH PASSWORD = '1234567'

CREATE USER User_STIRLICO  FOR LOGIN User_STIRLICO
CREATE USER User1_STIRLICO FOR LOGIN User1_STIRLICO
GO

ALTER ROLE Role_Manager  ADD MEMBER User_STIRLICO
GO

ALTER ROLE Role_Employee ADD MEMBER User1_STIRLICO
GO


--User_STIRLICO
EXECUTE AS USER = 'User_STIRLICO'
SELECT ID, FullName, Passport, PhoneNumber FROM Clients WHERE ID = 1
SELECT ID, FullName, Passport, PhoneNumber FROM Clients
UPDATE Clients SET Comment = N'1' WHERE ID = 1

EXEC usp_TopClientItems
REVERT
REVERT

--User1_STIRLICO
EXECUTE AS USER = 'User1_STIRLICO'
SELECT * FROM Items
UPDATE Items SET ItemPrice = ItemPrice WHERE ID = 1
--SELECT * FROM Clients --нет доступа
SELECT * FROM dbo.v_Clients_Masked

REVERT
REVERT