using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using InvitationApp.API.Data;
using InvitationApp.API.DTOs;
using InvitationApp.API.Middleware;
using InvitationApp.API.Models;
using System.Security.Claims;

namespace InvitationApp.API.Controllers;

[ApiController]
[Route("api/v1/auth")]
public class AuthController(AppDbContext db, IConfiguration config) : ControllerBase
{
    private string SecretKey => config["Jwt:Secret"] ?? "fallback-secret-key-32chars-minimum!!";

    [HttpPost("request-otp")]
    public async Task<IActionResult> RequestOtp([FromBody] RequestOtpDto dto)
    {
        // Delete all existing OTPs for this phone
        var existing = db.OTPs.Where(o => o.Phone == dto.Phone);
        db.OTPs.RemoveRange(existing);

        var code = new Random().Next(100000, 999999).ToString();
        db.OTPs.Add(new OTP { Phone = dto.Phone, OtpCode = code, ExpiresAt = DateTime.UtcNow.AddMinutes(5) });
        await db.SaveChangesAsync();

        Console.WriteLine($"OTP for {dto.Phone}: {code}");
        return Ok(new { message = "OTP sent", otp_code = code, expires_in_minutes = 5 });
    }

    [HttpPost("login-with-otp")]
    public async Task<IActionResult> LoginWithOtp([FromBody] VerifyOtpDto dto)
    {
        var otp = await db.OTPs.FirstOrDefaultAsync(o =>
            o.Phone == dto.Phone && o.OtpCode == dto.Otp && o.ExpiresAt > DateTime.UtcNow);

        if (otp == null) return Unauthorized(new { detail = "Invalid or expired OTP" });

        // Delete all OTPs for this phone
        db.OTPs.RemoveRange(db.OTPs.Where(o => o.Phone == dto.Phone));

        var user = await db.Users.FirstOrDefaultAsync(u => u.Phone == dto.Phone);
        if (user == null)
        {
            user = new User { Phone = dto.Phone, Name = "", Email = $"{dto.Phone.Replace("+", "")}@placeholder.app", PasswordHash = "" };
            db.Users.Add(user);
        }
        await db.SaveChangesAsync();

        return Ok(new AuthResponseDto(
            JwtHelper.GenerateToken(user.UserId, SecretKey),
            JwtHelper.GenerateRefreshToken(user.UserId, SecretKey),
            "bearer",
            ToDto(user)
        ));
    }

    [HttpGet("profile"), Authorize]
    public async Task<IActionResult> GetProfile()
    {
        var userId = User.FindFirst("user_id")?.Value;
        var user = await db.Users.FindAsync(userId);
        if (user == null) return NotFound(new { detail = "User not found" });
        return Ok(ToDto(user));
    }

    [HttpPut("profile/name"), Authorize]
    public async Task<IActionResult> UpdateName([FromQuery] string name)
    {
        var userId = User.FindFirst("user_id")?.Value;
        var user = await db.Users.FindAsync(userId);
        if (user == null) return NotFound();
        user.Name = name.Trim();
        user.UpdatedAt = DateTime.UtcNow;
        await db.SaveChangesAsync();
        return Ok(ToDto(user));
    }

    [HttpPut("profile/currency"), Authorize]
    public async Task<IActionResult> UpdateCurrency([FromQuery] string currency)
    {
        var valid = new[] { "USD", "INR", "EUR", "GBP", "AED", "SGD", "AUD", "CAD" };
        if (!valid.Contains(currency.ToUpper())) return BadRequest(new { detail = "Invalid currency" });
        var userId = User.FindFirst("user_id")?.Value;
        var user = await db.Users.FindAsync(userId);
        if (user == null) return NotFound();
        user.PreferredCurrency = currency.ToUpper();
        user.UpdatedAt = DateTime.UtcNow;
        await db.SaveChangesAsync();
        return Ok(ToDto(user));
    }

    [HttpPost("logout"), Authorize]
    public IActionResult Logout() => Ok(new { message = "Logged out successfully" });

    private static UserResponseDto ToDto(User u) => new(u.UserId, u.Name, u.Email, u.Phone, u.IsVerified, u.PreferredCurrency, u.CreatedAt);
}
