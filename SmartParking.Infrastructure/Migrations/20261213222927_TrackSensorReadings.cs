using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace SmartParking.Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class TrackSensorReadings : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<DateTimeOffset>(
                name: "LastReadingAt",
                table: "Slots",
                type: "datetimeoffset",
                nullable: true);

            migrationBuilder.AddColumn<DateTimeOffset>(
                name: "LastReadingAt",
                table: "Sensors",
                type: "datetimeoffset",
                nullable: true);

            migrationBuilder.Sql("""
                UPDATE sensor SET LastReadingAt = readings.LastReadingAt
                FROM Sensors sensor
                JOIN Devices device ON device.Id = sensor.DeviceId
                JOIN (
                    SELECT DeviceCode, SensorCode, MAX(ReceivedAtUtc) AS LastReadingAt
                    FROM TelemetryLogs GROUP BY DeviceCode, SensorCode
                ) readings ON readings.DeviceCode = device.Code AND readings.SensorCode = sensor.SensorCode;

                UPDATE slot SET LastReadingAt = readings.LastReadingAt
                FROM Slots slot
                LEFT JOIN Sensors sensor ON sensor.Id = slot.SensorId
                LEFT JOIN Devices device ON device.Id = sensor.DeviceId
                CROSS APPLY (
                    SELECT MAX(log.ReceivedAtUtc) AS LastReadingAt FROM TelemetryLogs log
                    WHERE log.SlotLabel = slot.Label AND (slot.SensorId IS NULL
                        OR (log.DeviceCode = device.Code AND log.SensorCode = sensor.SensorCode))
                ) readings
                WHERE readings.LastReadingAt IS NOT NULL;
                """);

            migrationBuilder.CreateIndex(
                name: "IX_Sensors_LastReadingAt",
                table: "Sensors",
                column: "LastReadingAt");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_Sensors_LastReadingAt",
                table: "Sensors");

            migrationBuilder.DropColumn(
                name: "LastReadingAt",
                table: "Slots");

            migrationBuilder.DropColumn(
                name: "LastReadingAt",
                table: "Sensors");
        }
    }
}
