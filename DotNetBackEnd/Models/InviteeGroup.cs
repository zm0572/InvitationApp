using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace InvitationApp.API.Models;

[Table("invitee_groups")]
public class InviteeGroup
{
    [Key, Column("group_id")]
    public string GroupId { get; set; } = Guid.NewGuid().ToString();
    [Column("owner_id")]
    public string OwnerId { get; set; } = string.Empty;
    [Column("name"), MaxLength(100)]
    public string Name { get; set; } = string.Empty;
    [Column("description"), MaxLength(255)]
    public string? Description { get; set; }
    [Column("created_at")]
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    [Column("updated_at")]
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;

    [ForeignKey("OwnerId")]
    public User? Owner { get; set; }
    public ICollection<GroupMember> Members { get; set; } = [];
}

[Table("group_members")]
public class GroupMember
{
    [Key, Column("member_id")]
    public string MemberId { get; set; } = Guid.NewGuid().ToString();
    [Column("group_id")]
    public string GroupId { get; set; } = string.Empty;
    [Column("name"), MaxLength(200)]
    public string Name { get; set; } = string.Empty;
    [Column("phone"), MaxLength(20)]
    public string Phone { get; set; } = string.Empty;
    [Column("gender"), MaxLength(10)]
    public string Gender { get; set; } = "all";
    [Column("created_at")]
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    [ForeignKey("GroupId")]
    public InviteeGroup? Group { get; set; }
}
