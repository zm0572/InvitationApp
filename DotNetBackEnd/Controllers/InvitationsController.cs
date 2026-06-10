using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using InvitationApp.API.Data;
using InvitationApp.API.DTOs;
using InvitationApp.API.Models;

namespace InvitationApp.API.Controllers;

[ApiController, Route("api/v1/invitations"), Authorize]
public class InvitationsController(AppDbContext db) : ControllerBase
{
    private string UserId => User.FindFirst("user_id")!.Value;

    [HttpPost]
    public async Task<IActionResult> Create([FromBody] CreateInvitationDto dto)
    {
        var ev = await db.Events.FindAsync(dto.EventId);
        if (ev == null) return BadRequest(new { detail = "Event not found" });

        int billedAmount = 0;
        string billedCurrency = "USD";
        bool isBilled = false;

        var cardId = dto.CardId ?? ev.CardId;
        if (cardId != null)
        {
            var card = await db.InvitationCards.FindAsync(cardId);
            if (card != null && card.IsPremium)
            {
                var user = await db.Users.FindAsync(UserId);
                billedCurrency = user?.PreferredCurrency ?? "USD";
                billedAmount = card.Price;
                isBilled = true;
            }
        }

        var inv = new Invitation
        {
            EventId = dto.EventId, SenderId = UserId,
            RecipientName = dto.RecipientName, RecipientEmail = dto.RecipientEmail,
            RecipientPhone = dto.RecipientPhone, AudienceType = dto.AudienceType ?? "all",
            GuestCount = dto.GuestCount ?? 1, CardId = cardId,
            BilledAmount = billedAmount, BilledCurrency = billedCurrency, IsBilled = isBilled,
            Status = "sent", SentAt = DateTime.UtcNow
        };
        db.Invitations.Add(inv);
        await db.SaveChangesAsync();
        return StatusCode(201, ToDto(inv));
    }

    [HttpGet("event/{eventId}")]
    public async Task<IActionResult> ListByEvent(string eventId, [FromQuery] string? status, [FromQuery] int skip = 0, [FromQuery] int limit = 100)
    {
        var q = db.Invitations.Where(i => i.EventId == eventId);
        if (status != null) q = q.Where(i => i.Status == status);
        var invs = await q.Skip(skip).Take(limit).ToListAsync();
        return Ok(invs.Select(ToDto));
    }

    [HttpGet("{invitationId}")]
    public async Task<IActionResult> Get(string invitationId)
    {
        var inv = await db.Invitations.FindAsync(invitationId);
        if (inv == null) return NotFound();
        return Ok(ToDto(inv));
    }

    [HttpPatch("{invitationId}/status")]
    public async Task<IActionResult> UpdateStatus(string invitationId, [FromBody] UpdateStatusDto dto)
    {
        var valid = new[] { "pending", "sent", "opened", "bounced", "failed" };
        if (!valid.Contains(dto.Status)) return BadRequest(new { detail = "Invalid status" });
        var inv = await db.Invitations.FindAsync(invitationId);
        if (inv == null) return NotFound();
        inv.Status = dto.Status;
        if (dto.Status == "opened") inv.OpenedAt = DateTime.UtcNow;
        inv.UpdatedAt = DateTime.UtcNow;
        await db.SaveChangesAsync();
        return Ok(ToDto(inv));
    }

    [HttpPut("{invitationId}/resend")]
    public async Task<IActionResult> Resend(string invitationId)
    {
        var inv = await db.Invitations.FindAsync(invitationId);
        if (inv == null) return NotFound();
        inv.Status = "sent";
        inv.SentAt = DateTime.UtcNow;
        inv.UpdatedAt = DateTime.UtcNow;
        await db.SaveChangesAsync();
        return Ok(ToDto(inv));
    }

    [HttpDelete("{invitationId}")]
    public async Task<IActionResult> Delete(string invitationId)
    {
        var inv = await db.Invitations.FindAsync(invitationId);
        if (inv == null) return NotFound();
        db.Invitations.Remove(inv);
        await db.SaveChangesAsync();
        return NoContent();
    }

    private static InvitationResponseDto ToDto(Invitation i) => new(
        i.InvitationId, i.EventId, i.SenderId, i.RecipientName, i.RecipientEmail,
        i.RecipientPhone, i.AudienceType, i.GuestCount, i.CardId, i.Status,
        i.BilledAmount, i.BilledCurrency, i.IsBilled, i.SentAt, i.OpenedAt,
        i.CreatedAt, i.UpdatedAt
    );
}
