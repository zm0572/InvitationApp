using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace InvitationApp.API.Models;

[Table("otps")]
public class OTP
{
    [Key, Column("otp_id")]
    public string OtpId { get; set; } = Guid.NewGuid().ToString();
    [Column("phone"), MaxLength(20)]
    public string Phone { get; set; } = string.Empty;
    [Column("otp_code"), MaxLength(6)]
    public string OtpCode { get; set; } = string.Empty;
    [Column("expires_at")]
    public DateTime ExpiresAt { get; set; }
}
