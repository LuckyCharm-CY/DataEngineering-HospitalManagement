-- Q1 --
SELECT 
  d.DoctorID, 
  d.DepartmentName, 
  ROUND(SUM(f.ConsultationDuration) / 60, 2) AS TotalDuration_Hours  
FROM FactConsultation f 
JOIN DimDoctor d ON f.DoctorKey = d.DoctorKey 
WHERE d.Is_current = TRUE 
GROUP BY d.DoctorID, d.DepartmentName 
ORDER BY TotalDuration_Hours DESC 
LIMIT 5;  


-- Q2 --
SELECT  
  CASE 
    WHEN TIMESTAMPDIFF(YEAR, dp.DOB, CURDATE()) < 18 THEN 'Below 18' 
    WHEN TIMESTAMPDIFF(YEAR, dp.DOB, CURDATE()) BETWEEN 18 AND 29 THEN '18-29' 
    WHEN TIMESTAMPDIFF(YEAR, dp.DOB, CURDATE()) BETWEEN 30 AND 44 THEN '30-44' 
    WHEN TIMESTAMPDIFF(YEAR, dp.DOB, CURDATE()) BETWEEN 45 AND 59 THEN '45-59' 
    ELSE '60+' 
  END AS AgeGroup,
  dr.Purpose AS RoomType, 
  COUNT(*) AS NumConsultations, 
  ROUND(AVG(fc.ConsultationDuration), 2) AS AvgDuration_Minutes 
FROM FactConsultation fc 
JOIN DimPatient dp ON fc.PatientKey = dp.PatientKey AND dp.Is_current = TRUE 
JOIN DimRoom dr ON fc.RoomKey = dr.RoomKey 
WHERE fc.ConsultationDuration IS NOT NULL 
GROUP BY AgeGroup, RoomType 
ORDER BY AgeGroup, RoomType; 

-- Q3 --
SELECT  
  dd.DepartmentName, 
  COUNT(*) AS NumConsultations, 
  ROUND(AVG(fc.WaitingTime), 2) AS AvgWait_Minutes, 
  ROUND(STDDEV_POP(fc.WaitingTime), 2) AS StdDevWait 
FROM FactConsultation fc 
JOIN DimDoctor dd ON fc.DoctorKey = dd.DoctorKey AND dd.Is_current = TRUE 
WHERE fc.WaitingTime IS NOT NULL 
GROUP BY dd.DepartmentName 
ORDER BY AvgWait_Minutes DESC; 

-- Q4 --
SELECT  
    TimeSlotGroup, 
    COUNT(*) AS NumConsultations, 
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM FactConsultation), 2) AS Percentage 
FROM FactConsultation 
GROUP BY TimeSlotGroup
ORDER BY NumConsultations DESC;

-- Q5 --
SELECT  
  dd.DepartmentName,
  COUNT(*) AS TotalConsultations,
  SUM(CASE WHEN fc.MultiConsultSameDayFlag = TRUE THEN 1 ELSE 0 END) AS RepeatSameDayVisits,
  ROUND(
    100.0 * SUM(CASE WHEN fc.MultiConsultSameDayFlag = TRUE THEN 1 ELSE 0 END) / COUNT(*), 
    2
  ) AS RepeatVisitRate_Percent
FROM FactConsultation fc
JOIN DimDoctor dd ON fc.DoctorKey = dd.DoctorKey
GROUP BY dd.DepartmentName
ORDER BY RepeatVisitRate_Percent DESC;

-- Q6 --
SELECT 
  age.AgeGroup,
  dd.Year,

  -- Fever Rate
  ROUND(
    100.0 * SUM(CASE WHEN pj.Temperature > 38.5 THEN 1 ELSE 0 END) / COUNT(*),
    2
  ) AS 'FeverRate (> 38.5°C)',

  -- Peak Month (most high-fever cases for that age group in that year)
  (
    SELECT dd2.MonthName
    FROM FactConsultation fc2
    JOIN DimDate dd2 ON fc2.DateKey = dd2.DateKey
    JOIN Patient_Mini_Dim pmd2 ON fc2.PatientKey = pmd2.PatientKey
    JOIN Patient_Junk_Dim pj2 ON pmd2.Pat_SK = pj2.Pat_SK
    JOIN DimPatient dp2 ON fc2.PatientKey = dp2.PatientKey
    WHERE fc2.ConsultationDuration IS NOT NULL
      AND dd2.Year = dd.Year
      AND (
        CASE
          WHEN TIMESTAMPDIFF(YEAR, dp2.DOB, CURDATE()) < 13 THEN 'Child (<13)'
          WHEN TIMESTAMPDIFF(YEAR, dp2.DOB, CURDATE()) BETWEEN 13 AND 59 THEN 'Adult (13–59)'
          ELSE 'Senior (60+)' 
        END
      ) = age.AgeGroup
      AND pj2.Temperature > 38.5
    GROUP BY dd2.MonthName
    ORDER BY COUNT(*) DESC
    LIMIT 1
  ) AS PeakFeverMonth,

  -- Peak TimeSlotGroup
  (
    SELECT fc3.TimeSlotGroup
    FROM FactConsultation fc3
    JOIN DimDate dd3 ON fc3.DateKey = dd3.DateKey
    JOIN Patient_Mini_Dim pmd3 ON fc3.PatientKey = pmd3.PatientKey
    JOIN Patient_Junk_Dim pj3 ON pmd3.Pat_SK = pj3.Pat_SK
    JOIN DimPatient dp3 ON fc3.PatientKey = dp3.PatientKey
    WHERE fc3.ConsultationDuration IS NOT NULL
      AND dd3.Year = dd.Year
      AND (
        CASE
          WHEN TIMESTAMPDIFF(YEAR, dp3.DOB, CURDATE()) < 13 THEN 'Child (<13)'
          WHEN TIMESTAMPDIFF(YEAR, dp3.DOB, CURDATE()) BETWEEN 13 AND 59 THEN 'Adult (13–59)'
          ELSE 'Senior (60+)' 
        END
      ) = age.AgeGroup
      AND pj3.Temperature > 38.5
    GROUP BY fc3.TimeSlotGroup
    ORDER BY COUNT(*) DESC
    LIMIT 1
  ) AS PeakFeverTime

FROM FactConsultation fc
JOIN DimDate dd ON fc.DateKey = dd.DateKey AND dd.Year IN (2022, 2023, 2024)
JOIN Patient_Mini_Dim pmd ON fc.PatientKey = pmd.PatientKey
JOIN Patient_Junk_Dim pj ON pmd.Pat_SK = pj.Pat_SK
JOIN DimPatient dp ON fc.PatientKey = dp.PatientKey

-- Define static AgeGroup values
JOIN (
  SELECT 'Child (<13)' AS AgeGroup
  UNION ALL SELECT 'Adult (13–59)'
  UNION ALL SELECT 'Senior (60+)'
) AS age ON (
  CASE
    WHEN TIMESTAMPDIFF(YEAR, dp.DOB, CURDATE()) < 13 THEN 'Child (<13)'
    WHEN TIMESTAMPDIFF(YEAR, dp.DOB, CURDATE()) BETWEEN 13 AND 59 THEN 'Adult (13–59)'
    ELSE 'Senior (60+)' 
  END
) = age.AgeGroup

WHERE fc.ConsultationDuration IS NOT NULL

GROUP BY age.AgeGroup, dd.Year
ORDER BY FIELD(age.AgeGroup, 'Child (<13)', 'Adult (13–59)', 'Senior (60+)'), dd.Year;
