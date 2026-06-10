using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using InvitationApp.API.Data;
using InvitationApp.API.DTOs;
using InvitationApp.API.Models;
using System.Security.Claims;

namespace InvitationApp.API.Controllers;

[ApiController, Route("api/v1/events"), Authorize]
public class EventsController(AppDbContext db) : ControllerBase
{
    private string UserId => User.FindFirst("user_id")!.Value;

    [HttpPost]
    public async Task<IActionResult> Create([FromBody] CreateEventDto dto)
    {
        if (dto.CardId != null)
        {
            var card = await db.InvitationCards.FindAsync(dto.CardId);
            if (card == null) return BadRequest(new { detail = "Invitation card not found" });
        }
        var ev = new Event
        {
            HostId = UserId, ParentEventId = dto.ParentEventId,
            Title = dto.Title, Description = dto.Description,
            Location = dto.Location, EventDate = dto.EventDate,
            EventType = dto.EventType ?? "general", CardId = dto.CardId
        };
        db.Events.Add(ev);
        await db.SaveChangesAsync();
        return StatusCode(201, ToDto(ev));
    }

    [HttpGet]
    public async Task<IActionResult> List()
    {
        var events = await db.Events.Where(e => e.HostId == UserId).OrderBy(e => e.CreatedAt).ToListAsync();
        return Ok(events.Select(ToDto));
    }

    [HttpGet("{eventId}")]
    public async Task<IActionResult> Get(string eventId)
    {
        var ev = await db.Events.FindAsync(eventId);
        if (ev == null) return NotFound(new { detail = "Event not found" });
        return Ok(ToDto(ev));
    }

    [HttpGet("{eventId}/sub-events")]
    public async Task<IActionResult> GetSubEvents(string eventId)
    {
        var subs = await db.Events.Where(e => e.ParentEventId == eventId).ToListAsync();
        return Ok(subs.Select(ToDto));
    }

    [HttpPut("{eventId}")]
    public async Task<IActionResult> Update(string eventId, [FromBody] UpdateEventDto dto)
    {
        var ev = await db.Events.FirstOrDefaultAsync(e => e.EventId == eventId && e.HostId == UserId);
        if (ev == null) return NotFound(new { detail = "Event not found or unauthorized" });
        if (dto.Title != null) ev.Title = dto.Title;
        if (dto.Description != null) ev.Description = dto.Description;
        if (dto.Location != null) ev.Location = dto.Location;
        if (dto.EventDate.HasValue) ev.EventDate = dto.EventDate;
        if (dto.Status != null) ev.Status = dto.Status;
        if (dto.CardId != null) ev.CardId = dto.CardId;
        ev.UpdatedAt = DateTime.UtcNow;
        await db.SaveChangesAsync();
        return Ok(ToDto(ev));
    }

    [HttpDelete("{eventId}")]
    public async Task<IActionResult> Delete(string eventId)
    {
        var ev = await db.Events.FirstOrDefaultAsync(e => e.EventId == eventId && e.HostId == UserId);
        if (ev == null) return NotFound(new { detail = "Event not found" });
        db.Events.Remove(ev);
        await db.SaveChangesAsync();
        return NoContent();
    }

    private static EventResponseDto ToDto(Event e) => new(
        e.EventId, e.HostId, e.ParentEventId, e.Title, e.Description,
        e.Location, e.EventDate, e.EventType, e.Status, e.CardId,
        e.CreatedAt, e.UpdatedAt
    );
}
