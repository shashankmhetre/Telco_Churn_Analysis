# Creating database
CREATE DATABASE IF NOT EXISTS telco_churn_analysis;
USE telco_churn_analysis;

# Creating table
DROP TABLE IF EXISTS telco_customer_churn;
drop table telco_churn_cleaned;

SELECT * from churn
limit 10;

-- Churn rate by contract type
SELECT
	Contract,
 count(*) as total_cust,
	sum(churn_flag) as churned_cust,
 round(avg(churn_flag)*100,2) as churn_rate_pct
FROM churn
GROUP BY contract
order by churn_rate_pct;

-- Churn rate by tenure group
SELECT
TenureGroup,
count(*) as total_cust,
sum(Churn_Flag) as churned_cust,
round(avg(Churn_Flag)*100,2) as churn_rate_pct
FROM churn
GROUP BY TenureGroup
ORDER BY 
	CASE TenureGroup
	WHEN '0-12' then 1
 when '13-24' then 2
 when '25-48' then 3
 when '48+' then 4
 else 5
 END;
 
 -- Top revenue customers using RANK
 SELECT 
 customerID,
	Contract,
 tenure,
 MonthlyCharges,
 totalcharges,
 rank() over(order by totalcharges DESC) as revenue_rnk
 from churn
 order by revenue_rnk, customerID
 limit 10;

-- Revenue contribution percent using SUM OVER
SELECT
    customerID,
    Contract,
    TotalCharges,
    ROUND(
        TotalCharges * 100.0 / SUM(TotalCharges) OVER (),
        2
    ) AS revenue_contribution_pct,
    ROUND(
        SUM(TotalCharges) OVER (
            ORDER BY TotalCharges DESC, customerID
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ),
        2
    ) AS cumulative_revenue
FROM churn
ORDER BY TotalCharges DESC, customerID
LIMIT 20;

-- Identify high-risk customers
SELECT
    customerID,
    Contract,
    TenureGroup,
    MonthlyCharges,
    TotalCharges,
    Churn_Flag,
    HighRiskFlag,
    RANK() OVER (ORDER BY MonthlyCharges DESC, TotalCharges DESC) AS risk_rank   # higher the monthly charges more risk
FROM churn
WHERE HighRiskFlag = 1
ORDER BY risk_rank, customerID;


-- Average revenue per segment using PARTITION BY
SELECT
    customerID,
    Contract,
    PaymentMethod,
    InternetService,
    TotalCharges,
    ROUND(
        AVG(TotalCharges) OVER (PARTITION BY Contract),
        2
    ) AS avg_revenue_by_contract,
    ROUND(
        AVG(TotalCharges) OVER (PARTITION BY InternetService),
        2
    ) AS avg_revenue_by_internet_service
FROM churn
ORDER BY Contract, TotalCharges DESC;
 
--  rank within contract type
SELECT
    customerID,
    Contract,
    TotalCharges,
    DENSE_RANK() OVER (
        PARTITION BY Contract
        ORDER BY TotalCharges DESC
    ) AS contract_revenue_rank
FROM churn
ORDER BY Contract, contract_revenue_rank, customerID;

-- compare current charges to previous customer within contract type
SELECT
    customerID,
    Contract,
    MonthlyCharges,
    LAG(MonthlyCharges) OVER (
        PARTITION BY Contract
        ORDER BY tenure, customerID
    ) AS previous_monthly_charges,
    ROUND(
        MonthlyCharges - LAG(MonthlyCharges) OVER (
            PARTITION BY Contract
            ORDER BY tenure, customerID
        ),
        2
    ) AS monthly_charge_change
FROM churn
ORDER BY Contract, tenure, customerID;


-- revenue lost due to churn
SELECT
    ROUND(SUM(CASE WHEN Churn_Flag = 1 THEN TotalCharges ELSE 0 END)) AS revenue_lost_due_to_churn
FROM churn;