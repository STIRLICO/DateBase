--Задание 1

SELECT ID, FullName, Passport, PhoneNumber
FROM Clients
WHERE Passport = N'9999 000001'
GO

--транзакция
BEGIN TRAN DemoRollback

INSERT INTO Clients (FullName, Passport, Adress, PhoneNumber)
VALUES (N'А А А', N'9999 000001', N'г. А, ул. А, д. 1', 123)

SELECT ID, FullName, Passport, PhoneNumber
FROM Clients
WHERE Passport = N'9999 000001'
GO
PRINT('Танзакция совершена')

--откат
ROLLBACK TRAN DemoRollback
PRINT('Танзакция откатилась')

SELECT ID, FullName, Passport, PhoneNumber
FROM Clients
WHERE Passport = N'9999 000001'
GO

--транзакция
BEGIN TRAN DemoCommit;

INSERT INTO Clients (FullName, Passport, Adress, PhoneNumber)
VALUES (N'А А А', N'9999 000001', N'г. А, ул. А, д. 1', 123);

INSERT INTO Deals (AmountRepaidDebt, CommissionPercentage, DealDate, Payout, RepaymentDate, ClientID)
SELECT 0.00, 10.50, '2026-10-01', 50000.00, '2026-12-31', ID
FROM Clients
WHERE Passport = N'9999 000001';

SELECT ID, FullName, Passport
FROM Clients
WHERE Passport = N'9999 000001';

SELECT d.ID AS DealID, d.Payout, c.Passport
FROM Deals d
JOIN Clients c ON c.ID = d.ClientID
WHERE c.Passport = N'9999 000001';

--фиксация
SELECT ID, FullName, Passport, PhoneNumber
FROM Clients
WHERE Passport = N'9999 000001';

SELECT d.ID AS DealID, d.Payout
FROM Deals d JOIN Clients c ON c.ID = d.ClientID
WHERE c.Passport = N'9999 000001';
GO



--DELETE FROM Clients
--WHERE Passport IN (N'9999 000001', N'9999 000002');
--GO

--WHILE @@TRANCOUNT > 0 ROLLBACK TRAN;
--GO


