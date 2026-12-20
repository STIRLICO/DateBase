--1. Выборка из одной таблицы.

--1.1 Выбрать из произвольной таблицы данные и отсортировать их по двум  произвольным имеющимся в таблице признакам (разные направления сортировки).
SELECT *
FROM Deals
ORDER BY DealDate DESC 
SELECT *
FROM Deals
ORDER BY AmountRepaidDebt ASC

--1.2 Выбрать из произвольной таблицы те записи, которые удовлетворяют условию отбора (where). Привести 2-3 запроса.
SELECT *
FROM Deals
WHERE Payout < 9000

SELECT *
FROM Deals
WHERE Payout > 10000

SELECT *
FROM Deals
WHERE Payout > 10000 and Payout <15000

--1.3 Привести примеры 2-3 запросов с использованием агрегатных функций (count, max, sum и др.) с группировкой и без группировки. 
SELECT MAX(Payout)
FROM Deals

SELECT MIN(Payout)
FROM Deals

SELECT ClientID, SUM(Payout) AS summary_payout
FROM Deals
GROUP BY ClientID

SELECT ClientID, MIN(Payout) AS min_payout
FROM Deals
GROUP BY ClientID

--1.4  Привести примеры подведения подытога с использованием GROUP BY [ALL] [ CUBE | ROLLUP](2-3 запроса). В ROLLUP и CUBE использовать не менее 2-х столбцов.

SELECT ItemType, ItemСondition, COUNT(*) AS CountItems, SUM(ItemPrice) AS SummaryPrice
FROM Items
GROUP BY ROLLUP(ItemType, ItemСondition)
ORDER BY ItemType, ItemСondition

SELECT ClientID, Day(DealDate) AS DealDay, COUNT(*) AS DealCount, SUM(Payout) AS SummaryPayout
FROM Deals
GROUP BY CUBE(ClientID, day(DealDate))
ORDER BY ClientID, DealDay

--1.5 Выбрать из таблиц информацию об объектах, в названиях которых нет заданной последовательности букв (LIKE).
SELECT *
FROM Clients
WHERE FullName NOT LIKE N'%Иван%'

SELECT *
FROM Items
WHERE ItemType NOT LIKE N'%Браслет%'

SELECT *
FROM Materials
WHERE MaterialName  NOT LIKE N'%Золото%'

--2.1 Вывести информацию подчиненной (дочерней) таблицы, заменяя коды(значения внешних ключей) соответствующими символьными значениями из родительских таблиц. Привести 2-3 запроса с использованием классического подхода соединения таблиц (where).
SELECT Deals.ID, Clients.FullName,
Deals.DealDate, Deals.Payout, Deals.RepaymentDate, Deals.AmountRepaidDebt, Deals.CommissionPercentage
FROM Deals, Clients
WHERE Deals.ClientID = Clients.ID

SELECT Clients.FullName, Deals.ID AS DealID, Items.ID AS ItemID, Items.ItemType
FROM Items, Clients, Deals
WHERE Deals.ID = Items.DealID and Clients.ID = Deals.ClientID

--2.2. Реализовать запросы пункта 2.1 через внутреннее соединение inner join. 
SELECT Deals.ID, Clients.FullName,
Deals.DealDate, Deals.Payout, Deals.RepaymentDate, Deals.AmountRepaidDebt, Deals.CommissionPercentage
FROM Deals
INNER JOIN Clients ON Deals.ClientID = Clients.ID

SELECT Clients.FullName, Deals.ID AS DealID, Items.ID AS ItemID, Items.ItemType
FROM Items
INNER JOIN Deals ON Deals.ID = Items.DealID
INNER JOIN Clients ON Clients.ID = Deals.ClientID

--2.3. Левое внешнее соединение left join. Привести 2-3 запроса.
SELECT Clients.ID, Clients.FullName, Deals.ID AS DealID, Deals.DealDate, Deals.Payout
FROM Clients
LEFT JOIN Deals ON Deals.ClientID = Clients.ID
ORDER BY Clients.ID

SELECT Deals.ID AS DealID,Deals.DealDate, Deals.Payout, Payments.ID AS PaymentID, Payments.PaymentDate, Payments.Total
FROM Deals
LEFT JOIN Payments ON Payments.DealID = Deals.ID
ORDER BY Deals.ID

--2.4. Правое внешнее соединение right join. Привести 2-3 запроса 
SELECT Deals.ID AS DealID, Deals.DealDate, Deals.Payout, Clients.ID AS ClientID, Clients.FullName
FROM Deals
RIGHT JOIN Clients ON Deals.ClientID = Clients.ID
ORDER BY Clients.ID

SELECT Payments.ID AS PaymentID,Payments.PaymentDate, Payments.Total, Deals.ID AS DealID, Deals.DealDate, Deals.Payout
FROM Payments
RIGHT JOIN Deals ON Payments.DealID = Deals.ID
ORDER BY Deals.ID

--2.5. Привести примеры 2-3 запросов с использованием агрегатных функций
SELECT Clients.ID, Clients.FullName, COUNT(Deals.ID) AS DealsCount
FROM Clients
INNER JOIN Deals ON Deals.ClientID = Clients.ID
GROUP BY Clients.ID, Clients.FullName

SELECT Deals.ID, Clients.FullName, Deals.Payout, COUNT(Payments.ID) AS PaymentsCount, SUM(Payments.Total) AS PaymentsSum
FROM Deals
INNER JOIN Clients  ON Clients.ID = Deals.ClientID
INNER JOIN Payments ON Payments.DealID = Deals.ID
GROUP BY Deals.ID, Clients.FullName, Deals.Payout
ORDER BY PaymentsSum DESC

--2.6. Привести примеры 2-3 запросов с использованием группировки и условия отбора групп (Having).
SELECT Clients.ID, Clients.FullName, COUNT(Deals.ID) AS DealCount, SUM(Deals.Payout) AS SummaryPayout
FROM Clients
INNER JOIN Deals ON Deals.ClientID = Clients.ID
GROUP BY Clients.ID, Clients.FullName
HAVING SUM(Deals.Payout) > 15000
ORDER BY SummaryPayout DESC

SELECT Deals.ID, Deals.DealDate, Deals.Payout, COUNT(Payments.ID) AS PaymentsCount, SUM(Payments.Total) AS PaymentsSum
FROM Deals
INNER JOIN Payments ON Payments.DealID = Deals.ID
GROUP BY Deals.ID, Deals.DealDate, Deals.Payout
HAVING SUM(Payments.Total) > 8000
ORDER BY PaymentsSum DESC

