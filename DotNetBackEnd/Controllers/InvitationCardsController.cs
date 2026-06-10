using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using InvitationApp.API.Data;

namespace InvitationApp.API.Controllers;

[ApiController, Route("api/v1/invitation-cards")]
public class InvitationCardsController(AppDbContext db) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> List([FromQuery] string? category, [FromQuery] bool? isPremium)
    {
        var q = db.InvitationCards.Where(c => c.IsActive);
        if (category != null) q = q.Where(c => c.Category == category);
        if (isPremium.HasValue) q = q.Where(c => c.IsPremium == isPremium.Value);
        var cards = await q.ToListAsync();
        return Ok(cards.Select(c => new {
            c.CardId, c.Name, c.Description, c.Category, c.IsPremium, c.Price,
            c.ThumbnailUrl, c.BackgroundColor, c.TextColor, c.FontFamily, c.UsageCount
        }));
    }

    [HttpGet("{cardId}")]
    public async Task<IActionResult> Get(string cardId)
    {
        var card = await db.InvitationCards.FindAsync(cardId);
        if (card == null) return NotFound();
        return Ok(new { card.CardId, card.Name, card.Description, card.Category, card.IsPremium, card.Price, card.BackgroundColor, card.TextColor, card.FontFamily });
    }

    [HttpGet("categories/list")]
    public async Task<IActionResult> Categories()
    {
        var cats = await db.InvitationCards.Select(c => c.Category).Distinct().ToListAsync();
        return Ok(cats);
    }
}
