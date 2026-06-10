using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace InvitationApp.API.Models;

[Table("invitations")]
public class Invitation
{
    [Key, Column("invitation_id")]
    public string InvitationId { get; set; } = Guid.NewGuid().ToString();
    [Column("event_id")]
    public string EventId { get; set; } = string.Empty;
    [Column("sender_id")]
    public string SenderId { get; set; } = string.Empty;
    [Column("recipient_name"), MaxLength(200)]
    public string? RecipientName { get; set; }
    [Column("recipient_email"), MaxLength(150)]
    public string? RecipientEmail { get; set; }
    [Column("recipient_phone"), MaxLength(20)]
    public string? RecipientPhone { get; set; }
    [Column("audience_type"), MaxLength(20)]
    public string AudienceType { get; set; } = "all";
    [Column("guest_count")]
    public int GuestCount { get; set; } = 1;
    [Column("template_id")]
    public string? TemplateId { get; set; }
    [Column("card_id")]
    public string? CardId { get; set; }
    [Column("status"), MaxLength(20)]
    public string Status { get; set; } = "sent";
    [Column("billed_amount")]
    public int BilledAmount { get; set; } = 0;
    [Column("billed_currency"), MaxLength(3)]
    public string BilledCurrency { get; set; } = "USD";
    [Column("is_billed")]
    public bool IsBilled { get; set; } = false;
    [Column("sent_at")]
    public DateTime? SentAt { get; set; }
    [Column("opened_at")]
    public DateTime? OpenedAt { get; set; }
    [Column("created_at")]
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    [Column("updated_at")]
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;

    [ForeignKey("EventId")]
    public Event? Event { get; set; }
    public RSVP? Rsvp { get; set; }
}
