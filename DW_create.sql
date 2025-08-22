CREATE DATABASE CA2DW2B2106;
USE CA2DW2B2106;

-- DimPatient (SCD Type 2)
CREATE TABLE DimPatient (
    PatientKey INT PRIMARY KEY AUTO_INCREMENT,
    PatientID VARCHAR(10) NOT NULL,
    DOB DATE NOT NULL,
    Sex CHAR(1) NOT NULL,
    Start_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    End_date DATETIME NULL,
    Is_current BOOLEAN NOT NULL
);

-- Patient_Junk_Dim (FCD Catalog of vitals)
CREATE TABLE Patient_Junk_Dim (
    Pat_SK INT PRIMARY KEY AUTO_INCREMENT,
    Weight DECIMAL(5,2) NOT NULL,
    Temperature DECIMAL(4,1) NOT NULL,
    VisitDate DATETIME NOT NULL
);

-- Patient_Mini_Dim (Bridge for FCD)
CREATE TABLE Patient_Mini_Dim (
    PatientKey INT NOT NULL,
    Pat_SK INT NOT NULL,
    PRIMARY KEY (PatientKey, Pat_SK),
    FOREIGN KEY (PatientKey) REFERENCES DimPatient(PatientKey),
    FOREIGN KEY (Pat_SK) REFERENCES Patient_Junk_Dim(Pat_SK)
);

-- DimDoctor (SCD Type 2)
CREATE TABLE DimDoctor (
    DoctorKey INT PRIMARY KEY AUTO_INCREMENT,
    DoctorID VARCHAR(10) NOT NULL,
    DepartmentName VARCHAR(100) NOT NULL,
    Start_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    End_date DATETIME NULL,
    Is_current BOOLEAN NOT NULL
);

-- DimRoom (Static / Type 0)
CREATE TABLE DimRoom (
    RoomKey INT PRIMARY KEY AUTO_INCREMENT,
    RoomID VARCHAR(10) NOT NULL,
    BuildingID VARCHAR(10) NOT NULL,
    Purpose VARCHAR(100) NOT NULL,
    BuildingName VARCHAR(100) NOT NULL,
    DepartmentName VARCHAR(100) NOT NULL
);

-- DimDate (Static)
CREATE TABLE DimDate (
    DateKey INT PRIMARY KEY AUTO_INCREMENT,
    FullDate DATE NOT NULL,
    Day INT NOT NULL,
    DayOfWeek VARCHAR(10) NOT NULL,
    Week INT NOT NULL,
    Month INT NOT NULL,
    MonthName VARCHAR(20) NOT NULL,
    Quarter INT NOT NULL,
    Year INT NOT NULL,
    IsWeekend BOOLEAN NOT NULL
);

-- FactConsultation
CREATE TABLE FactConsultation (
    ConsultationKey INT PRIMARY KEY AUTO_INCREMENT,

    -- Foreign Keys (NOT NULL)
    DateKey INT NOT NULL,
    PatientKey INT NOT NULL,
    DoctorKey INT NOT NULL,
    RoomKey INT NOT NULL,

    -- Measures and Flags
    ConsultationDuration DECIMAL(5,2) NULL,      
    WaitingTime DECIMAL(5,2) NULL,
    TimeSlotGroup VARCHAR(20) NULL,              -- Morning / Afternoon / Night
    MultiConsultSameDayFlag BOOLEAN NOT NULL,        -- TRUE if multiple visits

    -- Foreign Key Constraints
    FOREIGN KEY (DateKey) REFERENCES DimDate(DateKey),
    FOREIGN KEY (PatientKey) REFERENCES DimPatient(PatientKey),
    FOREIGN KEY (DoctorKey) REFERENCES DimDoctor(DoctorKey),
    FOREIGN KEY (RoomKey) REFERENCES DimRoom(RoomKey)
);