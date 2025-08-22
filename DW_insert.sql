-- 🔹 Insert into DimDoctor (SCD Type 2)
INSERT INTO DimDoctor (
  DoctorID, DepartmentName,
  Start_date, End_date, Is_current
)
SELECT DISTINCT 
  d.DoctorID,
  dept.DepartmentName,
  CURRENT_TIMESTAMP, NULL, TRUE
FROM CA22B2106.Doctor d
JOIN CA22B2106.Department dept ON d.DepartmentID = dept.DepartmentID;

-- 🔹 Insert into DimPatient (SCD Type 2)
INSERT INTO DimPatient (
  PatientID, DOB, Sex,
  Start_date, End_date, Is_current
)
SELECT DISTINCT 
  p.PatientID,
  p.DOB,
  p.Sex,
  CURRENT_TIMESTAMP, NULL, TRUE
FROM CA22B2106.Patient p;

-- 🔹 Insert into Patient_Junk_Dim (FCD catalog of vitals)
INSERT INTO Patient_Junk_Dim (Weight, Temperature, VisitDate)
SELECT DISTINCT
  ROUND(a.Weight, 2),
  ROUND(a.Temperature, 1),
  a.StartTime
FROM CA22B2106.Appointment a
WHERE a.Weight IS NOT NULL
  AND a.Temperature IS NOT NULL
  AND a.StartTime IS NOT NULL
  AND a.ArrivalTime IS NOT NULL
  AND a.FinishTime IS NOT NULL;

-- 🔹 Insert into Patient_Mini_Dim (Bridge for FCD)
INSERT INTO Patient_Mini_Dim (PatientKey, Pat_SK)
SELECT DISTINCT
  dp.PatientKey,
  pj.Pat_SK
FROM CA22B2106.Appointment a
JOIN DimPatient dp 
  ON a.PatientID = dp.PatientID
JOIN Patient_Junk_Dim pj 
  ON ROUND(a.Weight, 2) = pj.Weight
     AND ROUND(a.Temperature, 1) = pj.Temperature
     AND pj.VisitDate = a.StartTime
WHERE a.Weight IS NOT NULL
  AND a.Temperature IS NOT NULL
  AND a.StartTime IS NOT NULL
  AND a.ArrivalTime IS NOT NULL
  AND a.FinishTime IS NOT NULL;

-- 🔹 Insert into DimRoom (Type 0)
INSERT INTO DimRoom (
  RoomID, Purpose, BuildingName, DepartmentName, BuildingID
)
SELECT DISTINCT 
  r.RoomID,
  r.Purpose,
  b.BuildingName,
  dept.DepartmentName,
  b.BuildingID
FROM CA22B2106.Room r
JOIN CA22B2106.Building b ON r.BuildingID = b.BuildingID
JOIN CA22B2106.Department dept ON r.DepartmentID = dept.DepartmentID;

-- 🔹 Insert into DimDate
INSERT INTO DimDate (
  FullDate, Day, DayOfWeek, Week, Month, MonthName, Quarter, Year, IsWeekend
)
SELECT DISTINCT 
  DATE(a.ScheduledStart) AS FullDate,
  DAY(a.ScheduledStart),
  DAYNAME(a.ScheduledStart),
  WEEK(a.ScheduledStart),
  MONTH(a.ScheduledStart),
  MONTHNAME(a.ScheduledStart),
  QUARTER(a.ScheduledStart),
  YEAR(a.ScheduledStart),
  CASE 
    WHEN DAYOFWEEK(a.ScheduledStart) IN (1, 7) THEN TRUE
    ELSE FALSE
  END
FROM CA22B2106.Appointment a
WHERE a.ScheduledStart IS NOT NULL;

-- 🔹 Insert into FactConsultation
INSERT INTO FactConsultation (
  PatientKey, DoctorKey, RoomKey, DateKey,
  ConsultationDuration, WaitingTime, TimeSlotGroup,
  MultiConsultSameDayFlag
)
SELECT
  dp.PatientKey,
  dd.DoctorKey,
  dr.RoomKey,
  dt.DateKey,

  -- Duration in MINUTES
  TIMESTAMPDIFF(MINUTE, a.StartTime, a.FinishTime),

  -- Waiting time = Start - Arrival in MINUTES
  TIMESTAMPDIFF(MINUTE, a.ArrivalTime, a.StartTime),

  -- TimeSlotGroup derived from ScheduledStart
  CASE
    WHEN HOUR(a.ScheduledStart) BETWEEN 6 AND 11 THEN 'Morning'
    WHEN HOUR(a.ScheduledStart) BETWEEN 12 AND 17 THEN 'Afternoon'
    WHEN HOUR(a.ScheduledStart) BETWEEN 18 AND 23 THEN 'Night'
    ELSE 'Late Night'
  END,

  -- MultiConsultSameDayFlag
  CASE
    WHEN mv.NumVisits > 1 THEN TRUE
    ELSE FALSE
  END

FROM CA22B2106.Appointment a

JOIN DimPatient dp 
  ON a.PatientID = dp.PatientID AND dp.Is_current = TRUE

JOIN DimDoctor dd 
  ON a.DoctorID = dd.DoctorID AND dd.Is_current = TRUE

JOIN DimRoom dr 
  ON a.RoomID = dr.RoomID AND a.BuildingID = dr.BuildingID

JOIN DimDate dt 
  ON DATE(a.ScheduledStart) = dt.FullDate

LEFT JOIN (
  SELECT 
    PatientID, 
    DATE(ScheduledStart) AS VisitDate, 
    COUNT(*) AS NumVisits
  FROM CA22B2106.Appointment
  WHERE ArrivalTime IS NOT NULL
    AND StartTime IS NOT NULL
    AND FinishTime IS NOT NULL
  GROUP BY PatientID, DATE(ScheduledStart)
) mv ON a.PatientID = mv.PatientID 
     AND DATE(a.ScheduledStart) = mv.VisitDate

-- Filter out no-shows
WHERE a.ArrivalTime IS NOT NULL
  AND a.StartTime IS NOT NULL
  AND a.FinishTime IS NOT NULL;
