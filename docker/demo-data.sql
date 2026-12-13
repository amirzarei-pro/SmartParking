-- Run once against the SmartParking database after EF migrations.
-- Four unmonitored bays are static examples; two mapped bays show offline hardware.
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;

DECLARE @device uniqueidentifier = '489ADF7A-7B7A-435C-8256-10E024F537CE';
IF EXISTS (SELECT 1 FROM dbo.Devices WITH (UPDLOCK, HOLDLOCK) WHERE Id = @device)
BEGIN
    COMMIT;
    RETURN;
END;

DECLARE @code nvarchar(50) = N'DEMO-NODE';
DECLARE @asOf datetimeoffset = DATEADD(minute, -10, TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'));
INSERT dbo.Devices (Id, Code, ApiKey, LastSeenAt)
VALUES (@device, @code, CONVERT(varchar(64), CRYPT_GEN_RANDOM(32), 2), @asOf);

DECLARE @bays TABLE (Bay int PRIMARY KEY, Label nvarchar(20), Channel nvarchar(20), SensorId uniqueidentifier);
INSERT @bays
SELECT n, CONCAT('DEMO-', n), CONCAT('S', n), NEWID()
FROM (VALUES (1),(2),(3),(4),(5),(6)) bays(n);

INSERT dbo.Sensors (Id, DeviceId, SensorCode, LastSeenAt, LastReadingAt)
SELECT SensorId, @device, Channel, @asOf, @asOf FROM @bays;

-- Twelve hours of sample readings at half-hour intervals per bay.
;WITH Steps AS (
    SELECT 0 AS Step
    UNION ALL SELECT Step + 1 FROM Steps WHERE Step < 24
)
INSERT dbo.TelemetryLogs (Id, DeviceCode, SensorCode, SlotLabel, DistanceCm, StatusAfter, ReceivedAtUtc, DeviceTs)
SELECT NEWID(), @code, b.Channel, b.Label,
       CASE WHEN sample.Status = 1 THEN 7 + b.Bay ELSE 48 + b.Bay END,
       sample.Status, moment.ReadingAt, moment.ReadingAt
FROM @bays b CROSS JOIN Steps
CROSS APPLY (VALUES (CASE WHEN (Step + b.Bay) % 4 < 2 THEN 1 ELSE 0 END)) sample(Status)
CROSS APPLY (VALUES (DATEADD(minute, (Step - 24) * 30, @asOf))) moment(ReadingAt);

INSERT dbo.Slots (Id, Label, Zone, SensorId, Status, OccupiedThresholdCm, LastDistanceCm, LastUpdateAt, LastReadingAt)
SELECT NEWID(), b.Label,
       CASE WHEN b.Bay <= 4 THEN N'Demo snapshot' ELSE N'Demo sensors' END,
       CASE WHEN b.Bay > 4 THEN b.SensorId END,
       CASE WHEN b.Bay <= 4 THEN latest.StatusAfter ELSE 2 END,
       15, latest.DistanceCm, @asOf, @asOf
FROM @bays b
JOIN dbo.TelemetryLogs latest ON latest.DeviceCode = @code AND latest.SlotLabel = b.Label AND latest.ReceivedAtUtc = @asOf;

COMMIT;
