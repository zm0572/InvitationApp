using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace InvitationApp.API.Models;

[Table("invitation_cards")]
public class InvitationCard
{
    [Key, Column("card_id")]
    public string CardId { get; set; } = Guid.NewGuid().ToString();
    [Column("name"), MaxLength(100)]
    public string Name { get; set; } = string.Empty;
    [Column("description")]
    public string? Description { get; set; }
    [Column("category"), MaxLength(50)]
    public string Category { get; set; } = string.Empty;
    [Column("is_premium")]
    public bool IsPremium { get; set; } = false;
    [Column("price")]
    public int Price { get; set; } = 0;
    [Column("thumbnail_url"), MaxLength(500)]
    public string? ThumbnailUrl { get; set; }
    [Column("background_color"), MaxLength(20)]
    public string? BackgroundColor { get; set; }
    [Column("text_color"), MaxLength(20)]
    public string? TextColor { get; set; }
    [Column("font_family"), MaxLength(50)]
    public string? FontFamily { get; set; }
    [Column("template_structure")]
    public string? TemplateStructure { get; set; }
    [Column("is_active")]
    public bool IsActive { get; set; } = true;
    [Column("usage_count")]
    public int UsageCount { get; set; } = 0;
    [Column("created_at")]
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    [Column("updated_at")]
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
}
