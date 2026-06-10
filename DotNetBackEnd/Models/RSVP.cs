using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace InvitationApp.API.Models;

[Table("rsvps")]
public class RSVP
{
    [Key, Column("rsvp_id")]
    public string RsvpId { get; set; } = Guid.NewGuid().ToString();
    [Column("invitation_id")]
    public string InvitationId { get; set; } = string.Empty;
    [Column("user_id")]
    public string? UserId { get; set; }
    [Column("response"), MaxLength(20)]
    public string Response { get; set; } = string.Empty;
    [Column("guest_count")]
    public int GuestCount { get; set; } = 1;
    [Column("dietary_restrictions")]
    public string? DietaryRestrictions { get; set; }
    [Column("special_requests")]
    public string? SpecialRequests { get; set; }
    [Column("responded_at")]
    public DateTime RespondedAt { get; set; } = DateTime.UtcNow;
    [Column("created_at")]
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    [Column("updated_at")]
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;

    [ForeignKey("InvitationId")]
    public Invitation? Invitation { get; set; }
}
