-- a)  Выдать список товаров, выставленных на продажу

SELECT I.ID, I.ItemType, I.ItemСondition, I.ItemPrice
FROM Items I
JOIN DEALS D ON I.DealID = D.ID
WHERE CURRENT_DATE > D.RepaymentDate AND AmountRepaidDebt<Payout*(1+CommissionPercentage/100) AND I.SaleID IS NULL

-- b)  Выдать список товаров, принятых в залог (дата, вид товара, количество)

--SELECT D.DealDate, I.ItemType, COUNT(I.ID) [Количество]
--FROM Items I
--JOIN DEALS D ON I.DealID = D.ID
--WHERE CURRENT_DATE < D.RepaymentDate AND AmountRepaidDebt<Payout*(1+CommissionPercentage/100) AND I.SaleID IS NULL
--GROUP BY I.ItemType, D.DealDate

-- c)  Найти выручку ломбарда от комиссионных с начала текущего года для каждого вила товара
WITH DealTotals AS(
    SELECT DealID, SUM(ItemPrice) TotalDealPrice
    FROM Items
    GROUP BY DealID
)
SELECT I.ItemType,
    SUM(P.Total * (D.CommissionPercentage / (100.0 + D.CommissionPercentage)) * (I.ItemPrice * 1.0 / DT.TotalDealPrice)) AS [Выручка]
FROM Payments P
JOIN Deals D ON P.DealID = D.ID
JOIN Items I ON D.ID = I.DealID
JOIN DealTotals DT ON D.ID = DT.DealID
WHERE YEAR(P.PaymentDate) = YEAR(GETDATE())
GROUP BY I.ItemType
ORDER BY [Выручка] DESC

-- d)  Найти клиентов, которые не выкупили свой товар в срок

SELECT C.ID, C.FullName
FROM Clients C
JOIN Deals D ON D.ClientID = C.ID
WHERE CURRENT_DATE > D.RepaymentDate AND AmountRepaidDebt<Payout*(1+CommissionPercentage/100)

-- e)  Найти клиентов, пользовавшихся услугами ломбарда 2 и более раз и всегда выкупавших все свои товары
SELECT C.ID, C.FullName, C.PhoneNumber, COUNT(D.ID) AS [Всего]
FROM Clients C
JOIN Deals D ON C.ID = D.ClientID
GROUP BY C.ID, C.FullName, C.PhoneNumber
HAVING 
    COUNT(D.ID) >= 2 
    AND SUM(CASE WHEN D.AmountRepaidDebt < D.Payout * (1 + D.CommissionPercentage / 100.0) THEN 1 ELSE 0 END) = 0
