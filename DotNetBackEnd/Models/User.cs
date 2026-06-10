using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace InvitationApp.API.Models;

[Table("users")]
public class User
{
    [Key, Column("user_id")]
    public string UserId { get; set; } = Guid.NewGuid().ToString();

    [Column("name"), MaxLength(100)]
    public string Name { get; set; } = string.Empty;

    [Column("email"), MaxLength(150)]
    public string Email { get; set; } = string.Empty;

    [Column("phone"), MaxLength(20)]
    public string? Phone { get; set; }

    [Column("password_hash"), MaxLength(255)]
    public string PasswordHash { get; set; } = string.Empty;

    [Column("preferred_currency"), MaxLength(3)]
    public string PreferredCurrency { get; set; } = "USD";

    [Column("is_verified")]
    public bool IsVerified { get; set; } = false;

    [Column("created_at")]
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    [Column("updated_at")]
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;

    // Navigation
    public ICollection<Event> Events { get; set; } = [];
    public ICollection<InviteeGroup> Groups { get; set; } = [];
}
