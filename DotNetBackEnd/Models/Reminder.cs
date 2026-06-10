using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace InvitationApp.API.Models;

[Table("reminders")]
public class Reminder
{
    [Key, Column("reminder_id")]
    public string ReminderId { get; set; } = Guid.NewGuid().ToString();
    [Column("event_id")]
    public string EventId { get; set; } = string.Empty;
    [Column("reminder_type"), MaxLength(20)]
    public string ReminderType { get; set; } = "email";
    [Column("send_before_days")]
    public int SendBeforeDays { get; set; } = 1;
    [Column("message")]
    public string? Message { get; set; }
    [Column("status"), MaxLength(20)]
    public string Status { get; set; } = "scheduled";
    [Column("scheduled_at")]
    public DateTime? ScheduledAt { get; set; }
    [Column("sent_at")]
    public DateTime? SentAt { get; set; }
    [Column("created_at")]
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    [ForeignKey("EventId")]
    public Event? Event { get; set; }
}
