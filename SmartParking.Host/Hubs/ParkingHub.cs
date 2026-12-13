using Microsoft.AspNetCore.SignalR;
using Microsoft.Extensions.Options;
using SmartParking.Host.Services;
using SmartParking.Infrastructure;

namespace SmartParking.Host.Hubs;

public sealed class ParkingHub(SmartParkingDbContext db, IOptions<OfflineOptions> options) : Hub
{
    public override async Task OnConnectedAsync()
    {
        var cutoff = DateTimeOffset.UtcNow.AddSeconds(-options.Value.TimeoutSeconds);
        var count = await db.CountOnlineSensorsAsync(cutoff, Context.ConnectionAborted);
        await Clients.Caller.SendAsync("onlineSensorCount", count, Context.ConnectionAborted);
        await base.OnConnectedAsync();
    }
}
