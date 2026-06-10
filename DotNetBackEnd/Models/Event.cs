using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace InvitationApp.API.Models;

[Table("events")]
public class Event
{
    [Key, Column("event_id")]
    public string EventId { get; set; } = Guid.NewGuid().ToString();

    [Column("host_id")]
    public string HostId { get; set; } = string.Empty;

    [Column("parent_event_id")]
    public string? ParentEventId { get; set; }

    [Column("title"), MaxLength(200)]
    public string Title { get; set; } = string.Empty;

    [Column("description")]
    public string? Description { get; set; }

    [Column("location"), MaxLength(255)]
    public string? Location { get; set; }

    [Column("event_date")]
    public DateTime? EventDate { get; set; }

    [Column("event_type"), MaxLength(50)]
    public string? EventType { get; set; }

    [Column("status"), MaxLength(20)]
    public string Status { get; set; } = "draft";

    [Column("card_id")]
    public string? CardId { get; set; }

    [Column("created_at")]
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    [Column("updated_at")]
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;

    // Navigation
    [ForeignKey("HostId")]
    public User? Host { get; set; }

    [ForeignKey("ParentEventId")]
    public Event? ParentEvent { get; set; }

    public ICollection<Event> SubEvents { get; set; } = [];
    public ICollection<Invitation> Invitations { get; set; } = [];
    public ICollection<Reminder> Reminders { get; set; } = [];
}
