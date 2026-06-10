using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using InvitationApp.API.Data;
using InvitationApp.API.DTOs;
using InvitationApp.API.Models;

namespace InvitationApp.API.Controllers;

[ApiController, Route("api/v1/rsvps"), Authorize]
public class RsvpsController(AppDbContext db) : ControllerBase
{
    private string UserId => User.FindFirst("user_id")!.Value;

    [HttpPost]
    public async Task<IActionResult> Submit([FromBody] SubmitRsvpDto dto)
    {
        var existing = await db.RSVPs.FirstOrDefaultAsync(r => r.InvitationId == dto.InvitationId);
        if (existing != null) return BadRequest(new { detail = "RSVP already submitted" });
        var valid = new[] { "attending", "not_attending", "maybe" };
        if (!valid.Contains(dto.Response)) return BadRequest(new { detail = "Invalid response" });
        var rsvp = new RSVP
        {
            InvitationId = dto.InvitationId, UserId = UserId,
            Response = dto.Response, GuestCount = dto.GuestCount,
            DietaryRestrictions = dto.DietaryRestrictions, SpecialRequests = dto.SpecialRequests,
            RespondedAt = DateTime.UtcNow
        };
        db.RSVPs.Add(rsvp);
        await db.SaveChangesAsync();
        return StatusCode(201, ToDto(rsvp));
    }

    [HttpGet("{invitationId}")]
    public async Task<IActionResult> Get(string invitationId)
    {
        var rsvp = await db.RSVPs.FirstOrDefaultAsync(r => r.InvitationId == invitationId);
        if (rsvp == null) return NotFound();
        return Ok(ToDto(rsvp));
    }

    [HttpPut("{invitationId}")]
    public async Task<IActionResult> Update(string invitationId, [FromBody] SubmitRsvpDto dto)
    {
        var rsvp = await db.RSVPs.FirstOrDefaultAsync(r => r.InvitationId == invitationId);
        if (rsvp == null) return NotFound();
        rsvp.Response = dto.Response;
        rsvp.GuestCount = dto.GuestCount;
        rsvp.DietaryRestrictions = dto.DietaryRestrictions;
        rsvp.SpecialRequests = dto.SpecialRequests;
        rsvp.UpdatedAt = DateTime.UtcNow;
        await db.SaveChangesAsync();
        return Ok(ToDto(rsvp));
    }

    [HttpGet("event/{eventId}/summary")]
    public async Task<IActionResult> Summary(string eventId)
    {
        var invIds = await db.Invitations.Where(i => i.EventId == eventId).Select(i => i.InvitationId).ToListAsync();
        var rsvps = await db.RSVPs.Where(r => invIds.Contains(r.InvitationId)).ToListAsync();
        var pending = invIds.Count - rsvps.Count;
        return Ok(new RsvpSummaryDto(
            rsvps.Count(r => r.Response == "attending"),
            rsvps.Count(r => r.Response == "not_attending"),
            rsvps.Count(r => r.Response == "maybe"),
            pending < 0 ? 0 : pending,
            rsvps.Where(r => r.Response == "attending").Sum(r => r.GuestCount)
        ));
    }

    [HttpGet("event/{eventId}")]
    public async Task<IActionResult> ListByEvent(string eventId)
    {
        var invIds = await db.Invitations.Where(i => i.EventId == eventId).Select(i => i.InvitationId).ToListAsync();
        var rsvps = await db.RSVPs.Where(r => invIds.Contains(r.InvitationId)).ToListAsync();
        return Ok(rsvps.Select(ToDto));
    }

    private static RsvpResponseDto ToDto(RSVP r) => new(r.RsvpId, r.InvitationId, r.Response, r.GuestCount, r.DietaryRestrictions, r.SpecialRequests, r.RespondedAt);
}
