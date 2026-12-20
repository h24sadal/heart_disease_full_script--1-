/*
===============================================================================
HEART DISEASE DATA ANALYSIS - COMPLETE SQL SERVER SCRIPT
===============================================================================

Project: Heart Disease Data Analysis
Dataset: Heart Disease dataset downloaded from Kaggle
Database: HeartDiseaseDB
Table: dbo.Heart
Environment: Microsoft SQL Server / SQL Server Management Studio (SSMS)

Dataset columns (14):
age, sex, cp, trestbps, chol, fbs, restecg, thalach, exang,
oldpeak, slope, ca, thal, target

Target coding used in this project:
  target = 1  -> record indicates heart disease
  target = 0  -> record indicates no heart disease

IMPORTANT BEFORE RUNNING:
1. Check the CSV path below. It is the path used on the original computer:
   C:\Users\sadiy\Downloads\archive\heart.csv
   Change it if the CSV is stored somewhere else.
2. SQL Server's database engine must be able to access the CSV file.
   If BULK INSERT reports a file-access or permission error, move the CSV
   to a folder accessible to the SQL Server service account.
3. This script does not DROP or overwrite an existing database or table.
4. The import section runs only when dbo.Heart is empty, to avoid importing
   the same 1,025 rows again.
5. The table definition below uses numeric types suitable for the columns
   in the Kaggle heart dataset. oldpeak is FLOAT because it contains decimals.

Run the script in SSMS. The database creation and table creation sections
are separated into batches using GO.
===============================================================================
*/


/* ============================================================================
   PART 1 - CREATE DATABASE
   ============================================================================ */

IF DB_ID(N'HeartDiseaseDB') IS NULL
BEGIN
    CREATE DATABASE HeartDiseaseDB;
END;
GO

USE HeartDiseaseDB;
GO


/* ============================================================================
   PART 2 - CREATE TABLE
   ============================================================================ */

IF OBJECT_ID(N'dbo.Heart', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Heart
    (
        age       INT,
        sex       INT,
        cp        INT,
        trestbps  INT,
        chol      INT,
        fbs       INT,
        restecg   INT,
        thalach   INT,
        exang     INT,
        oldpeak   FLOAT,
        slope     INT,
        ca        INT,
        thal      INT,
        target    INT
    );
END;
GO


/* ============================================================================
   PART 3 - IMPORT CSV DATA
   ============================================================================ */

-- Update this path if the CSV is stored in another location.
-- FIRSTROW = 2 skips the CSV header row.
-- FORMAT = 'CSV' handles CSV quoting in supported SQL Server versions.

IF NOT EXISTS (SELECT 1 FROM dbo.Heart)
BEGIN
    BULK INSERT dbo.Heart
    FROM 'C:\Users\sadiy\Downloads\archive\heart.csv'
    WITH
    (
        FORMAT = 'CSV',
        FIRSTROW = 2,
        FIELDTERMINATOR = ',',
        ROWTERMINATOR = '0x0a',
        TABLOCK
    );
END
ELSE
BEGIN
    PRINT 'dbo.Heart already contains data. CSV import skipped to prevent duplicates.';
END;
GO


/* ============================================================================
   PART 4 - VALIDATE THE IMPORT
   ============================================================================ */

-- 4.1 Check the number of imported records.
SELECT COUNT(*) AS TotalRows
FROM dbo.Heart;
GO

-- 4.2 Preview the first records.
SELECT TOP (10) *
FROM dbo.Heart;
GO

-- 4.3 Check the column structure and data types.
SELECT
    COLUMN_NAME,
    DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo'
  AND TABLE_NAME = 'Heart'
ORDER BY ORDINAL_POSITION;
GO


/* ============================================================================
   PART 5 - DATA ANALYSIS QUERIES
   ============================================================================ */

-- 5.1 Total number of records.
SELECT COUNT(*) AS TotalRows
FROM dbo.Heart;
GO


-- 5.2 Number of records with and without heart disease.
SELECT
    target,
    COUNT(*) AS Total
FROM dbo.Heart
GROUP BY target
ORDER BY target;
GO


-- 5.3 Minimum, maximum and average age by target group.
SELECT
    target,
    MIN(age) AS MinAge,
    MAX(age) AS MaxAge,
    AVG(CAST(age AS FLOAT)) AS AverageAge
FROM dbo.Heart
GROUP BY target
ORDER BY target;
GO


-- 5.4 Distribution by sex category and target group.
-- The original dataset codes (0 and 1) are retained.
-- Verify the dataset documentation before assigning category labels.
SELECT
    sex,
    target,
    COUNT(*) AS TotalPatients
FROM dbo.Heart
GROUP BY sex, target
ORDER BY sex, target;
GO


-- 5.5 Percentage with target = 1 within each sex category.
SELECT
    sex,
    COUNT(*) AS TotalPatients,
    SUM(CASE WHEN target = 1 THEN 1 ELSE 0 END) AS HeartDisease,
    CAST
    (
        100.0 * SUM(CASE WHEN target = 1 THEN 1 ELSE 0 END)
        / COUNT(*) AS DECIMAL(5,2)
    ) AS DiseasePercentage
FROM dbo.Heart
GROUP BY sex
ORDER BY sex;
GO


-- 5.6 Resting blood pressure statistics by target group.
-- Column: trestbps
SELECT
    target,
    COUNT(*) AS TotalPatients,
    AVG(CAST(trestbps AS FLOAT)) AS AverageBP,
    MIN(trestbps) AS MinBP,
    MAX(trestbps) AS MaxBP
FROM dbo.Heart
GROUP BY target
ORDER BY target;
GO


-- 5.7 Cholesterol statistics by target group.
-- Column: chol
SELECT
    target,
    COUNT(*) AS TotalPatients,
    AVG(CAST(chol AS FLOAT)) AS AverageCholesterol,
    MIN(chol) AS MinCholesterol,
    MAX(chol) AS MaxCholesterol
FROM dbo.Heart
GROUP BY target
ORDER BY target;
GO


-- 5.8 Categorize cholesterol values and calculate percentages.
-- Categories used for this project:
-- Normal: below 200
-- Borderline: 200-239
-- High: 240 or above
-- These are analysis categories for this exercise, not a medical diagnosis.

WITH CholesterolData AS
(
    SELECT
        CASE
            WHEN chol < 200 THEN 'Normal'
            WHEN chol BETWEEN 200 AND 239 THEN 'Borderline'
            ELSE 'High'
        END AS CholesterolCategory,
        CASE
            WHEN chol < 200 THEN 1
            WHEN chol BETWEEN 200 AND 239 THEN 2
            ELSE 3
        END AS SortOrder
    FROM dbo.Heart
)
SELECT
    CholesterolCategory,
    COUNT(*) AS Total,
    CAST
    (
        100.0 * COUNT(*) / (SELECT COUNT(*) FROM dbo.Heart)
        AS DECIMAL(5,2)
    ) AS Percentage
FROM CholesterolData
GROUP BY CholesterolCategory, SortOrder
ORDER BY SortOrder;
GO


-- 5.9 HAVING: show target groups with average cholesterol greater than 245.
SELECT
    target,
    AVG(CAST(chol AS FLOAT)) AS AverageCholesterol
FROM dbo.Heart
GROUP BY target
HAVING AVG(CAST(chol AS FLOAT)) > 245;
GO


-- 5.10 Average cholesterol by age group for target = 1.
WITH AgeData AS
(
    SELECT
        CASE
            WHEN age < 40 THEN 'Under 40'
            WHEN age BETWEEN 40 AND 59 THEN '40-59'
            ELSE '60+'
        END AS AgeGroup,
        CASE
            WHEN age < 40 THEN 1
            WHEN age BETWEEN 40 AND 59 THEN 2
            ELSE 3
        END AS SortOrder,
        chol
    FROM dbo.Heart
    WHERE target = 1
)
SELECT
    AgeGroup,
    COUNT(*) AS TotalPatients,
    AVG(CAST(chol AS FLOAT)) AS AverageCholesterol
FROM AgeData
GROUP BY AgeGroup, SortOrder
ORDER BY SortOrder;
GO


-- 5.11 Average cholesterol by age group for target = 0.
WITH AgeData AS
(
    SELECT
        CASE
            WHEN age < 40 THEN 'Under 40'
            WHEN age BETWEEN 40 AND 59 THEN '40-59'
            ELSE '60+'
        END AS AgeGroup,
        CASE
            WHEN age < 40 THEN 1
            WHEN age BETWEEN 40 AND 59 THEN 2
            ELSE 3
        END AS SortOrder,
        chol
    FROM dbo.Heart
    WHERE target = 0
)
SELECT
    AgeGroup,
    COUNT(*) AS TotalPatients,
    AVG(CAST(chol AS FLOAT)) AS AverageCholesterol
FROM AgeData
GROUP BY AgeGroup, SortOrder
ORDER BY SortOrder;
GO


/* ============================================================================
   END OF SCRIPT
   ============================================================================

   This project provides descriptive analysis of the Kaggle dataset.
   The results describe patterns in this dataset only. They do not establish
   cause-and-effect relationships and are not medical advice.

===============================================================================
*/
